import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/courier_state.dart';
import '../../core/format.dart';
import '../../core/order_state.dart';

class CourierRiwayatScreen extends StatelessWidget {
  const CourierRiwayatScreen({super.key});

  Widget _header(BuildContext context, int jumlah) {
    final bisaKembali = context.canPop();
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
          bisaKembali ? 8 : 20,
          MediaQuery.of(context).padding.top + (bisaKembali ? 8 : 16),
          20,
          24),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Row(
        children: [
          if (bisaKembali)
            IconButton(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back, color: Colors.white),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Riwayat job',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  jumlah == 0
                      ? 'Belum ada job selesai'
                      : '$jumlah job selesai',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kosong() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.history,
                  size: 46, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            const Text(
              'Belum ada job selesai',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Job yang sudah kamu antar akan muncul di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kartuJob(dynamic o) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowSoft,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '#${o.id}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.text,
                  ),
                ),
              ),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Selesai',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.route_outlined,
                  size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${o.namaKantin} → ${o.lokasi}',
                  style:
                  const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: AppColors.background),
          ),
          Row(
            children: [
              const Expanded(
                child: Text('Komisi',
                    style: TextStyle(fontSize: 13, color: AppColors.muted)),
              ),
              Text(
                '+${rupiah(o.ongkir)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ids = context.watch<CourierState>().riwayat;
    final orders = context.watch<OrderState>();
    // Lewati id yang pesanannya tidak ditemukan supaya tidak error
    final List<dynamic> daftar =
    ids.map<dynamic>(orders.byId).where((o) => o != null).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          _header(context, daftar.length),
          Expanded(
            child: daftar.isEmpty
                ? _kosong()
                : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: daftar.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) => _kartuJob(daftar[i]),
            ),
          ),
        ],
      ),
    );
  }
}