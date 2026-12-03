import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/cart_state.dart';
import '../../core/format.dart';
import '../../core/lokasi_state.dart';
import '../../core/order_state.dart';
import '../../models/canteen.dart';
import '../../models/menu.dart';
import '../../models/order.dart';
import '../../core/kantin_live.dart';
import '../../service/mock_menu_repository.dart';
import '../../models/drop_point.dart';

const int ongkirFlat = 3000;

// Kartu putih bersudut bulat dengan garis pink (dipakai di seluruh layar ini)
BoxDecoration _kartu([double radius = 20]) => BoxDecoration(
  color: AppColors.surface,
  borderRadius: BorderRadius.circular(radius),
  border: Border.all(color: AppColors.border),
);

PreferredSizeWidget _barAtas(String judul) => AppBar(
  title: Text(judul,
      style: const TextStyle(
          color: Colors.white, fontWeight: FontWeight.bold)),
  backgroundColor: AppColors.primary,
  foregroundColor: Colors.white,
  elevation: 0,
);

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _repo = MockMenuRepository();
  final _catatanController = TextEditingController();
  Future<(Canteen, List<Menu>)>? _cek;
  String _metode = 'delivery'; // 'delivery' atau 'pickup'
  bool _mengirim = false;
  bool _catatanTerisi = false;

  @override
  void dispose() {
    _catatanController.dispose();
    super.dispose();
  }

  Future<(Canteen, List<Menu>)> _muatCek(String idCanteen) async {
    final k = await _repo.ambilKantinById(idCanteen);
    final m = await _repo.ambilMenu(idCanteen: idCanteen);
    return (k, m);
  }

  // P13: ganti lokasi, titik antar dari tabel drop_points
  Future<void> _gantiLokasi() async {
    final lokasi = context.read<LokasiState>();
    final messenger = ScaffoldMessenger.of(context);
    List<TitikAntar> titik;
    try {
      titik = await _repo.ambilTitikAntar();
    } catch (e) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Gagal memuat titik antar')));
      return;
    }
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Ganti lokasi antar',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            ...titik.map((t) {
              final dipilih = lokasi.idDropPoint == t.id;
              return ListTile(
                title: Text('${t.gedung}, ${t.lantaiTampil}'),
                subtitle: Text('Fakultas ${t.fakultas}'),
                trailing: dipilih
                    ? const Icon(Icons.check, color: AppColors.primary)
                    : null,
                onTap: () async {
                  await lokasi.simpan(
                    idDropPoint: t.id,
                    fakultas: t.fakultas,
                    gedung: t.gedung,
                    lantai: t.lantaiTampil,
                    catatan: lokasi.catatan,
                  );
                  if (sheetContext.mounted) Navigator.pop(sheetContext);
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  Future<void> _pesan(Canteen kantin) async {
    final cart = context.read<CartState>();
    final lokasi = context.read<LokasiState>();
    final orders = context.read<OrderState>();
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _mengirim = true);

    // Cek ulang tepat sebelum kirim: stan bisa saja baru tutup
    try {
      final segar = await _repo.ambilKantinById(kantin.id);
      if (!segar.buka) {
        if (!mounted) return;
        setState(() => _mengirim = false);
        context.read<KantinLive>().muat();
        messenger.showSnackBar(SnackBar(
            content: Text(
                '${kantin.nama} baru saja tutup. Pesanan belum bisa dikirim.')));
        return;
      }
    } catch (_) {
      // Gagal mengecek: biarkan server yang memutuskan
    }

    final antar = _metode == 'delivery';
    final hasil = await orders.checkout(
      idCanteen: kantin.id,
      items: cart.items
          .map((i) => {'menu_id': i.menu.id, 'qty': i.qty})
          .toList(),
      antar: antar,
      idDropPoint: antar ? lokasi.idDropPoint : null,
      catatan: antar ? _catatanController.text.trim() : null,
    );

    if (!mounted) return;
    setState(() => _mengirim = false);

    if (hasil.$2 != null) {
      messenger.showSnackBar(SnackBar(content: Text(hasil.$2!)));
      return;
    }
    router.go('/pesanan-terkirim/${hasil.$1!.id}');
    cart.kosongkan();
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartState>();
    final lokasi = context.watch<LokasiState>();

    // P09: keranjang kosong
    if (cart.kosong) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: _barAtas('Keranjang'),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: const BoxDecoration(
                  color: AppColors.placeholder,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.shopping_basket_outlined,
                    size: 44, color: AppColors.primary),
              ),
              const SizedBox(height: 16),
              const Text('Keranjangmu masih kosong',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 16),
              SizedBox(
                width: 200,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () => context.go('/buyer'),
                  child: const Text('Cari menu',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Isi catatan awal dari lokasi tersimpan (sekali saja)
    if (!_catatanTerisi) {
      _catatanController.text = lokasi.catatan;
      _catatanTerisi = true;
    }

    _cek ??= _muatCek(cart.idCanteen!);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _barAtas('Keranjang dan checkout'),
      body: FutureBuilder<(Canteen, List<Menu>)>(
        future: _cek,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError || snap.data == null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Gagal memuat keranjang'),
                  TextButton(
                    onPressed: () => setState(() => _cek = null),
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            );
          }

          final (kantin, menuTerbaru) = snap.data!;
          final antar = _metode == 'delivery';
          final ongkir = antar ? ongkirFlat : 0;
          final total = cart.subtotal + ongkir;

          // P14: item yang stoknya habis di server
          final habis = cart.items
              .where((i) =>
              menuTerbaru.any((m) => m.id == i.menu.id && !m.tersedia))
              .map((i) => i.menu.nama)
              .toList();
          // P15: stan tutup
          final tutup = !context.watch<KantinLive>().bukaDari(kantin);

          final bisaPesan = !tutup &&
              habis.isEmpty &&
              !_mengirim &&
              (!antar || lokasi.punyaLokasi);

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    if (tutup)
                      _Peringatan(
                          '${kantin.nama} sedang tutup. Pesanan belum bisa dikirim.'),
                    if (habis.isNotEmpty)
                      _Peringatan(
                          'Stok habis: ${habis.join(', ')}. Hapus item itu untuk melanjutkan.'),

                    // Metode penerimaan (pil)
                    _PilihMetode(
                      nilai: _metode,
                      onUbah: (v) => setState(() => _metode = v),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      antar
                          ? 'Ongkir flat ${rupiah(ongkirFlat)} · dihitung server'
                          : 'Ambil langsung di ${kantin.nama}. Tidak ada ongkir.',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.muted),
                    ),
                    const SizedBox(height: 16),

                    // Lokasi antar (hanya untuk diantar)
                    if (antar) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: _kartu(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: const BoxDecoration(
                                    color: AppColors.placeholder,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.location_on,
                                      color: AppColors.primary, size: 22),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      const Text('Lokasi drop point',
                                          style: TextStyle(
                                              fontSize: 11,
                                              color: AppColors.muted)),
                                      Text(
                                        lokasi.punyaLokasi
                                            ? '${lokasi.gedung}, ${lokasi.lantai}'
                                            : 'Belum ada lokasi antar',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                ),
                                TextButton(
                                  onPressed: _gantiLokasi,
                                  child: Text(
                                    lokasi.punyaLokasi ? 'Ubah' : 'Pilih',
                                    style: const TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _catatanController,
                              decoration: const InputDecoration(
                                hintText: 'Isi catatan lokasi (opsional)',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // Daftar item
                    Row(
                      children: [
                        const Icon(Icons.storefront,
                            size: 20, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(kantin.nama,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 16)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...cart.items.map((i) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
                      decoration: _kartu(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(i.menu.nama,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold)),
                                Text(rupiah(i.menu.harga),
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.muted)),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => cart.kurang(i.menu),
                            color: AppColors.primary,
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          Text('${i.qty}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold)),
                          IconButton(
                            onPressed: () => cart.tambah(i.menu),
                            color: AppColors.primary,
                            icon: const Icon(Icons.add_circle),
                          ),
                        ],
                      ),
                    )),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.placeholder,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                                'Ada lagi yang mau dibeli?\nMasih bisa tambah menu lain, ya.',
                                style: TextStyle(fontSize: 12)),
                          ),
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              side: const BorderSide(color: AppColors.primary),
                              shape: const StadiumBorder(),
                            ),
                            onPressed: () => context.pop(),
                            child: const Text('Tambah'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Ringkasan pembayaran
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: _kartu(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Ringkasan pembayaran',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 10),
                          _BarisHarga('Subtotal', rupiah(cart.subtotal)),
                          if (antar) _BarisHarga('Ongkir', rupiah(ongkir)),
                          const Divider(color: AppColors.border),
                          _BarisHarga('Total pembayaran', rupiah(total),
                              tebal: true),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Metode pembayaran
                    const Text('Metode pembayaran',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 10),
                    Container(
                      decoration: _kartu(),
                      child: const Column(
                        children: [
                          ListTile(
                            leading: Icon(Icons.radio_button_checked,
                                color: AppColors.primary),
                            title: Text('Tunai (COD)'),
                          ),
                          ListTile(
                            enabled: false,
                            leading: Icon(Icons.radio_button_off),
                            title: Text('QRIS / e-wallet · segera hadir'),
                          ),
                        ],
                      ),
                    ),
                    if (antar && !lokasi.punyaLokasi)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text('Pilih lokasi antar dulu untuk memesan.',
                            style: TextStyle(
                                color: AppColors.danger, fontSize: 12)),
                      ),
                  ],
                ),
              ),

              // Tombol pesan
              Container(
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  borderRadius:
                  BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: AppColors.border,
                          disabledForegroundColor: Colors.white,
                          elevation: 0,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: bisaPesan ? () => _pesan(kantin) : null,
                        child: Text('Pesan · ${rupiah(total)}',
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Pilihan metode berbentuk pil: Diantar kurir atau Ambil sendiri.
class _PilihMetode extends StatelessWidget {
  final String nilai; // 'delivery' atau 'pickup'
  final ValueChanged<String> onUbah;
  const _PilihMetode({required this.nilai, required this.onUbah});

  Widget _opsi(String v, IconData ikon, String label) {
    final aktif = nilai == v;
    return Expanded(
      child: GestureDetector(
        onTap: () => onUbah(v),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: aktif ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(ikon,
                  size: 18, color: aktif ? Colors.white : AppColors.muted),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: aktif ? Colors.white : AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _opsi('delivery', Icons.delivery_dining, 'Diantar kurir'),
          _opsi('pickup', Icons.shopping_bag_outlined, 'Ambil sendiri'),
        ],
      ),
    );
  }
}

class _BarisHarga extends StatelessWidget {
  final String label;
  final String nilai;
  final bool tebal;
  const _BarisHarga(this.label, this.nilai, {this.tebal = false});

  @override
  Widget build(BuildContext context) {
    final gaya = TextStyle(
      fontWeight: tebal ? FontWeight.bold : FontWeight.normal,
      fontSize: tebal ? 18 : 14,
      color: tebal ? AppColors.primary : AppColors.text,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: tebal
                  ? const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)
                  : gaya),
          Text(nilai, style: gaya),
        ],
      ),
    );
  }
}

class _Peringatan extends StatelessWidget {
  final String teks;
  const _Peringatan(this.teks);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.dangerBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: AppColors.danger, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(teks, style: const TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
  }
}