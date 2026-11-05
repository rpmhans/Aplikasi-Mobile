import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/lokasi_state.dart';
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
      appBar: AppBar(
        titleSpacing: 16,
        title: GestureDetector(
          onTap: () => context.go('/lokasi'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Antar ke',
                  style: TextStyle(fontSize: 11, color: Colors.grey)),
              Text('${lokasi.ringkas} ▾',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(60, 34),
                shape: const StadiumBorder(),
              ),
              onPressed: () {}, // nanti: layar notifikasi
              child: const Text('Notif'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Pencarian
            const TextField(
              decoration: InputDecoration(hintText: 'Mau makan apa hari ini?'),
            ),
            const SizedBox(height: 12),

            // Banner voucher
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: AppColors.gradient,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Voucher ongkir untuk order pertama',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold)),
                  SizedBox(height: 2),
                  Text('Banner promo / pengumuman',
                      style: TextStyle(color: Colors.white70, fontSize: 11)),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Kategori
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _KategoriItem(Icons.restaurant, 'Makanan'),
                _KategoriItem(Icons.local_drink, 'Minuman'),
                _KategoriItem(Icons.cookie, 'Snack'),
                _KategoriItem(Icons.local_offer, 'Promo'),
              ],
            ),
            const SizedBox(height: 16),

            // Filter cepat
            Wrap(
              spacing: 8,
              children: ['Terlaris', 'Termurah', 'Buka sekarang']
                  .map((f) => ChoiceChip(
                label: Text(f),
                selected: _filter == f,
                onSelected: (_) => setState(() => _filter = f),
              ))
                  .toList(),
            ),
            const SizedBox(height: 20),

            // Top 5
            const Text('Top 5 minggu ini',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SizedBox(
              height: 150,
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
            const SizedBox(height: 20),

            // Kantin per fakultas
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Kantin per fakultas',
                    style:
                    TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                TextButton(
                  onPressed: () {}, // nanti: daftar semua kantin
                  child: const Text('Lihat semua ›'),
                ),
              ],
            ),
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
    );
  }
}

class _KategoriItem extends StatelessWidget {
  final IconData ikon;
  final String label;
  const _KategoriItem(this.ikon, this.label);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: const Color(0xFFFFE9EC),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(ikon),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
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
      width: 150,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFFFB3C1)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 50,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFFFE9EC),
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: const Text('IMG', style: TextStyle(fontSize: 10)),
          ),
          const SizedBox(height: 6),
          Text(menu.nama,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(kantin,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: Colors.grey)),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(harga,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.bold)),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9506E),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text('#$peringkat',
                    style:
                    const TextStyle(color: Colors.white, fontSize: 10)),
              ),
            ],
          ),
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
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: const Color(0xFFFFB3C1)),
      ),
      child: ListTile(
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFFFFE9EC),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.storefront),
        ),
        title: Text(kantin.nama,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('Fakultas ${kantin.fakultas}'),
        trailing: Text(
          kantin.buka ? 'Buka' : 'Tutup',
          style: TextStyle(
            color: kantin.buka ? Colors.green : Colors.red,
            fontWeight: FontWeight.bold,
          ),
        ),
        onTap: () => context.push('/stan/${kantin.id}'), // nanti: buka Halaman Stan (P05)
      ),
    );
  }
}