import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/courier_state.dart';
import '../../core/format.dart';


class CourierDompetScreen extends StatelessWidget {
  const CourierDompetScreen({super.key});

  Widget _header(BuildContext context, CourierState c) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
          20, MediaQuery.of(context).padding.top + 16, 20, 26),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: Colors.white24,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.account_balance_wallet_outlined,
                    color: Colors.white),
              ),
              const SizedBox(width: 12),
              const Text(
                'Dompet',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'Saldo',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 2),
          Text(
            rupiah(c.saldo),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => context.push('/courier/cairkan'),
            icon: const Icon(Icons.south_west, size: 18),
            label: const Text('Cairkan'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primary,
              elevation: 0,
              shape: const StadiumBorder(),
              padding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              textStyle: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _barisTransaksi(String label, int jumlah) {
    final masuk = jumlah >= 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowSoft,
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: masuk ? AppColors.primarySoft : AppColors.background,
            ),
            child: Icon(
              masuk ? Icons.south_west : Icons.north_east,
              size: 18,
              color: masuk ? AppColors.primary : AppColors.muted,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 14),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            masuk ? '+${rupiah(jumlah)}' : '−${rupiah(-jumlah)}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: masuk ? AppColors.primary : AppColors.text,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<CourierState>();
    final tx = c.tx;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          _header(context, c),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (tx.isEmpty)
                // K10
                  Padding(
                    padding: const EdgeInsets.only(top: 40),
                    child: Column(
                      children: [
                        Container(
                          width: 96,
                          height: 96,
                          decoration: const BoxDecoration(
                            color: AppColors.primarySoft,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.savings_outlined,
                              size: 46, color: AppColors.primary),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Belum ada komisi',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Selesaikan pengantaran untuk mendapat komisi.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.muted),
                        ),
                      ],
                    ),
                  )
                else ...[
                  const Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 10),
                    child: Text(
                      'Riwayat komisi',
                      style:
                      TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ),
                  for (final t in tx) _barisTransaksi(t.label, t.jumlah),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}