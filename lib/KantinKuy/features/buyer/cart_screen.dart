import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/cart_state.dart';
import '../../core/format.dart';
import '../../core/lokasi_state.dart';
import '../../core/order_state.dart';
import '../../models/canteen.dart';
import '../../models/menu.dart';
import '../../models/order.dart';
import '../../service/mock_menu_repository.dart';

const int ongkirFlat = 3000;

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

  // P13: ganti lokasi (data contoh, nanti dari tabel drop_points)
  void _gantiLokasi() {
    const titik = [
      ('FT', 'Gedung A1', 'Lantai 1'),
      ('FT', 'Gedung A1', 'Lantai 2'),
      ('FT', 'Gedung A2', 'Lantai 1'),
      ('FEB', 'Gedung B1', 'Lantai 1'),
      ('FIP', 'Gedung C1', 'Lantai 1'),
      ('FMIPA', 'Gedung D1', 'Lantai 1'),
    ];
    final lokasi = context.read<LokasiState>();
    showModalBottomSheet(
      context: context,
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
              final dipilih = lokasi.fakultas == t.$1 &&
                  lokasi.gedung == t.$2 &&
                  lokasi.lantai == t.$3;
              return ListTile(
                title: Text('${t.$2}, ${t.$3}'),
                subtitle: Text('Fakultas ${t.$1}'),
                trailing: dipilih ? const Icon(Icons.check) : null,
                onTap: () async {
                  await lokasi.simpan(
                    fakultas: t.$1,
                    gedung: t.$2,
                    lantai: t.$3,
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

  void _pesan(Canteen kantin) {
    final cart = context.read<CartState>();
    final lokasi = context.read<LokasiState>();
    final orders = context.read<OrderState>();
    final router = GoRouter.of(context);

    setState(() => _mengirim = true);

    final antar = _metode == 'delivery';
    final order = orders.buat(
      idCanteen: kantin.id,
      namaKantin: kantin.nama,
      items: cart.items
          .map((i) => OrderItem(
          idMenu: i.menu.id,
          nama: i.menu.nama,
          qty: i.qty,
          harga: i.menu.harga))
          .toList(),
      deliveryType: _metode,
      lokasi: antar ? lokasi.ringkas : 'Ambil di ${kantin.nama}',
      catatan: antar ? _catatanController.text.trim() : '',
      subtotal: cart.subtotal,
      ongkir: antar ? ongkirFlat : 0,
    );

    router.go('/pesanan-terkirim/${order.id}');
    cart.kosongkan();
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartState>();
    final lokasi = context.watch<LokasiState>();

    // P09: keranjang kosong
    if (cart.kosong) {
      return Scaffold(
        appBar: AppBar(title: const Text('Keranjang')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.shopping_basket_outlined, size: 56),
              const SizedBox(height: 12),
              const Text('Keranjangmu masih kosong',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              SizedBox(
                width: 200,
                child: ElevatedButton(
                  onPressed: () => context.go('/buyer'),
                  child: const Text('Cari menu'),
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
      appBar: AppBar(title: const Text('Keranjang dan checkout')),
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
              .where((i) => menuTerbaru
              .any((m) => m.id == i.menu.id && !m.tersedia))
              .map((i) => i.menu.nama)
              .toList();
          // P15: stan tutup
          final tutup = !kantin.buka;

          final bisaPesan = !tutup &&
              habis.isEmpty &&
              !_mengirim &&
              (!antar || lokasi.punyaLokasi);

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (tutup)
                      _Peringatan('${kantin.nama} sedang tutup. Pesanan belum bisa dikirim.'),
                    if (habis.isNotEmpty)
                      _Peringatan('Stok habis: ${habis.join(', ')}. Hapus item itu untuk melanjutkan.'),

                    // Metode penerimaan
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'pickup', label: Text('Ambil sendiri')),
                          ButtonSegment(value: 'delivery', label: Text('Diantar kurir')),
                        ],
                        selected: {_metode},
                        onSelectionChanged: (s) =>
                            setState(() => _metode = s.first),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      antar
                          ? 'Ongkir flat ${rupiah(ongkirFlat)} · dihitung server'
                          : 'Ambil langsung di ${kantin.nama}. Tidak ada ongkir.',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 12),

                    // Lokasi antar (hanya untuk diantar)
                    if (antar) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0xFFFFB3C1)),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('Antar ke',
                                          style: TextStyle(fontSize: 11, color: Colors.grey)),
                                      Text(
                                        lokasi.punyaLokasi
                                            ? '${lokasi.gedung}, ${lokasi.lantai}'
                                            : 'Belum ada lokasi antar',
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                ),
                                OutlinedButton(
                                  onPressed: _gantiLokasi,
                                  child: Text(lokasi.punyaLokasi ? 'Ganti' : 'Pilih'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _catatanController,
                              decoration: const InputDecoration(
                                hintText: 'Isi catatan lokasi (opsional)',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Daftar item
                    Text(kantin.nama,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    ...cart.items.map((i) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(i.menu.nama,
                                    style: const TextStyle(fontWeight: FontWeight.bold)),
                                Text(rupiah(i.menu.harga),
                                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => cart.kurang(i.menu),
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          Text('${i.qty}',
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                          IconButton(
                            onPressed: () => cart.tambah(i.menu),
                            icon: const Icon(Icons.add_circle),
                          ),
                        ],
                      ),
                    )),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFFFB3C1)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text('Ada lagi yang mau dibeli?\nMasih bisa tambah menu lain, ya.',
                                style: TextStyle(fontSize: 12)),
                          ),
                          OutlinedButton(
                            onPressed: () => context.pop(),
                            child: const Text('Tambah'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Ringkasan pembayaran
                    const Text('Ringkasan pembayaran',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    _BarisHarga('Subtotal', rupiah(cart.subtotal)),
                    if (antar) _BarisHarga('Ongkir', rupiah(ongkir)),
                    const Divider(),
                    _BarisHarga('Total pembayaran', rupiah(total), tebal: true),
                    const SizedBox(height: 16),

                    // Metode pembayaran
                    const Text('Metode pembayaran',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFFFB3C1)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Column(
                        children: [
                          ListTile(
                            leading: Icon(Icons.radio_button_checked),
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
                            style: TextStyle(color: Colors.red, fontSize: 12)),
                      ),
                  ],
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: ElevatedButton(
                    onPressed: bisaPesan ? () => _pesan(kantin) : null,
                    child: Text('Pesan · ${rupiah(total)}'),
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

class _BarisHarga extends StatelessWidget {
  final String label;
  final String nilai;
  final bool tebal;
  const _BarisHarga(this.label, this.nilai, {this.tebal = false});

  @override
  Widget build(BuildContext context) {
    final gaya = TextStyle(fontWeight: tebal ? FontWeight.bold : FontWeight.normal);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(label, style: gaya), Text(nilai, style: gaya)],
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
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(teks, style: TextStyle(color: Colors.red.shade800)),
    );
  }
}