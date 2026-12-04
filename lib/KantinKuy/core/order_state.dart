import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/order.dart';
import 'supabase_config.dart';

class OrderState extends ChangeNotifier {
  static const alurAntar = [
    'menunggu_konfirmasi',
    'diproses',
    'menunggu_kurir',
    'diantar',
    'selesai',
  ];
  static const alurAmbil = [
    'menunggu_konfirmasi',
    'diproses',
    'siap_diambil',
    'selesai',
  ];

  SupabaseClient get _db => SupabaseConfig.client;

  List<Order> _orders = [];
  bool _aktif = false;
  Timer? _timer;
  RealtimeChannel? _channel;

  // Terbaru di atas
  List<Order> get orders => List.unmodifiable(_orders);
  List<Order> get aktif => _orders.where((o) => o.aktif).toList();

  Order? byId(String id) {
    for (final o in _orders) {
      if (o.id == id) return o;
    }
    return null;
  }

  Order? _byUuid(String uuid) {
    for (final o in _orders) {
      if (o.uuid == uuid) return o;
    }
    return null;
  }

  // ---------- Siklus hidup (dipanggil saat login dan logout) ----------

  void mulai() {
    if (_aktif) return;
    _aktif = true;
    muat();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => muat());
    try {
      _channel = _db
          .channel('orders-changes')
          .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'orders',
        callback: (_) => muat(),
      )
          .subscribe();
    } catch (e) {
      debugPrint('Realtime gagal: $e');
    }
  }

  void berhenti() {
    if (!_aktif) return;
    _aktif = false;
    _timer?.cancel();
    _timer = null;
    if (_channel != null) {
      _db.removeChannel(_channel!);
      _channel = null;
    }
    _orders = [];
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ---------- Membaca pesanan ----------

  Future<void> muat() async {
    try {
      final rows = await _db
          .from('orders')
          .select('id_order, id_canteen, id_courier, id_drop_point, '
          'catatan_lokasi, delivery_type, status, subtotal, '
          'delivery_fee, total_price, created_at')
          .order('created_at', ascending: false);

      if (rows.isEmpty) {
        _orders = [];
        notifyListeners();
        return;
      }

      final ids = rows.map((r) => r['id_order'] as String).toList();

      final detail = await _db
          .from('order_details')
          .select('id_order, id_menu, nama_menu_snapshot, harga_snapshot, qty')
          .inFilter('id_order', ids);

      final kantinRows = await _db.from('canteens').select('id_canteen, nama');
      final namaKantin = {
        for (final k in kantinRows) k['id_canteen'] as String: k['nama'] as String
      };

      final titikRows = await _db
          .from('drop_points')
          .select('id_drop_point, gedung, lantai, nama_titik');
      final teksTitik = {
        for (final t in titikRows)
          t['id_drop_point'] as String:
          '${t['gedung']}, ${(t['lantai'] as String?)?.isNotEmpty == true ? t['lantai'] : t['nama_titik']}'
      };

      // Alasan penolakan (boleh gagal kalau belum ada kebijakan baca)
      final alasan = <String, String>{};
      try {
        final logs = await _db
            .from('order_status_logs')
            .select('id_order, alasan')
            .eq('status', 'ditolak')
            .inFilter('id_order', ids);
        for (final l in logs) {
          alasan[l['id_order'] as String] = (l['alasan'] as String?) ?? '';
        }
      } catch (_) {}

      final hasil = <Order>[];
      for (final r in rows) {
        final uuid = r['id_order'] as String;
        final antar = r['delivery_type'] == 'diantar_kurir';
        final statusDb = r['status'] as String;
        final nama = namaKantin[r['id_canteen']] ?? 'Stan';

        hasil.add(Order(
          uuid: uuid,
          id: Order.idPendek(uuid),
          idCanteen: r['id_canteen'] as String,
          namaKantin: nama,
          items: [
            for (final d in detail)
              if (d['id_order'] == uuid)
                OrderItem(
                  idMenu: d['id_menu'] as String,
                  nama: d['nama_menu_snapshot'] as String,
                  qty: d['qty'] as int,
                  harga: d['harga_snapshot'] as int,
                ),
          ],
          catatan: (r['catatan_lokasi'] as String?) ?? '',
          subtotal: r['subtotal'] as int,
          dibuat: r['created_at'] == null
              ? DateTime.now()
              : DateTime.parse(r['created_at'] as String).toLocal(),
          deliveryType: antar ? 'delivery' : 'pickup',
          lokasi: antar
              ? (teksTitik[r['id_drop_point']] ?? 'Titik antar')
              : 'Ambil di $nama',
          ongkir: r['delivery_fee'] as int,
          status: Order.statusApp(statusDb),
          statusDb: statusDb,
          alasan: alasan[uuid] ?? '',
          idCourier: r['id_courier'] as String?,
        ));
      }
      _orders = hasil;
      notifyListeners();
    } catch (e) {
      debugPrint('Gagal memuat pesanan: $e');
    }
  }

  // ---------- Membuat pesanan (RPC checkout) ----------

  // Hasil: (pesanan, null) jika berhasil, atau (null, pesan error)
  Future<(Order?, String?)> checkout({
    required String idCanteen,
    required List<Map<String, dynamic>> items,
    required bool antar,
    String? idDropPoint,
    String? catatan,
  }) async {
    try {
      final res = await _db.rpc('checkout', params: {
        'p_canteen_id': idCanteen,
        'p_items': items,
        'p_delivery_type': antar ? 'diantar_kurir' : 'ambil_sendiri',
        'p_drop_point_id': antar ? idDropPoint : null,
        'p_catatan_lokasi': antar ? catatan : null,
        'p_payment_method': 'tunai',
      });
      final uuid = (res as Map)['order_id'] as String;
      await muat();
      final o = _byUuid(uuid);
      if (o == null) {
        return (
        null,
        'Pesanan dibuat tetapi belum bisa ditampilkan. Periksa kebijakan baca tabel.'
        );
      }
      return (o, null);
    } on PostgrestException catch (e) {
      return (null, e.message);
    } catch (e) {
      return (null, 'Terjadi kesalahan: $e');
    }
  }

  // ---------- Aksi tenant dan kurir (layar lama masih memanggil ini) ----------

  Future<String?> _rpc(String fn, Map<String, dynamic> params) async {
    try {
      await _db.rpc(fn, params: params);
      await muat();
      return null;
    } on PostgrestException catch (e) {
      debugPrint('RPC $fn gagal: ${e.message}');
      return e.message;
    } catch (e) {
      debugPrint('RPC $fn gagal: $e');
      return 'Terjadi kesalahan: $e';
    }
  }

  // Menentukan RPC dari status saat ini (sementara, diganti di tahap berikutnya)
  Future<String?> lanjut(String id) async {
    final o = byId(id);
    if (o == null) return 'Pesanan tidak ditemukan';
    final p = {'p_order_id': o.uuid};
    switch (o.statusDb) {
      case 'menunggu_konfirmasi':
        return _rpc('tenant_respond_order', {...p, 'p_accept': true});
      case 'diproses':
        return _rpc('tenant_mark_ready', p);
      case 'siap_diambil':
        return _rpc('tenant_complete_pickup', p);
      case 'menunggu_kurir':
        return _rpc('courier_take_job', p);
      case 'diambil':
        return _rpc('courier_mark_picked_up', p);
      case 'mengantar':
        return _rpc('courier_mark_delivered', p);
    }
    return null;
  }

  Future<String?> tolak(String id, String alasan) async {
    final o = byId(id);
    if (o == null) return 'Pesanan tidak ditemukan';
    return _rpc('tenant_respond_order', {
      'p_order_id': o.uuid,
      'p_accept': false,
      'p_alasan': alasan,
    });
  }

  // Belum ada RPC-nya di server
    Future<String?> batalkan(String id) async {
    final o = byId(id);
    if (o == null) return 'Pesanan tidak ditemukan';
    return _rpc('batalkan_pesanan', {'p_id_order': o.uuid});
  }
  Future<String?> batalOtomatis(String id) async => 'Belum tersedia di server.';
  Future<String?> tandaiKurirTelat(String id) async =>
      'Belum tersedia di server.';
  Future<String?> jadikanAmbilSendiri(String id) async =>
      'Belum tersedia di server.';
}
