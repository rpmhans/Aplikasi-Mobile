import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/cart_state.dart';
import '../../core/format.dart';
import '../../core/order_state.dart';
import '../../models/order.dart';
import '../../service/mock_menu_repository.dart';

class TrackingScreen extends StatelessWidget {
  final String idOrder;
  const TrackingScreen({super.key, required this.idOrder});

  static const _akhir = [
    'selesai',
    'ditolak',
    'dibatalkan',
    'dibatalkan_otomatis',
  ];

  void _kembali(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/buyer?tab=1');
    }
  }

  // P25: dialog batalkan pesanan
  Future<void> _batalkan(BuildContext context, Order o) async {
    final orders = context.read<OrderState>();
    final ya = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Batalkan pesanan?'),
        content: const Text(
            'Pesanan belum diproses. Dana non-tunai dikembalikan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Tidak'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ya, batalkan'),
          ),
        ],
      ),
    );
    if (ya == true) {
      orders.batalkan(o.id);
      if (context.mounted) context.go('/buyer?tab=1');
    }
  }

  // Isi keranjang dari pesanan lama, lalu buka keranjang
  Future<void> _pesanUlang(BuildContext context, Order o) async {
    final cart = context.read<CartState>();
    final menu = await MockMenuRepository().ambilMenu(idCanteen: o.idCanteen);
    cart.kosongkan();
    for (final it in o.items) {
      final cocok = menu.where((m) => m.id == it.idMenu && m.tersedia).toList();
      if (cocok.isEmpty) continue;
      for (var n = 0; n < it.qty; n++) {
        cart.tambah(cocok.first);
      }
    }
    if (context.mounted) context.push('/keranjang');
  }

  Widget _stepper(Order o) {
    final langkah = o.antar
        ? ['Menunggu Konfirmasi', 'Diproses', 'Menunggu Kurir', 'Diantar', 'Selesai']
        : ['Menunggu Konfirmasi', 'Diproses', 'Siap diambil', 'Selesai'];
    final alur = o.antar ? OrderState.alurAntar : OrderState.alurAmbil;
    final sekarang = alur.indexOf(o.status);

    return Column(
      children: [
        for (var i = 0; i < langkah.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Icon(
                  i < sekarang
                      ? Icons.circle
                      : i == sekarang
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  size: 20,
                  color: i <= sekarang ? Colors.black : Colors.grey,
                ),
                const SizedBox(width: 12),
                Text(
                  langkah[i],
                  style: TextStyle(
                    fontWeight:
                    i == sekarang ? FontWeight.bold : FontWeight.normal,
                    color: i > sekarang ? Colors.grey : null,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _kotak({required Widget child, Color? warna}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: warna,
        border: Border.all(color: const Color(0xFFFFB3C1)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }

  Widget _banner(String judul, String isi) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        border: Border.all(color: Colors.black54),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('! $judul', style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(isi, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  Widget _tombolPesanUlang(BuildContext context, Order o) {
    return Column(
      children: [
        ElevatedButton(
          onPressed: () => _pesanUlang(context, o),
          child: const Text('Pesan ulang'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () => context.go('/buyer?tab=0'),
          child: const Text('Pilih stan lain'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrderState>();
    final o = orders.byId(idOrder);

    if (o == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Pesanan')),
        body: const Center(child: Text('Pesanan tidak ditemukan')),
      );
    }

    final akhir = _akhir.contains(o.status);

    // ---------- Isi layar ----------
    Widget isi;
    if (o.status == 'selesai') {
      // P26
      isi = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 48),
          const Icon(Icons.celebration_outlined, size: 64),
          const SizedBox(height: 12),
          const Text('Pesanan sampai!',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text('Selamat menikmati. Bagaimana pesananmu?',
              style: TextStyle(color: Colors.grey)),
        ],
      );
    } else if (o.status == 'ditolak') {
      // P24
      isi = Column(
        children: [
          _banner('Pesanan ditolak ${o.namaKantin}',
              'Alasan: ${o.alasan}. Pembayaran tunai: tidak ada tagihan. Non-tunai: dana dikembalikan.'),
          _kotak(
            child: Column(
              children: [
                for (final it in o.items)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${it.qty}× ${it.nama}'),
                      Text(rupiah(it.harga * it.qty)),
                    ],
                  ),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    Text(rupiah(o.total),
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    } else if (o.status == 'dibatalkan_otomatis') {
      // P23
      isi = _banner('Pesanan dibatalkan otomatis',
          'Stan tidak merespons dalam batas waktu. Dana non-tunai dikembalikan.');
    } else if (o.status == 'dibatalkan') {
      isi = _banner('Pesanan dibatalkan', 'Kamu membatalkan pesanan ini.');
    } else {
      // P19, P20, P21, P22: stepper
      isi = Column(
        children: [
          _stepper(o),
          if (o.antar && o.status == 'diantar')
            _kotak(
              child: Row(
                children: [
                  const CircleAvatar(child: Icon(Icons.person)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Kurir: Rizky',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        Text('Menuju ${o.lokasi}',
                            style: const TextStyle(
                                fontSize: 12, color: Colors.grey)),
                      ],
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () => ScaffoldMessenger.of(context)
                        .showSnackBar(const SnackBar(
                        content: Text('Chat belum tersedia'))),
                    child: const Text('Chat'),
                  ),
                ],
              ),
            ),
          if (o.antar && o.status == 'menunggu_kurir' && !o.kurirTelat)
            _kotak(child: const Text('Mencari kurir untuk pesananmu...')),
          // P22: kurir tidak ada
          if (o.antar && o.status == 'menunggu_kurir' && o.kurirTelat)
            _kotak(
              warna: const Color(0xFFFFFFFF),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Belum ada kurir yang mengambil',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  const Text(
                      'Sudah 10 menit. Ambil sendiri di stan, atau batalkan pesanan (dana non-tunai dikembalikan).',
                      style: TextStyle(fontSize: 12)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => orders.jadikanAmbilSendiri(o.id),
                          child: const Text('Ambil sendiri'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48)),
                          onPressed: () => _batalkan(context, o),
                          child: const Text('Batalkan'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          // P21: kode ambil
          if (!o.antar && o.status == 'siap_diambil') ...[
            _kotak(
              child: Column(
                children: [
                  const Text('Kode ambil',
                      style: TextStyle(fontSize: 12, color: Colors.grey)),
                  Text(o.kode,
                      style: const TextStyle(
                          fontSize: 40, fontWeight: FontWeight.bold)),
                  Text('Tunjukkan ke ${o.namaKantin}',
                      style:
                      const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            _kotak(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Ambil di',
                      style: TextStyle(fontSize: 11, color: Colors.grey)),
                  Text(o.namaKantin,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
        ],
      );
    }

    // ---------- Tombol bawah ----------
    final List<Widget> bawah = [];
    if (o.status == 'selesai') {
      bawah.addAll([
        ElevatedButton(
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Beri rating (P31) segera dibuat'))),
          child: const Text('Beri rating'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Komplain (P34) segera dibuat'))),
          child: const Text('Ada masalah? Ajukan komplain'),
        ),
        TextButton(
          onPressed: () => context.go('/buyer?tab=2'),
          child: const Text('Selesai'),
        ),
      ]);
    } else if (o.status == 'ditolak' ||
        o.status == 'dibatalkan_otomatis' ||
        o.status == 'dibatalkan') {
      bawah.add(_tombolPesanUlang(context, o));
    } else {
      // Pembeli hanya boleh membatalkan sebelum Diproses
      if (o.status == 'menunggu_konfirmasi') {
        bawah.add(OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () => _batalkan(context, o),
          child: const Text('Batalkan'),
        ));
        bawah.add(const SizedBox(height: 8));
      }
      // Tombol simulasi (SEMENTARA, dibuang saat backend tersambung)
      bawah.add(TextButton(
        onPressed: () => orders.lanjut(o.id),
        child: const Text('Simulasi: lanjut status'),
      ));
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => _kembali(context),
        ),
        title: Text('Pesanan #${o.id}'),
        actions: [
          if (!akhir)
            PopupMenuButton<String>(
              tooltip: 'Simulasi (sementara)',
              icon: const Icon(Icons.bug_report_outlined),
              onSelected: (v) {
                if (v == 'telat') orders.tandaiKurirTelat(o.id);
                if (v == 'tolak') orders.tolak(o.id, 'stok habis');
                if (v == 'otomatis') orders.batalOtomatis(o.id);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'telat', child: Text('Kurir tidak ada (P22)')),
                PopupMenuItem(value: 'tolak', child: Text('Ditolak stan (P24)')),
                PopupMenuItem(value: 'otomatis', child: Text('Batal otomatis (P23)')),
              ],
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [isi],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: bawah,
          ),
        ),
      ),
    );
  }
}