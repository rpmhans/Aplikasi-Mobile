import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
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
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24)),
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
              child: const Text('Ganti',
                  style: TextStyle(fontWeight: FontWeight.bold)),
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
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Halaman stan',
            style:
            TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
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
            padding: const EdgeInsets.all(20),
            children: [
              // Kartu identitas stan
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: AppColors.gradient,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: const BoxDecoration(
                        color: Color(0x40FFFFFF),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.storefront,
                          color: Colors.white, size: 28),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(kantin.nama,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 2),
                          Text('Fakultas ${kantin.fakultas} · Ambil / Antar',
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 12)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        kantin.buka ? 'Buka' : 'Tutup',
                        style: TextStyle(
                          color:
                          kantin.buka ? AppColors.accent : AppColors.danger,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (!kantin.buka) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0x1FC62828),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.error_outline,
                          color: AppColors.danger, size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text('Stan sedang tutup, belum bisa memesan.',
                            style: TextStyle(color: AppColors.danger)),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),

              // Filter kategori (pil)
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: ['Semua', 'Makanan', 'Minuman']
                      .map((k) => _FilterPil(
                    label: k,
                    aktif: _kategori == k,
                    onTap: () => setState(() => _kategori = k),
                  ))
                      .toList(),
                ),
              ),
              const SizedBox(height: 16),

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
          : Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  shape: const StadiumBorder(),
                ),
                onPressed: () => context.push('/keranjang'),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                        '${cart.totalItem} item · ${rupiah(cart.subtotal)}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold)),
                    const Text('Lihat keranjang ›',
                        style:
                        TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterPil extends StatelessWidget {
  final String label;
  final bool aktif;
  final VoidCallback onTap;
  const _FilterPil({
    required this.label,
    required this.aktif,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: aktif ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: aktif ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: aktif ? Colors.white : AppColors.text,
            fontWeight: FontWeight.bold,
            fontSize: 13,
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
      aksi = Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: const Text('Habis',
            style: TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.bold,
                fontSize: 12)),
      );
    } else if (qty == 0) {
      aksi = SizedBox(
        height: 36,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            side: BorderSide(
                color: bisaPesan ? AppColors.primary : AppColors.border),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            shape: const StadiumBorder(),
          ),
          onPressed: bisaPesan ? onTambah : null,
          child: const Text('Tambah',
              style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      );
    } else {
      aksi = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
              onPressed: onKurang,
              color: AppColors.primary,
              icon: const Icon(Icons.remove_circle_outline)),
          Text('$qty', style: const TextStyle(fontWeight: FontWeight.bold)),
          IconButton(
              onPressed: bisaPesan ? onTambah : null,
              color: AppColors.primary,
              icon: const Icon(Icons.add_circle)),
        ],
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          // Tempat foto menu (nanti diisi foto dari database)
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: AppColors.placeholder,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.restaurant, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(menu.nama,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(rupiah(menu.harga),
                    style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 13)),
              ],
            ),
          ),
          aksi,
        ],
      ),
    );
  }
}