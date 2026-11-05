import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/courier_state.dart';
import '../../core/format.dart';
import '../../core/order_state.dart';

class CourierRiwayatScreen extends StatelessWidget {
  const CourierRiwayatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ids = context.watch<CourierState>().riwayat;
    final orders = context.watch<OrderState>();
    final daftar = ids.map(orders.byId).whereType<dynamic>().toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat job')),
      body: daftar.isEmpty
          ? const Center(child: Text('Belum ada job selesai'))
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
                    Text('#${o.id}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold)),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE9EC),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text('Selesai',
                          style: TextStyle(fontSize: 11)),
                    ),
                  ],
                ),
                Text('${o.namaKantin} → ${o.lokasi}',
                    style: const TextStyle(
                        fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Komisi'),
                    Text('+${rupiah(o.ongkir)}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold)),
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