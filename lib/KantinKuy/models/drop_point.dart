class TitikAntar {
  final String id;
  final String fakultas; // kode fakultas
  final String gedung;
  final String lantai;
  final String namaTitik;

  const TitikAntar({
    required this.id,
    required this.fakultas,
    required this.gedung,
    required this.lantai,
    required this.namaTitik,
  });

  String get lantaiTampil => lantai.isNotEmpty ? lantai : namaTitik;
  String get label => lantai.isNotEmpty ? '$lantai · $namaTitik' : namaTitik;
}