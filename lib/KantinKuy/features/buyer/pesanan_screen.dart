import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/format.dart';
import '../../core/order_state.dart';

class PesananScreen extends StatelessWidget {
  const PesananScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final daftar = context.watch<OrderState>().aktif;

    return Scaffold(
      appBar: AppBar(title: const Text('Pesanan aktif')),
      body: daftar.isEmpty
      // P18: kosong
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.receipt_long_outlined, size: 56),
              const SizedBox(height: 12),
              const Text('Belum ada pesanan aktif',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text(
                'Pesan makanan dari stan favoritmu, kami antar ke gedungmu.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => context.go('/buyer?tab=0'),
                child: const Text('Mulai pesan'),
              ),
            ],
          ),
        ),
      )
      // P17: daftar pesanan aktif
          : ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: daftar.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final o = daftar[i];
          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFFFB3C1)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('#${o.id} · ${o.namaKantin}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold)),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE9EC),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(o.statusLabel,
                          style: const TextStyle(fontSize: 11)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  o.antar
                      ? 'Diantar ke ${o.lokasi}'
                      : 'Ambil sendiri · kode ${o.kode}',
                  style:
                  const TextStyle(color: Colors.grey, fontSize: 12),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(rupiah(o.total),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold)),
                    SizedBox(
                      width: 90,
                      child: ElevatedButton(
                        onPressed: () => context.push('/pesanan/${o.id}'),
                        child: const Text('Lacak'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}