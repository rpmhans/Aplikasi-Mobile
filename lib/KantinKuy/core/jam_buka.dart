// Pembantu jam operasional dan jadwal mingguan stan.
// Format jam di aplikasi: "HH.MM". Dari database bisa "HH:MM:SS".

const namaHari = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

/// "07.00", "07:00" atau "07:00:00" -> menit sejak 00.00. Null kalau tidak valid.
int? menitDariJam(String? s) {
  if (s == null || s.isEmpty) return null;
  try {
    final p = s.replaceAll('.', ':').split(':');
    final h = int.parse(p[0]);
    final m = int.parse(p[1]);
    if (h < 0 || h > 23 || m < 0 || m > 59) return null;
    return h * 60 + m;
  } catch (_) {
    return null;
  }
}

/// Rapikan ke "HH.MM"; pakai [cadangan] kalau formatnya tidak dikenali.
String rapikanJam(String? s, String cadangan) {
  final m = menitDariJam(s);
  if (m == null) return cadangan;
  return '${(m ~/ 60).toString().padLeft(2, '0')}.${(m % 60).toString().padLeft(2, '0')}';
}

/// Mengecek apakah jam sekarang masuk satu pasang jam buka-tutup.
/// - Jam sama (misal 00.00 - 00.00) = buka 24 jam.
/// - Tutup lebih kecil dari buka = lewat tengah malam (20.00 - 02.00).
/// - Jadwal kosong atau tidak dikenali = dianggap buka (stan jangan terkunci).
bool dalamJam(String? buka, String? tutup, {DateTime? sekarang}) {
  final b = menitDariJam(buka);
  final t = menitDariJam(tutup);
  if (b == null || t == null) return true;
  final now = sekarang ?? DateTime.now();
  final n = now.hour * 60 + now.minute;
  if (b == t) return true;
  return b < t ? (n >= b && n < t) : (n >= b || n < t);
}

/// Jadwal satu hari.
class JadwalHari {
  final bool buka; // false = libur
  final String jamBuka; // "HH.MM"
  final String jamTutup; // "HH.MM"

  const JadwalHari({
    required this.buka,
    required this.jamBuka,
    required this.jamTutup,
  });

  JadwalHari salin({bool? buka, String? jamBuka, String? jamTutup}) =>
      JadwalHari(
        buka: buka ?? this.buka,
        jamBuka: jamBuka ?? this.jamBuka,
        jamTutup: jamTutup ?? this.jamTutup,
      );

  bool get duaPuluhEmpatJam => jamBuka == jamTutup;

  bool get laluTengahMalam {
    final b = menitDariJam(jamBuka);
    final t = menitDariJam(jamTutup);
    return b != null && t != null && t < b;
  }

  String get ringkas {
    if (!buka) return 'Libur';
    if (duaPuluhEmpatJam) return '24 jam';
    final dasar = '$jamBuka - $jamTutup';
    return laluTengahMalam ? '$dasar (sampai besok)' : dasar;
  }

  Map<String, dynamic> toJson() =>
      {'buka': buka, 'dari': jamBuka, 'sampai': jamTutup};

  /// Membaca kolom jsonb `jadwal_mingguan` (7 isi, Senin = indeks 0).
  /// Null kalau kosong atau bentuknya tidak sesuai.
  static List<JadwalHari>? dariJson(dynamic raw) {
    if (raw is! List || raw.length != 7) return null;
    final hasil = <JadwalHari>[];
    for (final e in raw) {
      if (e is! Map) return null;
      hasil.add(JadwalHari(
        buka: e['buka'] != false,
        jamBuka: rapikanJam(e['dari']?.toString(), '07.00'),
        jamTutup: rapikanJam(e['sampai']?.toString(), '16.00'),
      ));
    }
    return hasil;
  }

  /// Jadwal yang sama untuk ketujuh hari.
  static List<JadwalHari> samaSetiapHari(String jamBuka, String jamTutup) =>
      List.generate(
        7,
        (_) => JadwalHari(buka: true, jamBuka: jamBuka, jamTutup: jamTutup),
      );
}

/// Apakah sekarang masuk jadwal mingguan.
/// Jam yang lewat tengah malam: bagian setelah 00.00 ikut jadwal hari kemarin.
bool dalamJadwal(List<JadwalHari> jadwal, {DateTime? sekarang}) {
  if (jadwal.length != 7) return true;
  final now = sekarang ?? DateTime.now();
  final n = now.hour * 60 + now.minute;
  final hari = now.weekday - 1; // Senin = 0
  final kemarin = (hari + 6) % 7;

  final h = jadwal[hari];
  if (h.buka) {
    final b = menitDariJam(h.jamBuka);
    final t = menitDariJam(h.jamTutup);
    if (b == null || t == null || b == t) return true;
    if (b < t ? (n >= b && n < t) : n >= b) return true;
  }

  final k = jadwal[kemarin];
  if (k.buka) {
    final b = menitDariJam(k.jamBuka);
    final t = menitDariJam(k.jamTutup);
    if (b != null && t != null && b > t && n < t) return true;
  }
  return false;
}
