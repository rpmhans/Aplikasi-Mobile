import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LokasiState extends ChangeNotifier {
  String? fakultas;
  String? gedung;
  String? lantai;
  String catatan = '';
  bool sudahDicek = false; // sudah selesai membaca dari penyimpanan HP?

  bool get punyaLokasi => fakultas != null && gedung != null && lantai != null;

  String get ringkas =>
      punyaLokasi ? '$gedung, $lantai' : 'Pilih lokasi antar';

  // Dipanggil sekali saat aplikasi dibuka
  Future<void> muat() async {
    final prefs = await SharedPreferences.getInstance();
    fakultas = prefs.getString('lokasi_fakultas');
    gedung = prefs.getString('lokasi_gedung');
    lantai = prefs.getString('lokasi_lantai');
    catatan = prefs.getString('lokasi_catatan') ?? '';
    sudahDicek = true;
    notifyListeners();
  }

  Future<void> simpan({
    required String fakultas,
    required String gedung,
    required String lantai,
    String catatan = '',
  }) async {
    this.fakultas = fakultas;
    this.gedung = gedung;
    this.lantai = lantai;
    this.catatan = catatan;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lokasi_fakultas', fakultas);
    await prefs.setString('lokasi_gedung', gedung);
    await prefs.setString('lokasi_lantai', lantai);
    await prefs.setString('lokasi_catatan', catatan);
    notifyListeners();
  }
}