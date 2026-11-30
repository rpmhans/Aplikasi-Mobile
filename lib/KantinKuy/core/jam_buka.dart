// Mengecek apakah jam sekarang masuk jadwal.
// Format jam: "HH:MM:SS", "HH:MM", atau "HH.MM"
bool dalamJam(String? buka, String? tutup, {DateTime? sekarang}) {
  if (buka == null || tutup == null || buka.isEmpty || tutup.isEmpty) {
    return true; // jadwal belum diisi
  }

  int menit(String s) {
    final p = s.replaceAll('.', ':').split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  try {
    final now = sekarang ?? DateTime.now();
    final n = now.hour * 60 + now.minute;
    final b = menit(buka);
    final t = menit(tutup);

    // Jadwal yang melewati tengah malam (misalnya 20:00 sampai 02:00)
    return b <= t ? (n >= b && n < t) : (n >= b || n < t);
  } catch (_) {
    return true; // format tidak dikenali, jangan menutup stan
  }
}