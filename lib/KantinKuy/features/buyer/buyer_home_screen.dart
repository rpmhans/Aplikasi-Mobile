import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/lokasi_state.dart';
import '../../core/widgets/header_melengkung.dart';
import '../../models/canteen.dart';
import '../../models/menu.dart';
import '../../service/mock_menu_repository.dart';
import '../../core/app_theme.dart';

class BuyerHomeScreen extends StatefulWidget {
  const BuyerHomeScreen({super.key});

  @override
  State<BuyerHomeScreen> createState() => _BuyerHomeScreenState();
}

class _BuyerHomeScreenState extends State<BuyerHomeScreen> {
  final _repo = MockMenuRepository();
  late Future<List<Canteen>> _kantinFuture;
  late Future<List<Menu>> _top5Future;
  String _filter = 'Terlaris';

  @override
  void initState() {
    super.initState();
    _muat();
  }

  void _muat() {
    _kantinFuture = _repo.ambilKantin();
    _top5Future = _repo.ambilTop5();
  }

  String _rupiah(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return 'Rp$buf';
  }

  @override
  Widget build(BuildContext context) {
    final lokasi = context.watch<LokasiState>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Header melengkung: lokasi antar + notifikasi
          HeaderMelengkung(
            tinggi: 130,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => context.go('/lokasi'),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            color: Color(0x33FFFFFF),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.location_on,
                              color: Colors.white),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('Antar ke',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 12)),
                            Text('${lokasi.ringkas} ▾',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.notifications_none,
                        color: Colors.white),
                    onPressed: () {}, // nanti: layar notifikasi
                  ),
                ],
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Pencarian
                const TextField(
                  decoration: InputDecoration(
                    hintText: 'Mau makan apa hari ini?',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 16),

                // Banner voucher
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: AppColors.gradient,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Voucher ongkir untuk order pertama',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.bold)),
                      SizedBox(height: 4),
                      Text('Banner promo / pengumuman',
                          style:
                          TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Filter cepat (chip berbentuk pil)
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: ['Terlaris', 'Termurah', 'Buka sekarang']
                        .map((f) => _FilterPil(
                      label: f,
                      aktif: _filter == f,
                      onTap: () => setState(() => _filter = f),
                    ))
                        .toList(),
                  ),
                ),
                const SizedBox(height: 24),

                // Top 5
                const Text('Top 5 minggu ini',
                    style:
                    TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                SizedBox(
                  height: 176,
                  child: FutureBuilder<List<Menu>>(
                    future: _top5Future,
                    builder: (context, snap) {
                      if (snap.connectionState != ConnectionState.done) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snap.hasError) {
                        return Center(
                          child: TextButton(
                            onPressed: () => setState(_muat),
                            child: const Text('Gagal memuat. Coba lagi'),
                          ),
                        );
                      }
                      final menu = snap.data ?? [];
                      if (menu.isEmpty) {
                        return const Center(
                            child: Text('Belum ada menu yang memenuhi syarat'));
                      }
                      return ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: menu.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (_, i) => _Top5Card(
                          menu: menu[i],
                          kantin: _repo.namaKantin(menu[i].idCanteen),
                          harga: _rupiah(menu[i].harga),
                          peringkat: i + 1,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),

                // Kantin per fakultas
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Kantin per fakultas',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    TextButton(
                      onPressed: () {}, // nanti: daftar semua kantin
                      child: const Text('Lihat semua ›'),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                FutureBuilder<List<Canteen>>(
                  future: _kantinFuture,
                  builder: (context, snap) {
                    if (snap.connectionState != ConnectionState.done) {
                      return const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    if (snap.hasError) {
                      return Center(
                        child: TextButton(
                          onPressed: () => setState(_muat),
                          child: const Text('Gagal memuat. Coba lagi'),
                        ),
                      );
                    }
                    var kantin = snap.data ?? [];
                    if (_filter == 'Buka sekarang') {
                      kantin = kantin.where((k) => k.buka).toList();
                    }
                    if (kantin.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: Text('Belum ada kantin')),
                      );
                    }
                    return Column(
                      children: kantin.map((k) => _KantinCard(k)).toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Chip filter berbentuk pil: aktif = koral-pink, tidak aktif = putih.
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

class _Top5Card extends StatelessWidget {
  final Menu menu;
  final String kantin;
  final String harga;
  final int peringkat;
  const _Top5Card({
    required this.menu,
    required this.kantin,
    required this.harga,
    required this.peringkat,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 156,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tempat gambar menu (nanti diisi foto dari database)
          Stack(
            children: [
              Container(
                height: 70,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.placeholder,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.restaurant,
                    color: AppColors.primary, size: 28),
              ),
              Positioned(
                top: 6,
                left: 6,
                child: Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('#$peringkat',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(menu.nama,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(kantin,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: AppColors.muted)),
          const Spacer(),
          Text(harga,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary)),
        ],
      ),
    );
  }
}

class _KantinCard extends StatelessWidget {
  final Canteen kantin;
  const _KantinCard(this.kantin);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          onTap: () => context.push('/stan/${kantin.id}'),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppColors.placeholder,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.storefront,
                      color: AppColors.primary, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(kantin.nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 4),
                      Text('Fakultas ${kantin.fakultas}',
                          style: const TextStyle(
                              color: AppColors.muted, fontSize: 13)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: kantin.buka
                        ? const Color(0x1F1B8A3A)
                        : const Color(0x1FC62828),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    kantin.buka ? 'Buka' : 'Tutup',
                    style: TextStyle(
                      color: kantin.buka ? AppColors.accent : AppColors.danger,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}