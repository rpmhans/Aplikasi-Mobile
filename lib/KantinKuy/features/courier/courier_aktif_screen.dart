import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/courier_state.dart';
import '../../core/format.dart';
import '../../core/order_state.dart';

class CourierAktifScreen extends StatelessWidget {
  const CourierAktifScreen({super.key});

  Widget _stepper(int langkah) {
    const label = ['Diambil', 'Mengantar', 'Selesai'];
    return Row(
      children: [
        for (var i = 0; i < label.length; i++) ...[
          Icon(
            i < langkah
                ? Icons.circle
                : i == langkah
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked,
            size: 18,
            color: i <= langkah ? Colors.black : Colors.grey,
          ),
          const SizedBox(width: 4),
          Text(label[i],
              style: TextStyle(
                fontSize: 12,
                fontWeight:
                i == langkah ? FontWeight.bold : FontWeight.normal,
                color: i > langkah ? Colors.grey : null,
              )),
          if (i < label.length - 1) const SizedBox(width: 12),
        ],
      ],
    );
  }

  Widget _kotak(Widget child) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFFFB3C1)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<CourierState>();
    final orders = context.watch<OrderState>();

    // K08: pengantaran selesai
    if (c.idSelesai != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Job aktif')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_circle_outline, size: 64),
                const SizedBox(height: 12),
                const Text('Pengantaran selesai',
                    style: TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(
                  'Komisi ${rupiah(c.komisiTerakhir)} masuk ke dompetmu. Pastikan tunai ${rupiah(c.tagihTerakhir)} sudah diterima.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: ElevatedButton(
              onPressed: c.tutupSelesai,
              child: const Text('Kembali ke board'),
            ),
          ),
        ),
      );
    }

    final o = c.idAktif == null ? null : orders.byId(c.idAktif!);

    // K07: tidak ada job aktif
    if (o == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Job aktif')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.directions_run, size: 56),
              const SizedBox(height: 12),
              const Text('Belum ada job aktif',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const Text('Ambil job dari Board untuk mulai mengantar.',
                  style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => c.pilihTab(0),
                child: const Text('Lihat board job'),
              ),
            ],
          ),
        ),
      );
    }

    // K06: job aktif
    final menuju = c.langkah == 0;
    return Scaffold(
      appBar: AppBar(title: Text('Job aktif #${o.id}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _stepper(c.langkah),
          _kotak(Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(menuju ? 'Ambil di ${o.namaKantin}' : 'Antar ke ${o.lokasi}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(
                menuju
                    ? o.items.map((e) => '${e.qty}× ${e.nama}').join(', ')
                    : '${o.catatan.isEmpty ? 'Tanpa catatan' : o.catatan} · Pembeli',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          )),
          _kotak(Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Tagih tunai',
                  style: TextStyle(fontSize: 11, color: Colors.grey)),
              Text(rupiah(o.total),
                  style: const TextStyle(
                      fontSize: 26, fontWeight: FontWeight.bold)),
            ],
          )),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton(
            onPressed: menuju
                ? c.sudahAmbilPesanan
                : () => c.selesaikan(context.read<OrderState>()),
            child: Text(menuju ? 'Sudah ambil pesanan' : 'Tandai sampai'),
          ),
        ),
      ),
    );
  }
}