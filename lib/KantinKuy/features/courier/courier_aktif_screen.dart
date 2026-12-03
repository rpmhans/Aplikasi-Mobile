import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/courier_state.dart';
import '../../core/format.dart';
import '../../core/order_state.dart';

class CourierAktifScreen extends StatelessWidget {
  const CourierAktifScreen({super.key});

  // ---------- Komponen kecil ----------

  Widget _stepper(int langkah) {
    const label = ['Diambil', 'Mengantar', 'Selesai'];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < label.length; i++) ...[
          Column(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i <= langkah ? AppColors.primary : Colors.white,
                  border: Border.all(
                    color: i <= langkah ? AppColors.primary : AppColors.border,
                    width: 2,
                  ),
                ),
                alignment: Alignment.center,
                child: i < langkah
                    ? const Icon(Icons.check, size: 16, color: Colors.white)
                    : Text(
                  '${i + 1}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: i == langkah ? Colors.white : AppColors.muted,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                label[i],
                style: TextStyle(
                  fontSize: 12,
                  fontWeight:
                  i == langkah ? FontWeight.bold : FontWeight.normal,
                  color: i > langkah ? AppColors.muted : AppColors.text,
                ),
              ),
            ],
          ),
          if (i < label.length - 1)
            Expanded(
              child: Container(
                margin: const EdgeInsets.only(top: 14, left: 6, right: 6),
                height: 2,
                color: i < langkah ? AppColors.primary : AppColors.border,
              ),
            ),
        ],
      ],
    );
  }

  Widget _kartu({required Widget child, EdgeInsets? padding}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: padding ?? const EdgeInsets.all(16),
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

  Widget _titik({
    required IconData ikon,
    required String judul,
    required String isi,
    required bool aktif,
    required bool adaGaris,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: aktif ? AppColors.primary : AppColors.primarySoft,
                ),
                child: Icon(
                  ikon,
                  size: 20,
                  color: aktif ? Colors.white : AppColors.primary,
                ),
              ),
              if (adaGaris)
                Expanded(
                  child: Container(width: 2, color: AppColors.border),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: adaGaris ? 18 : 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    judul,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: aktif ? AppColors.text : AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isi,
                    style: const TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _panelBawah(Widget tombol) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadowSoft2,
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(top: false, child: tombol),
    );
  }

  Widget _tombolPil(String teks, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: const StadiumBorder(),
        ),
        child: Text(
          teks,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, String judul, String? ket) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
          20, MediaQuery.of(context).padding.top + 16, 20, 26),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: Colors.white24,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.directions_run, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  judul,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (ket != null)
                  Text(
                    ket,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _lingkaranIkon(IconData ikon) {
    return Container(
      width: 96,
      height: 96,
      decoration: const BoxDecoration(
        color: AppColors.primarySoft,
        shape: BoxShape.circle,
      ),
      child: Icon(ikon, size: 46, color: AppColors.primary),
    );
  }

  Widget _tombolChat(BuildContext context, IconData ikon, String label,
      String idOrder, String room, String nama) {
    return OutlinedButton.icon(
      onPressed: () => context.push(Uri(
        path: '/chat/$idOrder/$room',
        queryParameters: {'nama': nama},
      ).toString()),
      icon: Icon(ikon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.primary),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(vertical: 12),
        textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
      ),
    );
  }

  // ---------- Layar ----------

  @override
  Widget build(BuildContext context) {
    final c = context.watch<CourierState>();
    final orders = context.watch<OrderState>();

    // K08: pengantaran selesai
    if (c.idSelesai != null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            _header(context, 'Job aktif', 'Pengantaran selesai'),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: _kartu(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _lingkaranIkon(Icons.check_circle_outline),
                        const SizedBox(height: 16),
                        const Text(
                          'Pengantaran selesai',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Komisi ${rupiah(c.komisiTerakhir)} masuk ke dompetmu. Pastikan tunai ${rupiah(c.tagihTerakhir)} sudah diterima.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar:
        _panelBawah(_tombolPil('Kembali ke board', c.tutupSelesai)),
      );
    }

    final o = c.idAktif == null ? null : orders.byId(c.idAktif!);

    // K07: tidak ada job aktif
    if (o == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            _header(context, 'Job aktif', 'Belum ada yang diantar'),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _lingkaranIkon(Icons.directions_run),
                      const SizedBox(height: 16),
                      const Text(
                        'Belum ada job aktif',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Ambil job dari Board untuk mulai mengantar.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.muted),
                      ),
                      const SizedBox(height: 18),
                      OutlinedButton(
                        onPressed: () => c.pilihTab(0),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 28, vertical: 14),
                        ),
                        child: const Text('Lihat board job'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // K06: job aktif
    final menuju = c.langkah == 0;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          _header(context, 'Job aktif #${o.id}',
              menuju ? 'Menuju kantin' : 'Menuju pembeli'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _kartu(child: _stepper(c.langkah)),
                _kartu(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Rute perjalanan',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(height: 14),
                      _titik(
                        ikon: Icons.storefront,
                        judul: 'Ambil di ${o.namaKantin}',
                        isi: o.items
                            .map((e) => '${e.qty}× ${e.nama}')
                            .join(', '),
                        aktif: menuju,
                        adaGaris: true,
                      ),
                      _titik(
                        ikon: Icons.location_on,
                        judul: 'Antar ke ${o.lokasi}',
                        isi:
                        '${o.catatan.isEmpty ? 'Tanpa catatan' : o.catatan} · Pembeli',
                        aktif: !menuju,
                        adaGaris: false,
                      ),
                    ],
                  ),
                ),
                _kartu(
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          color: AppColors.primarySoft,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.payments_outlined,
                            color: AppColors.primary),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Tagih tunai',
                            style: TextStyle(fontSize: 12, color: AppColors.muted),
                          ),
                          Text(
                            rupiah(o.total),
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: _tombolChat(context, Icons.person_outline,
                          'Chat pembeli', o.id, 'pembeli_kurir', 'Pembeli'),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _tombolChat(
                          context,
                          Icons.storefront_outlined,
                          'Chat stan',
                          o.id,
                          'tenant_kurir',
                          o.namaKantin),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _panelBawah(
        _tombolPil(
          menuju ? 'Sudah ambil pesanan' : 'Tandai sampai',
              () async {
            final ord = context.read<OrderState>();
            final err = menuju
                ? await c.sudahAmbilPesanan(ord)
                : await c.selesaikan(ord);
            if (err != null && context.mounted) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(err)));
            }
          },
        ),
      ),
    );
  }
}