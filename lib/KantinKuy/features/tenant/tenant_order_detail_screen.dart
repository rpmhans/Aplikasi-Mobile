import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/format.dart';
import '../../core/order_state.dart';

class TenantOrderDetailScreen extends StatelessWidget {
  final String idOrder;
  const TenantOrderDetailScreen({super.key, required this.idOrder});

  Future<void> _tolak(BuildContext context) async {
    final orders = context.read<OrderState>();
    final alasan = await showDialog<String>(
      context: context,
      builder: (_) => const _TolakDialog(),
    );
    if (alasan != null) {
      orders.tolak(idOrder, alasan);
      if (context.mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrderState>();
    final o = orders.byId(idOrder);

    if (o == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Pesanan')),
        body: const Center(child: Text('Pesanan tidak ditemukan')),
      );
    }

    final List<Widget> bawah = [];
    if (o.status == 'menunggu_konfirmasi') {
      bawah.addAll([
        ElevatedButton(
          onPressed: () => orders.lanjut(o.id),
          child: const Text('Terima'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          style:
          OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () => _tolak(context),
          child: const Text('Tolak'),
        ),
      ]);
    } else if (o.status == 'diproses') {
      bawah.addAll([
        const Text(
          'Setelah siap: kurir mengambil (antar) atau pembeli mengambil (ambil sendiri).',
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: () => orders.lanjut(o.id),
          child: const Text('Tandai siap'),
        ),
      ]);
    } else if (!o.antar && o.status == 'siap_diambil') {
      bawah.add(ElevatedButton(
        onPressed: () => orders.lanjut(o.id),
        child: const Text('Selesai'),
      ));
    }

    return Scaffold(
      appBar: AppBar(title: Text('Pesanan #${o.id}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFFFE9EC),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text('Status: ${o.statusLabel}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 12),
          const Text('Pembeli',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(
            o.antar ? 'Antar ke ${o.lokasi}' : 'Ambil sendiri di stan',
            style: const TextStyle(color: Colors.grey),
          ),
          if (o.antar && o.catatan.isNotEmpty)
            Text('"${o.catatan}"',
                style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFFFB3C1)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                for (final it in o.items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${it.qty}× ${it.nama}'),
                        Text(rupiah(it.harga * it.qty)),
                      ],
                    ),
                  ),
                if (o.antar) ...[
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Ongkir (untuk kurir)'),
                      Text(rupiah(o.ongkir)),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Bayar', style: TextStyle(color: Colors.grey)),
              Text('Tunai · ${rupiah(o.total)}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          if (o.status == 'ditolak') ...[
            const SizedBox(height: 12),
            Text('Alasan penolakan: ${o.alasan}',
                style: const TextStyle(color: Colors.red)),
          ],
        ],
      ),
      bottomNavigationBar: bawah.isEmpty
          ? null
          : SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, children: bawah),
        ),
      ),
    );
  }
}

// T05: dialog tolak pesanan, alasan wajib diisi
class _TolakDialog extends StatefulWidget {
  const _TolakDialog();

  @override
  State<_TolakDialog> createState() => _TolakDialogState();
}

class _TolakDialogState extends State<_TolakDialog> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tolak pesanan?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            children: ['Stok habis', 'Tutup', 'Lainnya']
                .map((a) => ActionChip(
              label: Text(a),
              onPressed: () => setState(
                      () => _c.text = a == 'Lainnya' ? '' : a),
            ))
                .toList(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _c,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(hintText: 'Alasan'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: _c.text.trim().isEmpty
              ? null
              : () => Navigator.pop(context, _c.text.trim()),
          child: const Text('Tolak'),
        ),
      ],
    );
  }
}