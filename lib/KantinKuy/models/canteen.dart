class Canteen {
  final String id;
  final String nama;
  final String fakultas;
  final bool buka;

  const Canteen({
    required this.id,
    required this.nama,
    required this.fakultas,
    this.buka = true,
  });
}