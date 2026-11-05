import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/cart_state.dart';
import '../../core/format.dart';
import '../../models/canteen.dart';
import '../../models/menu.dart';
import '../../service/mock_menu_repository.dart';
import 'package:go_router/go_router.dart';

class StanScreen extends StatefulWidget {
  final String idCanteen;
  const StanScreen({super.key, required this.idCanteen});

  @override
  State<StanScreen> createState() => _StanScreenState();
}

class _StanScreenState extends State<StanScreen> {
  final _repo = MockMenuRepository();
  late Future<(Canteen, List<Menu>)> _data;
  String _kategori = 'Semua';

  @override
  void initState() {
    super.initState();
    _muat();
  }

  void _muat() {
    _data = () async {
      final k = await _repo.ambilKantinById(widget.idCanteen);
      final m = await _repo.ambilMenu(idCanteen: widget.idCanteen);
      return (k, m);
    }();
  }

  Future<void> _tambah(Menu m) async {
    final cart = context.read<CartState>();
    if (!cart.bolehTambah(m.idCanteen)) {
      final ganti = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Ganti stan?'),
          content: const Text(
              'Keranjangmu berisi menu dari stan lain. Satu pesanan hanya untuk satu stan. Kosongkan keranjang dan mulai dari stan ini?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Ganti'),
            ),
          ],
        ),
      );
      if (ganti != true) return;
      cart.kosongkan();
    }
    cart.tambah(m);
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartState>();

    return Scaffold(
      appBar: AppBar(title: const Text('Halaman Stan')),
      body: FutureBuilder<(Canteen, List<Menu>)>(
        future: _data,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError || snap.data == null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Gagal memuat stan'),
                  TextButton(
                    onPressed: () => setState(_muat),
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            );
          }

          final (kantin, semuaMenu) = snap.data!;
          final menu = _kategori == 'Semua'
              ? semuaMenu
              : semuaMenu.where((m) => m.kategori == _kategori).toList();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Foto stan (sementara kotak abu-abu)
              Container(
                height: 120,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFE9EC),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: const Text('Foto stan'),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(kantin.nama,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  Text(
                    kantin.buka ? 'Buka' : 'Tutup',
                    style: TextStyle(
                      color: kantin.buka ? Colors.green : Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Text('Fakultas ${kantin.fakultas} · Ambil / Antar',
                  style: const TextStyle(color: Colors.grey, fontSize: 12)),
              if (!kantin.buka) ...[
                const SizedBox(height: 8),
                const Text('Stan sedang tutup, belum bisa memesan.',
                    style: TextStyle(color: Colors.red)),
              ],
              const SizedBox(height: 12),

              // Filter kategori
              Wrap(
                spacing: 8,
                children: ['Semua', 'Makanan', 'Minuman']
                    .map((k) => ChoiceChip(
                  label: Text(k),
                  selected: _kategori == k,
                  onSelected: (_) => setState(() => _kategori = k),
                ))
                    .toList(),
              ),
              const SizedBox(height: 12),

              if (menu.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: Text('Belum ada menu')),
                ),

              ...menu.map((m) => _MenuRow(
                menu: m,
                qty: cart.qtyOf(m.id),
                bisaPesan: kantin.buka && m.tersedia,
                onTambah: () => _tambah(m),
                onKurang: () => cart.kurang(m),
              )),
            ],
          );
        },
      ),

      // Bilah ringkasan keranjang
      bottomNavigationBar: cart.kosong
          ? null
          : SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton(
            onPressed: () => context.push('/keranjang'),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${cart.totalItem} item · ${rupiah(cart.subtotal)}'),
                const Text('Lihat keranjang ›'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  final Menu menu;
  final int qty;
  final bool bisaPesan;
  final VoidCallback onTambah;
  final VoidCallback onKurang;

  const _MenuRow({
    required this.menu,
    required this.qty,
    required this.bisaPesan,
    required this.onTambah,
    required this.onKurang,
  });

  @override
  Widget build(BuildContext context) {
    Widget aksi;
    if (!menu.tersedia) {
      aksi = const Text('Habis', style: TextStyle(color: Colors.grey));
    } else if (qty == 0) {
      aksi = OutlinedButton(
        onPressed: bisaPesan ? onTambah : null,
        child: const Text('Tambah'),
      );
    } else {
      aksi = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
              onPressed: onKurang, icon: const Icon(Icons.remove_circle_outline)),
          Text('$qty', style: const TextStyle(fontWeight: FontWeight.bold)),
          IconButton(
              onPressed: bisaPesan ? onTambah : null,
              icon: const Icon(Icons.add_circle)),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFFFFE9EC),
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: const Text('IMG', style: TextStyle(fontSize: 10)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(menu.nama,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(rupiah(menu.harga),
                    style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          ),
          aksi,
        ],
      ),
    );
  }
}