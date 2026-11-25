class OrderItem {
  final String idMenu;
  final String nama;
  final int qty;
  final int harga;
  const OrderItem({
    required this.idMenu,
    required this.nama,
    required this.qty,
    required this.harga,
  });
}

class Order {
  final String uuid; // id asli di database (untuk RPC)
  final String id; // kode pendek untuk ditampilkan dan rute
  final String idCanteen;
  final String namaKantin;
  final List<OrderItem> items;
  final String catatan;
  final int subtotal;
  final DateTime dibuat;
  final String deliveryType; // 'pickup' atau 'delivery' (nilai aplikasi)
  final String lokasi;
  final int ongkir;
  final String status; // status untuk tampilan
  final String statusDb; // status asli database
  final String alasan;
  final bool kurirTelat;
  final String? idCourier;

  Order({
    required this.uuid,
    required this.id,
    required this.idCanteen,
    required this.namaKantin,
    required this.items,
    required this.catatan,
    required this.subtotal,
    required this.dibuat,
    required this.deliveryType,
    required this.lokasi,
    required this.ongkir,
    required this.status,
    required this.statusDb,
    this.alasan = '',
    this.kurirTelat = false,
    this.idCourier,
  });

  // 'diambil' dan 'mengantar' sama-sama tampil sebagai "Diantar" bagi pembeli
  static String statusApp(String db) => switch (db) {
    'diambil' || 'mengantar' => 'diantar',
    _ => db,
  };

  static String idPendek(String uuid) =>
      uuid.replaceAll('-', '').substring(0, 6).toUpperCase();

  int get total => subtotal + ongkir;
  bool get antar => deliveryType == 'delivery';
  String get kode => 'A-${id.substring(id.length - 2)}';
  bool get aktif => status != 'selesai' && status != 'dibatalkan';

  String get statusLabel {
    switch (status) {
      case 'menunggu_konfirmasi':
        return 'Menunggu konfirmasi';
      case 'diproses':
        return 'Diproses';
      case 'menunggu_kurir':
        return 'Menunggu kurir';
      case 'diantar':
        return 'Diantar';
      case 'siap_diambil':
        return 'Siap diambil';
      case 'selesai':
        return 'Selesai';
      case 'ditolak':
        return 'Ditolak';
      case 'dibatalkan':
        return 'Dibatalkan';
      case 'dibatalkan_otomatis':
        return 'Dibatalkan otomatis';
      default:
        return status;
    }
  }
}