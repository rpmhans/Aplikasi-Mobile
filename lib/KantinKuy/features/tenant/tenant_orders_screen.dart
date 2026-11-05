import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/format.dart';
import '../../core/order_state.dart';
import '../../core/tenant_state.dart';
import '../../models/order.dart';

class TenantOrdersScreen extends StatefulWidget {
  const TenantOrdersScreen({super.key});

  @override
  State<TenantOrdersScreen> createState() => _TenantOrdersScreenState();
}

class _TenantOrdersScreenState extends State<TenantOrdersScreen> {
  int _tab = 0;
  bool _gagal = false; // simulasi T03

  static const _siap = ['menunggu_kurir', 'siap_diambil', 'diantar'];
  static const _riwayat = [
    'selesai',
    'ditolak',
    'dibatalkan',
    'dibatalkan_otomatis',
  ];

  List<Order> _saring(List<Order> semua, int tab) {
    switch (tab) {
      case 0:
        return semua.where((o) => o.status == 'menunggu_konfirmasi').toList();
      case 1:
        return semua.where((o) => o.status == 'diproses').toList();
      case 2:
        return semua.where((o) => _siap.contains(o.status)).toList();
      default:
        return semua.where((o) => _riwayat.contains(o.status)).toList();
    }
  }

  Widget? _aksi(BuildContext context, Order o) {
    if (_riwayat.contains(o.status)) return null;
    // Ambil sendiri yang sudah siap: tandai selesai (T08)
    if (!o.antar && o.status == 'siap_diambil') {
      return ElevatedButton(
        onPressed: () => context.read<OrderState>().lanjut(o.id),
        child: const Text('Selesai'),
      );
    }
    return ElevatedButton(
      onPressed: () => context.push('/tenant/pesanan/${o.id}'),
      child: const Text('Lihat'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tenant = context.watch<TenantState>();
    final semua = context
        .watch<OrderState>()
        .orders
        .where((o) => o.idCanteen == TenantState.idCanteen)
        .toList();

    final label = [
      'Baru ${_saring(semua, 0).length}',
      'Diproses ${_saring(semua, 1).length}',
      'Siap ${_saring(semua, 2).length}',
      'Riwayat',
    ];
    final daftar = _saring(semua, _tab);

    Widget isi;
    if (_gagal) {
      // T03
      isi = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off, size: 56),
            const SizedBox(height: 12),
            const Text('Gagal memuat pesanan',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const Text('Cek koneksi. Pesanan masuk bisa terlewat.',
                style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => setState(() => _gagal = false),
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    } else if (daftar.isEmpty) {
      // T02
      isi = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.inbox_outlined, size: 56),
            const SizedBox(height: 12),
            Text(
              _tab == 0 ? 'Belum ada pesanan baru' : 'Belum ada pesanan',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            if (_tab == 0)
              const Text('Pesanan baru muncul di sini dan berbunyi.',
                  style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    } else {
      isi = ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: daftar.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final o = daftar[i];
          final aksi = _aksi(context, o);
          final ringkas = o.items.map((e) => '${e.qty}× ${e.nama}').join(', ');
          return InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => context.push('/tenant/pesanan/${o.id}'),
            child: Container(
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
                      Text('#${o.id} · Pembeli',
                          style:
                          const TextStyle(fontWeight: FontWeight.bold)),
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
                  Text('$ringkas · ${o.antar ? 'Antar' : 'Ambil sendiri'}',
                      style: const TextStyle(
                          color: Colors.grey, fontSize: 12)),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(rupiah(o.total),
                          style:
                          const TextStyle(fontWeight: FontWeight.bold)),
                      if (aksi != null)
                        SizedBox(width: 90, height: 40, child: aksi),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(tenant.namaStan),
        actions: [
          Icon(Icons.circle,
              size: 10, color: tenant.buka ? Colors.green : Colors.red),
          const SizedBox(width: 4),
          Text(tenant.buka ? 'Buka' : 'Tutup'),
          PopupMenuButton<String>(
            tooltip: 'Simulasi (sementara)',
            icon: const Icon(Icons.bug_report_outlined),
            onSelected: (_) => setState(() => _gagal = true),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'gagal', child: Text('Gagal memuat (T03)')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                children: [
                  for (var i = 0; i < label.length; i++)
                    ChoiceChip(
                      label: Text(label[i]),
                      selected: _tab == i,
                      onSelected: (_) => setState(() => _tab = i),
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