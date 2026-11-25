import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/courier_state.dart';
import '../../core/format.dart';
import '../../core/order_state.dart';
import '../../core/widgets/header_melengkung.dart';

class CourierBoardScreen extends StatelessWidget {
  const CourierBoardScreen({super.key});

  Widget _lingkaranIkon(IconData ikon) {
    return Container(
      width: 96,
      height: 96,
      decoration: const BoxDecoration(
        color: AppColors.placeholder,
        shape: BoxShape.circle,
      ),
      child: Icon(ikon, size: 44, color: AppColors.primary),
    );
  }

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
            _lingkaranIkon(Icons.cloud_off),
            const SizedBox(height: 16),
            const Text('Kamu sedang offline',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 32, vertical: 4),
              child: Text(
                'Aktifkan status online untuk melihat dan mengambil job.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  shape: const StadiumBorder(),
                ),
                onPressed: () => c.setOnline(true),
                child: const Text('Aktifkan online',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      );
    } else if (jobs.isEmpty) {
      // K02
      isi = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _lingkaranIkon(Icons.inbox_outlined),
            const SizedBox(height: 16),
            const Text('Belum ada job',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 2),
            const Text('Job baru muncul di sini. Tetap online ya.',
                style: TextStyle(color: AppColors.muted)),
          ],
        ),
      );
    } else {
      // K01
      isi = ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: jobs.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final o = jobs[i];
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.placeholder,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.payments_outlined,
                              size: 14, color: AppColors.primary),
                          SizedBox(width: 4),
                          Text('Tunai',
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary)),
                        ],
                      ),
                    ),
                    Text(rupiah(o.ongkir),
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary)),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.storefront,
                        size: 18, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('Ambil: ${o.namaKantin}',
                          style:
                          const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.location_on,
                        size: 18, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('Antar: ${o.lokasi}',
                          style: const TextStyle(color: AppColors.muted)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () => context.push('/courier/job/${o.id}'),
                    child: Text('Lihat job · ${rupiah(o.ongkir)}',
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          );
        },
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // Header: judul + saklar online
          HeaderMelengkung(
            tinggi: 140,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: Color(0x40FFFFFF),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.two_wheeler, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('Job tersedia',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18)),
                        const SizedBox(height: 2),
                        Text(
                          c.online
                              ? 'Kamu online, job baru muncul di sini'
                              : 'Kamu sedang offline',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Switch(
                        value: c.online,
                        activeColor: Colors.white,
                        activeTrackColor: AppColors.accent,
                        inactiveThumbColor: Colors.white,
                        inactiveTrackColor: const Color(0x40FFFFFF),
                        onChanged: (v) => c.setOnline(v),
                      ),
                      Text(c.online ? 'Online' : 'Offline',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Expanded(child: isi),
        ],
      ),
    );
  }
}