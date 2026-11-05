import '../models/canteen.dart';
import '../models/menu.dart';

class MockMenuRepository {
  static const _kantin = [
    Canteen(id: 'c1', nama: 'Stan Bu Siti', fakultas: 'FT'),
    Canteen(id: 'c2', nama: 'Stan Pak Joko', fakultas: 'FT'),
    Canteen(id: 'c3', nama: 'Kantin FE', fakultas: 'FEB', buka: false),
  ];

  static const _menu = [
    Menu(id: 'm1', idCanteen: 'c1', nama: 'Nasi Goreng', harga: 15000, kategori: 'Makanan'),
    Menu(id: 'm2', idCanteen: 'c1', nama: 'Mie Ayam', harga: 12000, kategori: 'Makanan'),
    Menu(id: 'm3', idCanteen: 'c1', nama: 'Es Teh', harga: 4000, kategori: 'Minuman', tersedia: false),
    Menu(id: 'm4', idCanteen: 'c2', nama: 'Soto Ayam', harga: 13000, kategori: 'Makanan'),
    Menu(id: 'm5', idCanteen: 'c2', nama: 'Jus Jeruk', harga: 8000, kategori: 'Minuman'),
    Menu(id: 'm6', idCanteen: 'c3', nama: 'Nasi Ayam Geprek', harga: 14000, kategori: 'Makanan'),
  ];

  Future<List<Canteen>> ambilKantin() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return _kantin;
  }

  Future<Canteen> ambilKantinById(String id) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _kantin.firstWhere((k) => k.id == id);
  }

  Future<List<Menu>> ambilMenu({String? idCanteen}) async {
    await Future.delayed(const Duration(milliseconds: 500));
    if (idCanteen == null) return _menu;
    return _menu.where((m) => m.idCanteen == idCanteen).toList();
  }

  Future<List<Menu>> ambilTop5() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return _menu.where((m) => m.tersedia).take(5).toList();
  }

  String namaKantin(String idCanteen) =>
      _kantin.firstWhere((k) => k.id == idCanteen).nama;
}