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
  final String id; // juga dipakai sebagai nomor / kode ambil
  final String idCanteen;
  final String namaKantin;
  final List<OrderItem> items;
  final String catatan;
  final int subtotal;
  final DateTime dibuat;

  String deliveryType; // 'pickup' atau 'delivery'
  String lokasi;
  int ongkir;
  // menunggu_konfirmasi, diproses, menunggu_kurir, diantar, siap_diambil,
  // selesai, ditolak, dibatalkan, dibatalkan_otomatis
  String status;
  String alasan; // alasan penolakan dari tenant
  bool kurirTelat; // true = sudah 10 menit tanpa kurir (P22)

  Order({
    required this.id,
    required this.idCanteen,
    required this.namaKantin,
    required this.items,
    required this.deliveryType,
    required this.lokasi,
    required this.catatan,
    required this.subtotal,
    required this.ongkir,
    required this.dibuat,
    this.status = 'menunggu_konfirmasi',
    this.alasan = '',
    this.kurirTelat = false,
  });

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