import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LokasiState extends ChangeNotifier {
  String? idDropPoint;
  String? fakultas;
  String? gedung;
  String? lantai;
  String catatan = '';
  bool sudahDicek = false;

  bool get punyaLokasi => idDropPoint != null && gedung != null;

  String get ringkas =>
      punyaLokasi ? '$gedung, $lantai' : 'Pilih lokasi antar';

  Future<void> muat() async {
    final prefs = await SharedPreferences.getInstance();
    idDropPoint = prefs.getString('lokasi_id_drop_point');
    fakultas = prefs.getString('lokasi_fakultas');
    gedung = prefs.getString('lokasi_gedung');
    lantai = prefs.getString('lokasi_lantai');
    catatan = prefs.getString('lokasi_catatan') ?? '';
    sudahDicek = true;
    notifyListeners();
  }

  Future<void> simpan({
    required String idDropPoint,
    required String fakultas,
    required String gedung,
    required String lantai,
    String catatan = '',
  }) async {
    this.idDropPoint = idDropPoint;
    this.fakultas = fakultas;
    this.gedung = gedung;
    this.lantai = lantai;
    this.catatan = catatan;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lokasi_id_drop_point', idDropPoint);
    await prefs.setString('lokasi_fakultas', fakultas);
    await prefs.setString('lokasi_gedung', gedung);
    await prefs.setString('lokasi_lantai', lantai);
    await prefs.setString('lokasi_catatan', catatan);
    notifyListeners();
  }
}