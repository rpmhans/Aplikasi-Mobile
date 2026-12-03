import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/kantin_live.dart';
import '../../core/widgets/header_melengkung.dart';
import '../../models/canteen.dart';
import '../../service/mock_menu_repository.dart';

/// Layar "Lihat semua" dari beranda: seluruh kantin, bisa dicari
/// dan disaring per fakultas. Kantin yang buka ditampilkan lebih dulu.
class SemuaKantinScreen extends StatefulWidget {
  const SemuaKantinScreen({super.key});

  @override
  State<SemuaKantinScreen> createState() => _SemuaKantinScreenState();
}

class _SemuaKantinScreenState extends State<SemuaKantinScreen> {
  final _repo = MockMenuRepository();
  late Future<List<Canteen>> _future;
  String _cari = '';
  String _fakultas = 'Semua';

  @override
  void initState() {
    super.initState();
    _future = _repo.ambilKantin();
  }

  void _muatUlang() => setState(() => _future = _repo.ambilKantin());

  @override
  Widget build(BuildContext context) {
    final live = context.watch<KantinLive>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          HeaderMelengkung(
            tinggi: 110,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () =>
                    context.canPop() ? context.pop() : context.go('/buyer'),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'Semua kantin',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Canteen>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                }
                if (snap.hasError) {
                  return Center(
                    child: TextButton(
                      onPressed: _muatUlang,
                      child: const Text('Gagal memuat. Coba lagi'),
                    ),
                  );
                }

                final semua = snap.data ?? [];
                final daftarFakultas = <String>{
                  for (final k in semua) k.fakultas,
                }.toList()
                  ..sort();

                var tampil = semua.where((k) {
                  final cocokFak =
                      _fakultas == 'Semua' || k.fakultas == _fakultas;
                  final cocokCari = _cari.isEmpty ||
                      k.nama.toLowerCase().contains(_cari.toLowerCase());
                  return cocokFak && cocokCari;
                }).toList();

                // Yang buka di atas, sisanya urut nama
                tampil.sort((a, b) {
                  final ba = live.bukaDari(a) ? 0 : 1;
                  final bb = live.bukaDari(b) ? 0 : 1;
                  if (ba != bb) return ba.compareTo(bb);
                  return a.nama.compareTo(b.nama);
                });

                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async {
                    final f = _repo.ambilKantin();
                    setState(() => _future = f);
                    await f;
                  },
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    children: [
                      TextField(
                        onChanged: (v) => setState(() => _cari = v.trim()),
                        decoration: const InputDecoration(
                          hintText: 'Cari nama kantin',
                          prefixIcon: Icon(Icons.search),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 40,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            for (final f in ['Semua', ...daftarFakultas])
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(f == 'Semua' ? f : 'Fakultas $f'),
                                  selected: _fakultas == f,
                                  showCheckmark: false,
                                  selectedColor: AppColors.primary,
                                  backgroundColor: AppColors.surface,
                                  side: const BorderSide(
                                      color: AppColors.border),
                                  labelStyle: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: _fakultas == f
                                        ? Colors.white
                                        : AppColors.text,
                                  ),
                                  onSelected: (_) =>
                                      setState(() => _fakultas = f),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (tampil.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 48),
                          child: Center(
                            child: Text(
                              'Kantin tidak ditemukan',
                              style: TextStyle(color: AppColors.muted),
                            ),
                          ),
                        )
                      else
                        for (final k in tampil) _KartuKantin(k),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuKantin extends StatelessWidget {
  final Canteen kantin;
  const _KartuKantin(this.kantin);

  @override
  Widget build(BuildContext context) {
    final buka = context.watch<KantinLive>().bukaDari(kantin);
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
                    color: buka ? AppColors.successBg : AppColors.dangerBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    buka ? 'Buka' : 'Tutup',
                    style: TextStyle(
                      color: buka ? AppColors.accent : AppColors.danger,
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