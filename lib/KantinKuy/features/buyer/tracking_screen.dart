import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/cart_state.dart';
import '../../core/format.dart';
import '../../core/order_state.dart';
import '../../core/widgets/header_melengkung.dart';
import '../../models/order.dart';
import '../../service/mock_menu_repository.dart';

// Kartu putih bersudut bulat dengan garis pink
BoxDecoration _kartu([double radius = 20]) => BoxDecoration(
  color: AppColors.surface,
  borderRadius: BorderRadius.circular(radius),
  border: Border.all(color: AppColors.border),
);

class TrackingScreen extends StatelessWidget {
  final String idOrder;
  const TrackingScreen({super.key, required this.idOrder});

  void _kembali(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/buyer?tab=1');
    }
  }

  // P25: dialog batalkan pesanan
  Future<void> _batalkan(BuildContext context, Order o) async {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Pembatalan belum tersedia di server.')));
    return;
    // (kode lama di bawah ini dibiarkan, dihidupkan lagi saat RPC tersedia)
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

  // Judul besar dan keterangan di header, sesuai status pesanan
  (String, String) _judul(Order o) {
    switch (o.status) {
      case 'menunggu_konfirmasi':
        return ('Menunggu konfirmasi', 'Pesananmu dikirim ke ${o.namaKantin}');
      case 'diproses':
        return ('Pesananmu diproses', '${o.namaKantin} sedang menyiapkan');
      case 'menunggu_kurir':
        return (
        o.kurirTelat ? 'Belum ada kurir' : 'Mencari kurir',
        'Pesananmu sudah siap diantar'
        );
      case 'diantar':
        return ('Pesanan sedang diantar', 'Menuju ${o.lokasi}');
      case 'siap_diambil':
        return ('Siap diambil', 'Ambil di ${o.namaKantin}');
      case 'selesai':
        return ('Pesanan sampai!', 'Selamat menikmati');
      case 'ditolak':
        return ('Pesanan ditolak', o.namaKantin);
      case 'dibatalkan_otomatis':
        return ('Dibatalkan otomatis', 'Stan tidak merespons');
      case 'dibatalkan':
        return ('Pesanan dibatalkan', 'Kamu membatalkan pesanan ini');
      default:
        return ('Pesanan #${o.id}', o.namaKantin);
    }
  }

  // Tombol utama berbentuk pil (pink)
  Widget _tombolUtama(String label, VoidCallback? onPressed,
      {double tinggi = 52}) {
    return SizedBox(
      width: double.infinity,
      height: tinggi,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.border,
          elevation: 0,
          shape: const StadiumBorder(),
        ),
        onPressed: onPressed,
        child: Text(label,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
      ),
    );
  }

  // Tombol sekunder berbentuk pil (garis pink)
  Widget _tombolTepi(String label, VoidCallback? onPressed,
      {double tinggi = 52}) {
    return SizedBox(
      width: double.infinity,
      height: tinggi,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary),
          shape: const StadiumBorder(),
        ),
        onPressed: onPressed,
        child: Text(label,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _stepper(Order o) {
    final langkah = o.antar
        ? ['Menunggu Konfirmasi', 'Diproses', 'Menunggu Kurir', 'Diantar', 'Selesai']
        : ['Menunggu Konfirmasi', 'Diproses', 'Siap diambil', 'Selesai'];
    final alur = o.antar ? OrderState.alurAntar : OrderState.alurAmbil;
    final sekarang = alur.indexOf(o.status);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _kartu(24),
      child: Column(
        children: [
          for (var i = 0; i < langkah.length; i++) ...[
            Row(
              children: [
                Icon(
                  i < sekarang
                      ? Icons.check_circle
                      : i == sekarang
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  size: 20,
                  color: i <= sekarang ? AppColors.primary : AppColors.border,
                ),
                const SizedBox(width: 12),
                Text(
                  langkah[i],
                  style: TextStyle(
                    fontWeight:
                    i == sekarang ? FontWeight.bold : FontWeight.normal,
                    color: i > sekarang ? AppColors.muted : AppColors.text,
                  ),
                ),
              ],
            ),
            if (i < langkah.length - 1)
              Padding(
                padding: const EdgeInsets.only(left: 9),
                child: SizedBox(
                  height: 22,
                  child: VerticalDivider(
                    width: 2,
                    thickness: 2,
                    color: i < sekarang ? AppColors.primary : AppColors.border,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _kotak({required Widget child, Color? warna}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: _kartu(24).copyWith(color: warna ?? AppColors.surface),
      child: child,
    );
  }

  Widget _banner(String judul, String isi) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0x1FC62828),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: AppColors.danger, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(judul,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, color: AppColors.danger)),
                const SizedBox(height: 2),
                Text(isi, style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Kotak satu digit untuk kode ambil
  Widget _kotakKode(String huruf) {
    return Container(
      width: 40,
      height: 50,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(
        color: AppColors.placeholder,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary, width: 2),
      ),
      alignment: Alignment.center,
      child: Text(huruf,
          style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.primary)),
    );
  }

  Widget _tombolPesanUlang(BuildContext context, Order o) {
    return Column(
      children: [
        _tombolUtama('Pesan ulang', () => _pesanUlang(context, o)),
        const SizedBox(height: 8),
        _tombolTepi('Pilih stan lain', () => context.go('/buyer?tab=0')),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrderState>();
    final o = orders.byId(idOrder);

    if (o == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Pesanan',
              style:
              TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        body: const Center(child: Text('Pesanan tidak ditemukan')),
      );
    }

    final (judul, keterangan) = _judul(o);

    // ---------- Isi layar ----------
    Widget isi;
    if (o.status == 'selesai') {
      // P26
      isi = Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: _kartu(24),
        child: Column(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(
                color: AppColors.placeholder,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.celebration_outlined,
                  size: 40, color: AppColors.primary),
            ),
            const SizedBox(height: 14),
            const Text('Pesanan sampai!',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            const Text('Selamat menikmati. Bagaimana pesananmu?',
                style: TextStyle(color: AppColors.muted)),
          ],
        ),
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
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${it.qty}× ${it.nama}'),
                        Text(rupiah(it.harga * it.qty)),
                      ],
                    ),
                  ),
                const Divider(color: AppColors.border),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    Text(rupiah(o.total),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary)),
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
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: AppColors.placeholder,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.two_wheeler,
                        color: AppColors.primary),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Kurir sedang mengantar',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 15)),
                        Text('Menuju ${o.lokasi}',
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.muted)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chat_bubble_outline,
                        color: AppColors.primary),
                    onPressed: () => context.push(Uri(
                      path: '/chat/${o.id}/pembeli_kurir',
                      queryParameters: {'nama': 'Kurir'},
                    ).toString()),
                  ),
                ],
              ),
            ),
          if (o.antar && o.status == 'menunggu_kurir' && !o.kurirTelat)
            _kotak(
              child: const Row(
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                  SizedBox(width: 12),
                  Text('Mencari kurir untuk pesananmu...'),
                ],
              ),
            ),
          // P22: kurir tidak ada
          if (o.antar && o.status == 'menunggu_kurir' && o.kurirTelat)
            _kotak(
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
                        child: _tombolUtama('Ambil sendiri',
                                () => orders.jadikanAmbilSendiri(o.id),
                            tinggi: 44),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _tombolTepi(
                            'Batalkan', () => _batalkan(context, o),
                            tinggi: 44),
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
                      style: TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final h in o.kode.split('')) _kotakKode(h),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text('Tunjukkan ke ${o.namaKantin}',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.muted)),
                ],
              ),
            ),
            _kotak(
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: AppColors.placeholder,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.storefront,
                        color: AppColors.primary, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Ambil di',
                            style: TextStyle(
                                fontSize: 11, color: AppColors.muted)),
                        Text(o.namaKantin,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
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
        _tombolUtama(
            'Beri rating',
                () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('Beri rating (P31) segera dibuat')))),
        const SizedBox(height: 8),
        _tombolTepi(
            'Ada masalah? Ajukan komplain',
                () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('Komplain (P34) segera dibuat')))),
        TextButton(
          onPressed: () => context.go('/buyer?tab=2'),
          child: const Text('Selesai'),
        ),
      ]);
    } else if (o.status == 'ditolak' ||
        o.status == 'dibatalkan_otomatis' ||
        o.status == 'dibatalkan') {
      bawah.add(_tombolPesanUlang(context, o));
    } else if (o.status == 'menunggu_konfirmasi') {
      // Pembeli hanya boleh membatalkan sebelum Diproses
      bawah.add(_tombolTepi('Batalkan', () => _batalkan(context, o)));
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          HeaderMelengkung(
            tinggi: 200,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () => _kembali(context),
                      ),
                      Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0x40FFFFFF),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text('#${o.id}',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 12)),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(judul,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        Text(keterangan,
                            style: const TextStyle(color: Colors.white70)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [isi],
            ),
          ),
        ],
      ),
      bottomNavigationBar: bawah.isEmpty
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: bawah,
            ),
          ),
        ),
      ),
    );
  }
}