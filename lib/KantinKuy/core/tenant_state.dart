import 'package:flutter/foundation.dart';
import '../models/menu.dart';

class TenantState extends ChangeNotifier {
  static const idCanteen = 'c1';

  String namaStan = 'Stan Bu Siti';
  String deskripsi = '';
  String lokasi = 'Gedung A1 FT';
  bool buka = true;
  String jamBuka = '07.00';
  String jamTutup = '16.00';
  int _next = 100;

  final List<Menu> _menu = [
    const Menu(id: 'm1', idCanteen: idCanteen, nama: 'Nasi Goreng', harga: 15000, kategori: 'Makanan'),
    const Menu(id: 'm2', idCanteen: idCanteen, nama: 'Mie Ayam', harga: 12000, kategori: 'Makanan'),
    const Menu(id: 'm3', idCanteen: idCanteen, nama: 'Es Teh', harga: 4000, kategori: 'Minuman', tersedia: false),
  ];

  List<Menu> get menu => List.unmodifiable(_menu);

  Menu? menuById(String id) {
    for (final m in _menu) {
      if (m.id == id) return m;
    }
    return null;
  }

  void tambahMenu({
    required String nama,
    required int harga,
    required String kategori,
  }) {
    _menu.add(Menu(
      id: 'mt${_next++}',
      idCanteen: idCanteen,
      nama: nama,
      harga: harga,
      kategori: kategori,
    ));
    notifyListeners();
  }

  void ubahMenu(
      String id, {
        required String nama,
        required int harga,
        required String kategori,
        required bool tersedia,
      }) {
    final i = _menu.indexWhere((m) => m.id == id);
    if (i == -1) return;
    _menu[i] = Menu(
      id: id,
      idCanteen: idCanteen,
      nama: nama,
      harga: harga,
      kategori: kategori,
      tersedia: tersedia,
    );
    notifyListeners();
  }

  void toggleStok(String id) {
    final m = menuById(id);
    if (m == null) return;
    ubahMenu(id,
        nama: m.nama,
        harga: m.harga,
        kategori: m.kategori,
        tersedia: !m.tersedia);
  }

  void hapusMenu(String id) {
    _menu.removeWhere((m) => m.id == id);
    notifyListeners();
  }

  void setBuka(bool v) {
    buka = v;
    notifyListeners();
  }

  void simpanJam({
    required bool buka,
    required String jamBuka,
    required String jamTutup,
  }) {
    this.buka = buka;
    this.jamBuka = jamBuka;
    this.jamTutup = jamTutup;
    notifyListeners();
  }

  void simpanProfil({
    required String nama,
    required String deskripsi,
    required String lokasi,
  }) {
    namaStan = nama;
    this.deskripsi = deskripsi;
    this.lokasi = lokasi;
    notifyListeners();
  }
}