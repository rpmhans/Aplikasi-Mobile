import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/format.dart';
import '../../core/order_state.dart';

class OrderSentScreen extends StatelessWidget {
  final String idOrder;
  const OrderSentScreen({super.key, required this.idOrder});

  @override
  Widget build(BuildContext context) {
    final order = context.watch<OrderState>().byId(idOrder);

    if (order == null) {
      return Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => context.go('/buyer'),
            child: const Text('Kembali ke beranda'),
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_circle_outline, size: 72),
              const SizedBox(height: 16),
              const Text('Pesanan terkirim',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('Pesanan #${order.id} · ${order.namaKantin}'),
              const SizedBox(height: 8),
              Text(
                'Menunggu konfirmasi ${order.namaKantin}. Kamu bisa melacaknya kapan saja.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 16),
              Text(
                order.antar ? 'Diantar ke ${order.lokasi}' : order.lokasi,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text('Total ${rupiah(order.total)} · bayar tunai',
                  style: const TextStyle(color: Colors.grey)),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () => context.go('/pesanan/${order.id}'),
                child: const Text('Lacak pesanan'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48)),
                onPressed: () => context.go('/buyer'),
                child: const Text('Kembali ke beranda'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}