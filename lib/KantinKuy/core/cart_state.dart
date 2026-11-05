import 'package:flutter/foundation.dart';
import '../models/menu.dart';

class CartItem {
  final Menu menu;
  int qty;
  CartItem(this.menu, this.qty);
}

class CartState extends ChangeNotifier {
  final Map<String, CartItem> _items = {};
  String? idCanteen; // keranjang hanya boleh berisi satu stan

  List<CartItem> get items => _items.values.toList();
  bool get kosong => _items.isEmpty;
  int get totalItem => _items.values.fold(0, (a, b) => a + b.qty);
  int get subtotal =>
      _items.values.fold(0, (a, b) => a + b.menu.harga * b.qty);

  int qtyOf(String idMenu) => _items[idMenu]?.qty ?? 0;

  // Boleh menambah jika keranjang kosong atau stannya sama
  bool bolehTambah(String idCanteenMenu) =>
      _items.isEmpty || idCanteen == idCanteenMenu;

  void tambah(Menu m) {
    if (!bolehTambah(m.idCanteen)) return;
    idCanteen = m.idCanteen;
    final ada = _items[m.id];
    if (ada == null) {
      _items[m.id] = CartItem(m, 1);
    } else {
      ada.qty++;
    }
    notifyListeners();
  }

  void kurang(Menu m) {
    final ada = _items[m.id];
    if (ada == null) return;
    ada.qty--;
    if (ada.qty <= 0) _items.remove(m.id);
    if (_items.isEmpty) idCanteen = null;
    notifyListeners();
  }

  void kosongkan() {
    _items.clear();
    idCanteen = null;
    notifyListeners();
  }
}