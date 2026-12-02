import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/order.dart';
import 'order_state.dart';
import 'supabase_config.dart';

class WalletTx {
  final String label;
  final int jumlah; // positif = komisi, negatif = pencairan
  const WalletTx(this.label, this.jumlah);
}

class CourierState extends ChangeNotifier {
  static const minCair = 10000;

  SupabaseClient get _db => SupabaseConfig.client;

  int tab = 0;
  bool online = true;

  // Dibaca dari database (pesanan milik kurir yang login), bukan dari memori.
  String? idAktif; // id pendek job yang sedang dikerjakan
  int langkah = 0; // 0 = Diambil (ke stan), 1 = Mengantar
  String? idSelesai; // untuk layar K08
  int komisiTerakhir = 0;
  int tagihTerakhir = 0;

  /// Pesan error terakhir kalau ambilJob mengembalikan 'error'.
  String? galat;

  int saldo = 0;
  List<WalletTx> _tx = [];
  List<String> _riwayat = [];

  String nama = 'Rizky';
  String email = 'kurir@mhs.unesa.ac.id';
  String noHp = '';
  String tujuan = 'e-wallet';

  OrderState? _orders;
  VoidCallback? _dengar;

  List<WalletTx> get tx => List.unmodifiable(_tx);
  List<String> get riwayat => List.unmodifiable(_riwayat);

  String? get _uid => _db.auth.currentUser?.id;

  // ---------- Siklus hidup (panggil di tempat orders.mulai() dipanggil) ----------

  String? _uidMulai;

  // Aman dipanggil berkali-kali. Kalau akun berganti (logout lalu login
  // sebagai kurir lain), state lama dibuang dan dimulai ulang.
  void mulai(OrderState orders) {
    final uid = _uid;
    if (uid == null) return;
    if (_orders != null && _uidMulai == uid) return;
    if (_orders != null) berhenti();
    _orders = orders;
    _uidMulai = uid;
    email = _db.auth.currentUser?.email ?? email;
    _dengar = () => sinkron(orders);
    orders.addListener(_dengar!);
    sinkron(orders);
    muatDompet();
  }

  void berhenti() {
    if (_orders != null && _dengar != null) {
      _orders!.removeListener(_dengar!);
    }
    _orders = null;
    _dengar = null;
    _uidMulai = null;
    idAktif = null;
    langkah = 0;
    idSelesai = null;
    saldo = 0;
    _tx = [];
    _riwayat = [];
    notifyListeners();
  }

  @override
  void dispose() {
    if (_orders != null && _dengar != null) {
      _orders!.removeListener(_dengar!);
    }
    super.dispose();
  }

  // ---------- Job aktif: dibaca dari pesanan milik kurir ini ----------

  void sinkron(OrderState orders) {
    final uid = _uid;
    Order? aktif;
    if (uid != null) {
      for (final o in orders.orders) {
        if (o.idCourier == uid &&
            (o.statusDb == 'diambil' || o.statusDb == 'mengantar')) {
          aktif = o;
          break;
        }
      }
    }
    final idBaru = aktif?.id;
    final langkahBaru = aktif?.statusDb == 'mengantar' ? 1 : 0;
    if (idBaru != idAktif || (aktif != null && langkahBaru != langkah)) {
      idAktif = idBaru;
      langkah = langkahBaru;
      notifyListeners();
    }
  }

  // ---------- Dompet: dibaca dari courier_wallets dan wallet_transactions ----------

  Future<void> muatDompet() async {
    final uid = _uid;
    if (uid == null) return;
    try {
      final w = await _db
          .from('courier_wallets')
          .select('saldo')
          .eq('id_courier', uid)
          .maybeSingle();
      saldo = (w?['saldo'] as int?) ?? 0;

      final rows = await _db
          .from('wallet_transactions')
          .select('tipe, jumlah, id_order, created_at')
          .order('created_at', ascending: false);

      final tx = <WalletTx>[];
      final riwayat = <String>[];
      for (final r in rows) {
        final jumlah = r['jumlah'] as int;
        if (r['tipe'] == 'komisi') {
          final uuid = r['id_order'] as String?;
          final id = uuid == null ? '-' : Order.idPendek(uuid);
          tx.add(WalletTx('#$id', jumlah));
          riwayat.add(id);
        } else {
          tx.add(WalletTx('Pencairan', -jumlah));
        }
      }
      _tx = tx;
      _riwayat = riwayat;
      notifyListeners();
    } catch (e) {
      debugPrint('Gagal memuat dompet: $e');
    }
  }

  // ---------- UI ----------

  void pilihTab(int i) {
    tab = i;
    notifyListeners();
  }

  void setOnline(bool v) {
    online = v;
    notifyListeners();
  }

  // Dulu untuk simulasi K04. Sekarang "kalah" datang dari jawaban database.
  // Dibiarkan kosong supaya layar lama tidak error saat dikompilasi.
  void simulasiJobDiambilLain() {}

  List<Order> jobTersedia(OrderState orders) {
    return orders.orders
        .where((o) => o.antar && o.statusDb == 'menunggu_kurir')
        .toList();
  }

  // ---------- Aksi kurir (RPC) ----------

  String _pesan(Object e) =>
      e is PostgrestException ? e.message : 'Terjadi kesalahan: $e';

  // Hasil: 'ok', 'kalah' (diambil kurir lain), 'aktif' (masih punya job),
  // atau 'error' (lihat [galat]).
  Future<String> ambilJob(OrderState orders, String id) async {
    if (idAktif != null) return 'aktif';
    final o = orders.byId(id);
    if (o == null) {
      await orders.muat();
      return 'kalah';
    }
    try {
      await _db.rpc('courier_take_job', params: {'p_order_id': o.uuid});
    } on PostgrestException catch (e) {
      await orders.muat();
      sinkron(orders);
      if (e.code == '22023') return 'aktif';
      if (e.code == 'P0002') return 'kalah';
      galat = e.message;
      return 'error';
    } catch (e) {
      galat = _pesan(e);
      return 'error';
    }
    await orders.muat();
    sinkron(orders);
    return 'ok';
  }

  // Mengembalikan teks error, atau null jika berhasil.
  Future<String?> sudahAmbilPesanan(OrderState orders) async {
    final o = idAktif == null ? null : orders.byId(idAktif!);
    if (o == null) return 'Job aktif tidak ditemukan';
    try {
      await _db.rpc('courier_mark_picked_up', params: {'p_order_id': o.uuid});
    } catch (e) {
      return _pesan(e);
    }
    await orders.muat();
    sinkron(orders);
    return null;
  }

  // Mengembalikan teks error, atau null jika berhasil.
  Future<String?> selesaikan(OrderState orders) async {
    final id = idAktif;
    final o = id == null ? null : orders.byId(id);
    if (id == null || o == null) return 'Job aktif tidak ditemukan';
    try {
      final res = await _db
          .rpc('courier_mark_delivered', params: {'p_order_id': o.uuid});
      final m = res as Map;
      komisiTerakhir = (m['komisi'] as num?)?.toInt() ?? o.ongkir;
      tagihTerakhir = (m['tagih_tunai'] as num?)?.toInt() ?? 0;
      saldo = (m['saldo'] as num?)?.toInt() ?? saldo;
    } catch (e) {
      return _pesan(e);
    }
    idSelesai = id;
    idAktif = null;
    langkah = 0;
    notifyListeners();
    await orders.muat();
    await muatDompet();
    return null;
  }

  void tutupSelesai() {
    idSelesai = null;
    tab = 0;
    notifyListeners();
  }

  // Mengembalikan teks error, atau null jika berhasil.
  // Catatan: server hanya memotong saldo dan mencatat 'pencairan'.
  // Nomor tujuan belum disimpan di database.
  Future<String?> cairkan(int jumlah, String nomor) async {
    if (jumlah < minCair) return 'Minimal pencairan Rp10.000';
    if (jumlah > saldo) return 'Saldo tidak cukup';
    if (nomor.trim().isEmpty) return 'Isi nomor tujuan';
    try {
      final res =
      await _db.rpc('courier_request_payout', params: {'p_amount': jumlah});
      saldo = ((res as Map)['saldo'] as num?)?.toInt() ?? (saldo - jumlah);
    } catch (e) {
      return _pesan(e);
    }
    await muatDompet();
    return null;
  }

  void simpanProfil({
    required String nama,
    required String noHp,
    required String tujuan,
  }) {
    this.nama = nama;
    this.noHp = noHp;
    this.tujuan = tujuan;
    notifyListeners();
  }
}