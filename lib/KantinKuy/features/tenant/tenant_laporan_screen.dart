import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/order_state.dart';
import '../../core/tenant_state.dart';


class TenantLaporanScreen extends StatefulWidget {
  const TenantLaporanScreen({super.key});

  @override
  State<TenantLaporanScreen> createState() => _TenantLaporanScreenState();
}

class _TenantLaporanScreenState extends State<TenantLaporanScreen> {
  bool _hariIni = true;

  // ---------- Komponen kecil ----------

  Widget _pilFilter(String teks, bool aktif, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          color: aktif ? Colors.white : Colors.white24,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          teks,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: aktif ? AppColors.primary : Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
          20, MediaQuery.of(context).padding.top + 16, 20, 22),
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
                child: const Icon(Icons.bar_chart, color: Colors.white),
              ),
              const SizedBox(width: 12),
              const Text(
                'Laporan',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _pilFilter('Hari ini', _hariIni,
                      () => setState(() => _hariIni = true)),
              const SizedBox(width: 8),
              _pilFilter('Minggu ini', !_hariIni,
                      () => setState(() => _hariIni = false)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _kartuBox({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowSoft,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _kartuAngka(IconData ikon, String judul, String nilai,
      {double ukuran = 22}) {
    return _kartuBox(
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: AppColors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(ikon, size: 20, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(judul,
                    style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                Text(
                  nilai,
                  style: TextStyle(
                    fontSize: ukuran,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Grafik batang sederhana: [label, nilai]
  Widget _grafik(List<List<Object>> data) {
    final maks = data.fold<int>(0, (a, e) => math.max(a, e[1] as int));
    return SizedBox(
      height: 140,
      child: maks == 0
          ? const Center(
        child: Text('Belum ada pendapatan',
            style: TextStyle(color: AppColors.muted)),
      )
          : Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final e in data)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      height: math.max(
                          4.0, 100.0 * (e[1] as int) / maks),
                      decoration: BoxDecoration(
                        color: (e[1] as int) == 0
                            ? AppColors.primarySoft
                            : AppColors.primary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      e[0] as String,
                      maxLines: 1,
                      style: const TextStyle(
                          fontSize: 10, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ---------- Layar ----------

  @override
  Widget build(BuildContext context) {
    context.watch<TenantState>(); // rebuild saat id stan selesai dimuat
    final semua = context
        .watch<OrderState>()
        .orders
        .where((o) => o.idCanteen == TenantState.idCanteen);

    final now = DateTime.now();
    final hariIniMulai = DateTime(now.year, now.month, now.day);
    final mulai = _hariIni
        ? hariIniMulai
        : now.subtract(const Duration(days: 7));
    final dalam = semua.where((o) => o.dibuat.isAfter(mulai)).toList();

    final selesai = dalam.where((o) => o.status == 'selesai').toList();
    final pendapatan = selesai.fold<int>(0, (a, o) => a + o.subtotal);
    final ditolak = dalam.where((o) => o.status == 'ditolak').length;

    // Data grafik
    final List<List<Object>> data = [];
    if (_hariIni) {
      // per jam, 06.00 sampai 20.00
      for (var j = 6; j <= 20; j++) {
        final total = selesai
            .where((o) => o.dibuat.hour == j)
            .fold<int>(0, (a, o) => a + o.subtotal);
        data.add([j % 2 == 0 ? '$j' : '', total]);
      }
    } else {
      // per hari, 7 hari terakhir
      const hari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
      for (var i = 6; i >= 0; i--) {
        final d = hariIniMulai.subtract(Duration(days: i));
        final total = selesai
            .where((o) =>
        o.dibuat.year == d.year &&
            o.dibuat.month == d.month &&
            o.dibuat.day == d.day)
            .fold<int>(0, (a, o) => a + o.subtotal);
        data.add([hari[d.weekday - 1], total]);
      }
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          _header(context),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _kartuAngka(
                    Icons.payments_outlined, 'Pendapatan', rupiah(pendapatan),
                    ukuran: 28),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _kartuAngka(Icons.check_circle_outline,
                          'Pesanan selesai', '${selesai.length}'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _kartuAngka(
                          Icons.cancel_outlined, 'Ditolak', '$ditolak'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _kartuBox(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _hariIni
                            ? 'Pendapatan per jam'
                            : 'Pendapatan 7 hari terakhir',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(height: 16),
                      _grafik(data),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    'Pendapatan dihitung dari harga menu (tanpa ongkir kurir).',
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}