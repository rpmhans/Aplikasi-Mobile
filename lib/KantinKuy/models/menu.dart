class Menu {
  final String id;
  final String idCanteen;
  final String nama;
  final int harga;
  final String kategori;
  final bool tersedia;

  const Menu({
    required this.id,
    required this.idCanteen,
    required this.nama,
    required this.harga,
    required this.kategori,
    this.tersedia = true,
  });
}