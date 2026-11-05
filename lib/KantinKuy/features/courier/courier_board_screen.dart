import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/courier_state.dart';
import '../../core/format.dart';
import '../../core/order_state.dart';

class CourierBoardScreen extends StatelessWidget {
  const CourierBoardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<CourierState>();
    final jobs = c.jobTersedia(context.watch<OrderState>());

    Widget isi;
    if (!c.online) {
      // K03
      isi = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 56),
            const SizedBox(height: 12),
            const Text('Kamu sedang offline',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 4),
              child: Text(
                'Aktifkan status online untuk melihat dan mengambil job.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => c.setOnline(true),
              child: const Text('Aktifkan online'),
            ),
          ],
        ),
      );
    } else if (jobs.isEmpty) {
      // K02
      isi = const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inbox_outlined, size: 56),
            SizedBox(height: 12),
            Text('Belum ada job',
                style: TextStyle(fontWeight: FontWeight.bold)),
            Text('Job baru muncul di sini. Tetap online ya.',
                style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    } else {
      // K01
      isi = ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: jobs.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final o = jobs[i];
          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFFFB3C1)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${o.namaKantin} → ${o.lokasi}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Ongkir',
                        style: TextStyle(color: Colors.grey)),
                    Text(rupiah(o.ongkir),
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE9EC),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text('Tunai',
                          style: TextStyle(fontSize: 11)),
                    ),
                    SizedBox(
                      width: 90,
                      height: 40,
                      child: ElevatedButton(
                        onPressed: () => context.push('/courier/job/${o.id}'),
                        child: const Text('Lihat'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Job tersedia'),
        actions: [
          InkWell(
            onTap: () => c.setOnline(!c.online),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Icon(Icons.circle,
                      size: 10, color: c.online ? Colors.green : Colors.grey),
                  const SizedBox(width: 4),
                  Text(c.online ? 'Online' : 'Offline'),
                ],
              ),
            ),
          ),
        ],
      ),
      body: isi,
    );
  }
}