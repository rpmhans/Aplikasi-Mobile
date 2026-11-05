import 'package:flutter/foundation.dart';
import '../models/order.dart';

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

  int _next = 1024;
  final List<Order> _orders = [];

  // Terbaru di atas
  List<Order> get orders => _orders.reversed.toList();
  List<Order> get aktif => orders.where((o) => o.aktif).toList();

  Order? byId(String id) {
    for (final o in _orders) {
      if (o.id == id) return o;
    }
    return null;
  }

  // Sementara dibuat di aplikasi. Nanti diganti RPC buat_pesanan di Supabase.
  Order buat({
    required String idCanteen,
    required String namaKantin,
    required List<OrderItem> items,
    required String deliveryType,
    required String lokasi,
    required String catatan,
    required int subtotal,
    required int ongkir,
  }) {
    final o = Order(
      id: '${_next++}',
      idCanteen: idCanteen,
      namaKantin: namaKantin,
      items: items,
      deliveryType: deliveryType,
      lokasi: lokasi,
      catatan: catatan,
      subtotal: subtotal,
      ongkir: ongkir,
      dibuat: DateTime.now(),
    );
    _orders.add(o);
    notifyListeners();
    return o;
  }

  // ---- Fungsi SIMULASI (sementara). Nanti status diubah tenant/kurir/server.

  void lanjut(String id) {
    final o = byId(id);
    if (o == null) return;
    final alur = o.antar ? alurAntar : alurAmbil;
    final i = alur.indexOf(o.status);
    if (i == -1 || i >= alur.length - 1) return;
    o.status = alur[i + 1];
    o.kurirTelat = false;
    notifyListeners();
  }

  void tolak(String id, String alasan) {
    final o = byId(id);
    if (o == null) return;
    o.status = 'ditolak';
    o.alasan = alasan;
    notifyListeners();
  }

  void batalOtomatis(String id) {
    final o = byId(id);
    if (o == null) return;
    o.status = 'dibatalkan_otomatis';
    notifyListeners();
  }

  void batalkan(String id) {
    final o = byId(id);
    if (o == null) return;
    o.status = 'dibatalkan';
    notifyListeners();
  }

  void tandaiKurirTelat(String id) {
    final o = byId(id);
    if (o == null || !o.antar) return;
    o.status = 'menunggu_kurir';
    o.kurirTelat = true;
    notifyListeners();
  }

  // P22: pembeli memilih ambil sendiri setelah kurir tidak ada
  void jadikanAmbilSendiri(String id) {
    final o = byId(id);
    if (o == null) return;
    o.deliveryType = 'pickup';
    o.ongkir = 0;
    o.lokasi = 'Ambil di ${o.namaKantin}';
    o.status = 'siap_diambil';
    o.kurirTelat = false;
    notifyListeners();
  }
}