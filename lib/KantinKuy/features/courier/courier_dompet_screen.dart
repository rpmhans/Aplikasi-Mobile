import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/courier_state.dart';
import '../../core/format.dart';

class CourierDompetScreen extends StatelessWidget {
  const CourierDompetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<CourierState>();
    final tx = c.tx;

    return Scaffold(
      appBar: AppBar(title: const Text('Dompet')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFFFB3C1)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Saldo',
                    style: TextStyle(fontSize: 11, color: Colors.grey)),
                Text(rupiah(c.saldo),
                    style: const TextStyle(
                        fontSize: 28, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              onPressed: () => context.push('/courier/cairkan'),
              child: const Text('Cairkan'),
            ),
          ),
          const SizedBox(height: 16),
          if (tx.isEmpty)
          // K10
            const Padding(
              padding: EdgeInsets.only(top: 48),
              child: Column(
                children: [
                  Icon(Icons.savings_outlined, size: 56),
                  SizedBox(height: 12),
                  Text('Belum ada komisi',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  Text('Selesaikan pengantaran untuk mendapat komisi.',
                      style: TextStyle(color: Colors.grey)),
                ],
              ),
            )
          else ...[
            const Text('Riwayat komisi',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            for (final t in tx)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFFFB3C1)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(t.label),
                    Text(
                      t.jumlah >= 0
                          ? '+${rupiah(t.jumlah)}'
                          : '−${rupiah(-t.jumlah)}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}