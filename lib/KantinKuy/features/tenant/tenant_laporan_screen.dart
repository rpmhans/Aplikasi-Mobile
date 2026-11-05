import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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

  Widget _kartu(String judul, String nilai, {double ukuran = 22}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFFFB3C1)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(judul,
              style: const TextStyle(fontSize: 11, color: Colors.grey)),
          Text(nilai,
              style: TextStyle(
                  fontSize: ukuran, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final semua = context
        .watch<OrderState>()
        .orders
        .where((o) => o.idCanteen == TenantState.idCanteen);

    final now = DateTime.now();
    final mulai = _hariIni
        ? DateTime(now.year, now.month, now.day)
        : now.subtract(const Duration(days: 7));
    final dalam = semua.where((o) => o.dibuat.isAfter(mulai)).toList();

    final selesai = dalam.where((o) => o.status == 'selesai').toList();
    final pendapatan = selesai.fold<int>(0, (a, o) => a + o.subtotal);
    final ditolak = dalam.where((o) => o.status == 'ditolak').length;

    return Scaffold(
      appBar: AppBar(title: const Text('Laporan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Hari ini'),
                selected: _hariIni,
                onSelected: (_) => setState(() => _hariIni = true),
              ),
              ChoiceChip(
                label: const Text('Minggu ini'),
                selected: !_hariIni,
                onSelected: (_) => setState(() => _hariIni = false),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: _kartu('Pendapatan', rupiah(pendapatan), ukuran: 28),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _kartu('Pesanan selesai', '${selesai.length}')),
              const SizedBox(width: 12),
              Expanded(child: _kartu('Ditolak', '$ditolak')),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 160,
            decoration: BoxDecoration(
              color: const Color(0xFFFFE9EC),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: const Text('grafik'),
          ),
          const SizedBox(height: 8),
          const Text(
            'Pendapatan dihitung dari harga menu (tanpa ongkir kurir).',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}