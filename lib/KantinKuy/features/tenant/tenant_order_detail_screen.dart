import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/order_state.dart';
import '../../models/order.dart';

BoxDecoration _kartu([double radius = 20]) => BoxDecoration(
  color: AppColors.surface,
  borderRadius: BorderRadius.circular(radius),
  border: Border.all(color: AppColors.border),
);

PreferredSizeWidget _barAtas(String judul) => AppBar(
  title: Text(judul,
      style: const TextStyle(
          color: Colors.white, fontWeight: FontWeight.bold)),
  backgroundColor: AppColors.primary,
  foregroundColor: Colors.white,
  elevation: 0,
);

Widget _tombolUtama(String label, VoidCallback? onPressed) {
  return SizedBox(
    width: double.infinity,
    height: 52,
    child: ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppColors.border,
        elevation: 0,
        shape: const StadiumBorder(),
      ),
      onPressed: onPressed,
      child: Text(label,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
    ),
  );
}

Widget _tombolTepi(String label, VoidCallback? onPressed) {
  return SizedBox(
    width: double.infinity,
    height: 52,
    child: OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.primary),
        shape: const StadiumBorder(),
      ),
      onPressed: onPressed,
      child: Text(label,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
    ),
  );
}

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
        backgroundColor: AppColors.background,
        appBar: _barAtas('Pesanan'),
        body: const Center(child: Text('Pesanan tidak ditemukan')),
      );
    }

    final List<Widget> bawah = [];
    if (o.status == 'menunggu_konfirmasi') {
      bawah.addAll([
        _tombolUtama('Terima', () => orders.lanjut(o.id)),
        const SizedBox(height: 8),
        _tombolTepi('Tolak', () => _tolak(context)),
      ]);
    } else if (o.status == 'diproses') {
      bawah.addAll([
        const Text(
          'Setelah siap: kurir mengambil (antar) atau pembeli mengambil (ambil sendiri).',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: AppColors.muted),
        ),
        const SizedBox(height: 8),
        _tombolUtama('Tandai siap', () => orders.lanjut(o.id)),
      ]);
    } else if (!o.antar && o.status == 'siap_diambil') {
      bawah.add(_tombolUtama('Selesai', () => orders.lanjut(o.id)));
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _barAtas('Pesanan #${o.id}'),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Status
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.placeholder,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.primary),
            ),
            child: Row(
              children: [
                const Icon(Icons.receipt_long, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('Status: ${o.statusLabel}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Pembeli dan tujuan
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _kartu(),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: AppColors.placeholder,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    o.antar ? Icons.location_on : Icons.shopping_bag_outlined,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Pembeli',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Text(
                        o.antar
                            ? 'Antar ke ${o.lokasi}'
                            : 'Ambil sendiri di stan',
                        style: const TextStyle(color: AppColors.muted),
                      ),
                      if (o.antar && o.catatan.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text('"${o.catatan}"',
                              style: const TextStyle(
                                  color: AppColors.muted, fontSize: 12)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Chat dengan kurir (muncul setelah ada kurir yang mengambil job)
          if (o.antar && o.idCourier != null && o.aktif) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => context.push(Uri(
                path: '/chat/${o.id}/tenant_kurir',
                queryParameters: {'nama': 'Kurir'},
              ).toString()),
              icon: const Icon(Icons.chat_bubble_outline, size: 18),
              label: const Text('Chat kurir'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(vertical: 12),
                textStyle:
                const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ),
          ],
          const SizedBox(height: 20),

          // Rincian (jadi checklist saat sedang diproses)
          Text(
            o.status == 'diproses' ? 'Checklist masakan' : 'Rincian pesanan',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _DaftarItem(items: o.items, bisaCentang: o.status == 'diproses'),
          const SizedBox(height: 8),

          // Ringkasan bayar
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _kartu(),
            child: Column(
              children: [
                if (o.antar) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Ongkir (untuk kurir)'),
                      Text(rupiah(o.ongkir)),
                    ],
                  ),
                  const Divider(color: AppColors.border),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Bayar',
                        style: TextStyle(color: AppColors.muted)),
                    Text('Tunai · ${rupiah(o.total)}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: AppColors.primary)),
                  ],
                ),
              ],
            ),
          ),
          if (o.status == 'ditolak') ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0x1FC62828),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text('Alasan penolakan: ${o.alasan}',
                  style: const TextStyle(color: AppColors.danger)),
            ),
          ],
        ],
      ),
      bottomNavigationBar: bawah.isEmpty
          ? null
          : Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child:
            Column(mainAxisSize: MainAxisSize.min, children: bawah),
          ),
        ),
      ),
    );
  }
}

/// Daftar item pesanan. Saat [bisaCentang] aktif, tiap item bisa dicentang
/// sebagai pengingat dapur (hanya di layar, tidak disimpan ke database).
class _DaftarItem extends StatefulWidget {
  final List<OrderItem> items;
  final bool bisaCentang;
  const _DaftarItem({required this.items, required this.bisaCentang});

  @override
  State<_DaftarItem> createState() => _DaftarItemState();
}

class _DaftarItemState extends State<_DaftarItem> {
  final Set<int> _centang = {};

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < widget.items.length; i++)
          Builder(builder: (context) {
            final it = widget.items[i];
            final sudah = _centang.contains(i);
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: _kartu(16),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: widget.bisaCentang
                      ? () => setState(() {
                    sudah ? _centang.remove(i) : _centang.add(i);
                  })
                      : null,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        if (widget.bisaCentang) ...[
                          Icon(
                            sudah
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            color: sudah ? AppColors.primary : AppColors.muted,
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Text(
                            '${it.qty}× ${it.nama}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              decoration:
                              sudah ? TextDecoration.lineThrough : null,
                            ),
                          ),
                        ),
                        Text(rupiah(it.harga * it.qty)),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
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
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text('Tolak pesanan?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            children: ['Stok habis', 'Tutup', 'Lainnya']
                .map((a) => ActionChip(
              backgroundColor: AppColors.placeholder,
              side: const BorderSide(color: AppColors.border),
              label: Text(a,
                  style: const TextStyle(color: AppColors.primary)),
              onPressed: () =>
                  setState(() => _c.text = a == 'Lainnya' ? '' : a),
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
          child: const Text('Tolak',
              style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}