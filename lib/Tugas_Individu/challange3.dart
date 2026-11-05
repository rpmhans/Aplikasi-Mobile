import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// =====================================================================
// Challenge 3: Keranjang belanja dengan Provider
//
// Lapisan kode:
//   1. MODEL  -> Produk, CartItem (data, immutable)
//   2. STATE  -> CartModel (ChangeNotifier): logika keranjang
//   3. UI     -> KatalogPage & KeranjangPage ("view yang bodoh":
//                hanya memicu aksi dan menampilkan state)
//
// Syarat challenge:
//   - Tambah item dengan varian  -> CartModel.tambah()
//   - Hapus & kosongkan          -> CartModel.hapus() / kosongkan()
//   - Total real-time            -> getter totalAmount & totalItemsCount
//   - Sinkron minimal 2 halaman  -> Katalog (badge) & Keranjang (daftar+total)
// =====================================================================

const hijau = Color(0xFF03AC0E);
const merah = Color(0xFFE53935);

String rupiah(int n) =>
    'Rp${n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';

// ---------------------------- 1. MODEL -------------------------------
class Produk {
  final int id;
  final String nama;
  final int harga;
  final IconData ikon;
  final Color warna;
  final List<String> varian;
  const Produk(this.id, this.nama, this.harga, this.ikon, this.warna, this.varian);
}

const daftarProduk = <Produk>[
  Produk(1, 'Jam Tangan Pria Analog', 149000, Icons.watch, Colors.blue,
      ['Hitam', 'Biru', 'Perak']),
  Produk(2, 'Sepatu Lari Ringan', 215000, Icons.directions_run, Colors.orange,
      ['40', '41', '42', '43']),
  Produk(3, 'Headset Bluetooth', 89000, Icons.headphones, Colors.teal,
      ['Hitam', 'Putih']),
  Produk(4, 'Tas Ransel Laptop', 129000, Icons.backpack, Colors.purple,
      ['Abu-abu', 'Navy']),
  Produk(5, 'Speaker Mini Portable', 99000, Icons.speaker, Colors.pink,
      ['Merah', 'Hitam']),
  Produk(6, 'Kacamata Hitam Retro', 59000, Icons.wb_sunny, Colors.amber,
      ['Coklat', 'Hitam']),
];

// Satu baris di keranjang = produk + varian + jumlah (immutable)
class CartItem {
  final Produk produk;
  final String varian;
  final int jumlah;
  const CartItem(this.produk, this.varian, this.jumlah);

  int get subtotal => produk.harga * jumlah;

  // Dua item dianggap SAMA hanya kalau id DAN varian sama
  bool sama(Produk p, String v) => produk.id == p.id && varian == v;

  CartItem copyWith({int? jumlah}) =>
      CartItem(produk, varian, jumlah ?? this.jumlah);
}

// ---------------------------- 2. STATE -------------------------------
class CartModel extends ChangeNotifier {
  final List<CartItem> _items = [];

  // Hanya bisa dibaca dari luar (tidak bisa diubah langsung oleh UI)
  List<CartItem> get items => List.unmodifiable(_items);

  // Derived getters: dihitung dari _items, tidak disimpan terpisah
  int get totalAmount => _items.fold(0, (sum, i) => sum + i.subtotal);
  int get totalItemsCount => _items.fold(0, (sum, i) => sum + i.jumlah);
  bool get isEmpty => _items.isEmpty;

  void tambah(Produk p, String varian) {
    final i = _items.indexWhere((e) => e.sama(p, varian));
    if (i >= 0) {
      _items[i] = _items[i].copyWith(jumlah: _items[i].jumlah + 1);
    } else {
      _items.add(CartItem(p, varian, 1));
    }
    notifyListeners(); // memberi tahu semua halaman yang mendengarkan
  }

  void kurangi(CartItem item) {
    final i = _items.indexWhere((e) => e.sama(item.produk, item.varian));
    if (i < 0) return;
    if (_items[i].jumlah > 1) {
      _items[i] = _items[i].copyWith(jumlah: _items[i].jumlah - 1);
    } else {
      _items.removeAt(i);
    }
    notifyListeners();
  }

  void hapus(CartItem item) {
    _items.removeWhere((e) => e.sama(item.produk, item.varian));
    notifyListeners();
  }

  void kosongkan() {
    _items.clear();
    notifyListeners();
  }
}

// ---------------------------- MAIN -----------------------------------
void main() => runApp(
  // Provider dipasang di atas MaterialApp supaya SEMUA halaman bisa akses
  ChangeNotifierProvider(
    create: (_) => CartModel(),
    child: const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: KatalogPage(),
    ),
  ),
);

// ---------------------------- 3. UI: KATALOG -------------------------
class KatalogPage extends StatelessWidget {
  const KatalogPage({super.key});

  Future<void> _pilihVarian(BuildContext context, Produk p) async {
    final hasil = await showModalBottomSheet<String>(
      context: context,
      builder: (_) => PilihVarianSheet(produk: p),
    );
    if (hasil != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('${p.nama} ($hasil) ditambahkan'),
        duration: const Duration(seconds: 1),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    // select: halaman ini hanya rebuild kalau JUMLAH item berubah
    final jumlah = context.select<CartModel, int>((c) => c.totalItemsCount);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade400),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.search, color: Colors.grey),
                          SizedBox(width: 8),
                          Text('Cari di Tokopedia',
                              style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const KeranjangPage()),
                    ),
                    icon: Badge(
                      isLabelVisible: jumlah > 0,
                      label: Text('$jumlah'),
                      child: const Icon(Icons.shopping_cart_outlined),
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Rekomendasi untuk Kamu',
                    style:
                    TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                padding: const EdgeInsets.all(12),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 0.66,
                children: [
                  for (final p in daftarProduk) _kartu(context, p),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kartu(BuildContext context, Produk p) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: p.warna.withAlpha(60),
              borderRadius:
              const BorderRadius.vertical(top: Radius.circular(8)),
            ),
            child: Icon(p.ikon, size: 48, color: p.warna),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.nama,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 4),
              Text(rupiah(p.harga),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                height: 32,
                child: ElevatedButton(
                  // UI hanya MEMICU aksi, tidak menghitung apa pun
                  onPressed: () => _pilihVarian(context, p),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: hijau,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.zero,
                  ),
                  child: const Text('+ Keranjang',
                      style: TextStyle(fontSize: 12)),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

// Bottom sheet untuk memilih varian
// (state lokal "varian yang dipilih" cukup di sini, tidak perlu Provider)
class PilihVarianSheet extends StatefulWidget {
  final Produk produk;
  const PilihVarianSheet({super.key, required this.produk});

  @override
  State<PilihVarianSheet> createState() => _PilihVarianSheetState();
}

class _PilihVarianSheetState extends State<PilihVarianSheet> {
  late String dipilih = widget.produk.varian.first;

  @override
  Widget build(BuildContext context) {
    final p = widget.produk;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(p.nama,
              style:
              const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          Text(rupiah(p.harga), style: const TextStyle(color: hijau)),
          const SizedBox(height: 16),
          const Text('Pilih varian'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final v in p.varian)
                ChoiceChip(
                  label: Text(v),
                  selected: v == dipilih,
                  onSelected: (_) => setState(() => dipilih = v),
                ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                // read: hanya memicu aksi, tanpa rebuild
                context.read<CartModel>().tambah(p, dipilih);
                Navigator.pop(context, dipilih);
              },
              style: ElevatedButton.styleFrom(
                  backgroundColor: hijau, foregroundColor: Colors.white),
              child: const Text('Tambah ke Keranjang'),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------- 3. UI: KERANJANG -----------------------
class KeranjangPage extends StatelessWidget {
  const KeranjangPage({super.key});

  @override
  Widget build(BuildContext context) {
    // watch: halaman ini rebuild setiap keranjang berubah
    final cart = context.watch<CartModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Keranjang'),
        actions: [
          if (!cart.isEmpty)
            TextButton(
              onPressed: () => context.read<CartModel>().kosongkan(),
              child: const Text('Kosongkan', style: TextStyle(color: merah)),
            ),
        ],
      ),
      body: cart.isEmpty
          ? const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.shopping_cart_outlined,
                size: 64, color: Colors.grey),
            SizedBox(height: 8),
            Text('Keranjang masih kosong'),
          ],
        ),
      )
          : ListView.separated(
        itemCount: cart.items.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (_, i) => _baris(context, cart.items[i]),
      ),
      bottomNavigationBar: cart.isEmpty
          ? null
          : Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)],
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Total (${cart.totalItemsCount} barang)',
                        style: const TextStyle(color: Colors.grey)),
                    Text(rupiah(cart.totalAmount),
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: () {}, // demo, tidak ada checkout sungguhan
                style: ElevatedButton.styleFrom(
                    backgroundColor: hijau,
                    foregroundColor: Colors.white),
                child: const Text('Checkout'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _baris(BuildContext context, CartItem item) {
    final cart = context.read<CartModel>();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: item.produk.warna.withAlpha(60),
            child: Icon(item.produk.ikon, color: item.produk.warna),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.produk.nama,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                Text('Varian: ${item.varian}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
                Text(rupiah(item.subtotal),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => cart.kurangi(item),
            icon: const Icon(Icons.remove_circle_outline),
          ),
          Text('${item.jumlah}'),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => cart.tambah(item.produk, item.varian),
            icon: const Icon(Icons.add_circle_outline),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => cart.hapus(item),
            icon: const Icon(Icons.delete_outline, color: merah),
          ),
        ],
      ),
    );
  }
}
