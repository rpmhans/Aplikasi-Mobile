import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/courier_state.dart';
import '../../core/format.dart';
import '../../core/order_state.dart';
import '../../models/order.dart';

BoxDecoration _kartu([double radius = 24]) => BoxDecoration(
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

class CourierJobDetailScreen extends StatelessWidget {
  final String idOrder;
  const CourierJobDetailScreen({super.key, required this.idOrder});

  Future<void> _ambil(BuildContext context, Order o) async {
    final c = context.read<CourierState>();
    final orders = context.read<OrderState>();
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);

    final hasil = await c.ambilJob(orders, o.id);
    if (!context.mounted) return;

    if (hasil == 'ok') {
      c.pilihTab(1); // pindah ke tab Aktif
      router.pop();
    } else if (hasil == 'aktif') {
      messenger.showSnackBar(const SnackBar(
          content: Text('Selesaikan job aktif dulu sebelum mengambil lagi')));
    } else if (hasil == 'error') {
      messenger.showSnackBar(
          SnackBar(content: Text(c.galat ?? 'Terjadi kesalahan')));
    } else {
      // K04: kalah, diambil kurir lain
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24)),
          title: const Text('Job sudah diambil'),
          content: const Text('Kurir lain lebih dulu mengambil job ini.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Kembali ke board',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
      router.pop();
    }
  }

  // Satu titik di rute perjalanan
  Widget _langkahRute(
      IconData ikon, String judul, String nama, String keterangan) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: AppColors.placeholder,
          child: Icon(ikon, color: AppColors.primary, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(judul,
                  style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.muted,
                      fontWeight: FontWeight.bold)),
              Text(nama,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 14)),
              if (keterangan.isNotEmpty)
                Text(keterangan,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.muted)),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final o = context.watch<OrderState>().byId(idOrder);
    if (o == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: _barAtas('Job'),
        body: const Center(child: Text('Job tidak ditemukan')),
      );
    }

    final tersedia = o.status == 'menunggu_kurir';
    final ringkasItem = o.items.map((e) => '${e.qty}× ${e.nama}').join(', ');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _barAtas('Job #${o.id}'),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Ongkir untuk kurir
          Container(
            padding: const EdgeInsets.all(20),
            decoration: _kartu(),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Ongkir kamu',
                        style:
                        TextStyle(color: AppColors.muted, fontSize: 13)),
                    const SizedBox(height: 4),
                    Text(rupiah(o.ongkir),
                        style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary)),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    color: AppColors.placeholder,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.account_balance_wallet,
                      color: AppColors.primary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Rute perjalanan
          Container(
            padding: const EdgeInsets.all(20),
            decoration: _kartu(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Rincian perjalanan',
                    style:
                    TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 16),
                _langkahRute(Icons.storefront, 'Titik 1: Ambil makanan',
                    o.namaKantin, ringkasItem),
                const Padding(
                  padding: EdgeInsets.only(left: 17),
                  child: SizedBox(
                    height: 24,
                    child: VerticalDivider(
                        width: 2, thickness: 2, color: AppColors.border),
                  ),
                ),
                _langkahRute(
                  Icons.location_on,
                  'Titik 2: Antar ke pembeli',
                  o.lokasi,
                  o.catatan.isNotEmpty ? '"${o.catatan}"' : '',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Tagihan tunai
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.placeholder,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.payments_outlined, color: AppColors.primary),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text('Tagih tunai saat menyerahkan makanan',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 13)),
                ),
                Text(rupiah(o.total),
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary)),
              ],
            ),
          ),
          if (!tersedia)
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0x1FC62828),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Text('Job ini sudah tidak tersedia.',
                  style: TextStyle(color: AppColors.danger)),
            ),
        ],
      ),
      bottomNavigationBar: tersedia
          ? Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                  elevation: 0,
                  shape: const StadiumBorder(),
                ),
                onPressed: () => _ambil(context, o),
                child: Text('Ambil job · ${rupiah(o.ongkir)}',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
        ),
      )
          : null,
    );
  }
}