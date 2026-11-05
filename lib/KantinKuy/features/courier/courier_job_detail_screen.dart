import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/courier_state.dart';
import '../../core/format.dart';
import '../../core/order_state.dart';
import '../../models/order.dart';

class CourierJobDetailScreen extends StatelessWidget {
  final String idOrder;
  const CourierJobDetailScreen({super.key, required this.idOrder});

  Future<void> _ambil(BuildContext context, Order o) async {
    final c = context.read<CourierState>();
    final orders = context.read<OrderState>();
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);

    final hasil = c.ambilJob(orders, o.id);
    if (hasil == 'ok') {
      c.pilihTab(1); // pindah ke tab Aktif
      router.pop();
    } else if (hasil == 'aktif') {
      messenger.showSnackBar(const SnackBar(
          content: Text('Selesaikan job aktif dulu sebelum mengambil lagi')));
    } else {
      // K04
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Job sudah diambil'),
          content: const Text('Kurir lain lebih dulu mengambil job ini.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Kembali ke board'),
            ),
          ],
        ),
      );
      router.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = context.watch<OrderState>().byId(idOrder);
    if (o == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Job')),
        body: const Center(child: Text('Job tidak ditemukan')),
      );
    }

    final tersedia = o.status == 'menunggu_kurir';

    return Scaffold(
      appBar: AppBar(
        title: Text('Job #${o.id}'),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Simulasi (sementara)',
            icon: const Icon(Icons.bug_report_outlined),
            onSelected: (_) =>
                context.read<CourierState>().simulasiJobDiambilLain(),
            itemBuilder: (_) => const [
              PopupMenuItem(
                  value: 'kalah', child: Text('Job diambil kurir lain (K04)')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Ambil di: ${o.namaKantin}',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('Antar ke: ${o.lokasi}',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          if (o.catatan.isNotEmpty)
            Text('"${o.catatan}"',
                style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFFFB3C1)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  o.items.map((e) => '${e.qty}× ${e.nama}').join(', '),
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Tagih tunai',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    Text(rupiah(o.total),
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Ongkir kamu',
                  style: TextStyle(color: Colors.grey)),
              Text(rupiah(o.ongkir),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          if (!tersedia)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text('Job ini sudah tidak tersedia.',
                  style: TextStyle(color: Colors.red)),
            ),
        ],
      ),
      bottomNavigationBar: tersedia
          ? SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton(
            onPressed: () => _ambil(context, o),
            child: const Text('Ambil job'),
          ),
        ),
      )
          : null,
    );
  }
}