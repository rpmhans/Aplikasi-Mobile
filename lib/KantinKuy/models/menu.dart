class Menu {
  final String id;
  final String idCanteen;
  final String nama;
  final int harga;
  final String kategori;
  final bool tersedia;

  /// Alamat foto menu (kolom menus.foto_url). Null = belum ada foto.
  final String? fotoUrl;

  const Menu({
    required this.id,
    required this.idCanteen,
    required this.nama,
    required this.harga,
    required this.kategori,
    this.tersedia = true,
    this.fotoUrl,
  });
}