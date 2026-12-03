import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/order_state.dart';
import '../../core/tenant_state.dart';
import '../../core/widgets/header_melengkung.dart';
import '../../core/widgets/tombol_gradien.dart';
import '../../models/order.dart';

class TenantOrdersScreen extends StatefulWidget {
  const TenantOrdersScreen({super.key});

  @override
  State<TenantOrdersScreen> createState() => _TenantOrdersScreenState();
}

class _TenantOrdersScreenState extends State<TenantOrdersScreen> {
  int _tab = 0;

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
      return _tombolPil(
        'Selesai',
            () => context.read<OrderState>().lanjut(o.id),
      );
    }
    return _tombolPil('Lihat', () => context.push('/tenant/pesanan/${o.id}'));
  }

  Widget _tombolPil(String label, VoidCallback onPressed) {
    return SizedBox(
      width: 104,
      child: TombolGradien(label: label, onPressed: onPressed, tinggi: 44),
    );
  }

  Widget _kosong(IconData ikon, String judul, [String? keterangan]) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: const BoxDecoration(
              color: AppColors.placeholder,
              shape: BoxShape.circle,
            ),
            child: Icon(ikon, size: 40, color: AppColors.primary),
          ),
          const SizedBox(height: 14),
          Text(judul, style: const TextStyle(fontWeight: FontWeight.bold)),
          if (keterangan != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(keterangan,
                  style: const TextStyle(color: AppColors.muted)),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tenant = context.watch<TenantState>();
    final bukaSekarang = tenant.bukaSekarang;
    final semua = context
        .watch<OrderState>()
        .orders
        .where((o) => o.idCanteen == TenantState.idCanteen)
        .toList();

    const label = ['Baru', 'Diproses', 'Siap', 'Riwayat'];
    final daftar = _saring(semua, _tab);
    final jumlahBaru = _saring(semua, 0).length;
    final jumlahProses = _saring(semua, 1).length;
    final jumlahSelesai = semua.where((o) => o.status == 'selesai').length;

    Widget isi;
    if (daftar.isEmpty) {
      // T02
      isi = _kosong(
        Icons.inbox_outlined,
        _tab == 0 ? 'Belum ada pesanan baru' : 'Belum ada pesanan',
        _tab == 0 ? 'Pesanan baru muncul di sini dan berbunyi.' : null,
      );
    } else {
      isi = ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        itemCount: daftar.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final o = daftar[i];
          final aksi = _aksi(context, o);
          return Material(
            color: AppColors.surface,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: const BorderSide(color: AppColors.border),
            ),
            child: InkWell(
              onTap: () => context.push('/tenant/pesanan/${o.id}'),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('#${o.id} · Pembeli',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16)),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.placeholder,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(o.statusLabel,
                              style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary)),
                        ),
                      ],
                    ),
                    const Divider(height: 24, color: AppColors.border),
                    for (final e in o.items)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 1),
                        child: Text('• ${e.qty}× ${e.nama}'),
                      ),
                    const SizedBox(height: 6),
                    Text(o.antar ? 'Diantar kurir' : 'Ambil sendiri',
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 12)),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(rupiah(o.total),
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: AppColors.primary)),
                        if (aksi != null) aksi,
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // Header: nama stan + status buka
          HeaderMelengkung(
            tinggi: 140,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: Colors.white,
                    radius: 26,
                    child: Icon(Icons.restaurant, color: AppColors.primary),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(tenant.namaStan,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18)),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.circle,
                                  size: 9,
                                  color: bukaSekarang
                                      ? AppColors.accent
                                      : AppColors.danger),
                              const SizedBox(width: 5),
                              Text(
                                  bukaSekarang
                                      ? 'Buka'
                                      : (tenant.buka
                                      ? 'Di luar jadwal'
                                      : 'Tutup'),
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: bukaSekarang
                                          ? AppColors.accent
                                          : AppColors.danger)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Sakelar cepat buka / tutup stan
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Semantics(
                        label: 'Terima pesanan',
                        toggled: tenant.buka,
                        child: Switch(
                          value: tenant.buka,
                          thumbColor:
                          const WidgetStatePropertyAll(Colors.white),
                          trackColor: WidgetStateProperty.resolveWith((st) =>
                          st.contains(WidgetState.selected)
                              ? AppColors.success
                              : Colors.white38),
                          trackOutlineColor: const WidgetStatePropertyAll(
                              Colors.transparent),
                          onChanged: (v) async {
                            final err = await context
                                .read<TenantState>()
                                .setBuka(v);
                            if (!context.mounted || err == null) return;
                            ScaffoldMessenger.of(context)
                                .showSnackBar(SnackBar(content: Text(err)));
                          },
                        ),
                      ),
                      const Text('Terima pesanan',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Ringkasan dapur
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Row(
              children: [
                _Metrik('$jumlahBaru', 'Pesanan baru', AppColors.primary),
                const SizedBox(width: 12),
                _Metrik('$jumlahProses', 'Diproses', AppColors.plum700),
                const SizedBox(width: 12),
                _Metrik('$jumlahSelesai', 'Selesai', AppColors.accent),
              ],
            ),
          ),

          // Filter (pil)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (var i = 0; i < label.length; i++)
                    _FilterPil(
                      label: label[i],
                      aktif: _tab == i,
                      onTap: () => setState(() => _tab = i),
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

class _Metrik extends StatelessWidget {
  final String nilai;
  final String label;
  final Color warna;
  const _Metrik(this.nilai, this.label, this.warna);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Text(nilai,
                style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.bold, color: warna)),
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(fontSize: 11, color: AppColors.muted)),
          ],
        ),
      ),
    );
  }
}

class _FilterPil extends StatelessWidget {
  final String label;
  final bool aktif;
  final VoidCallback onTap;
  const _FilterPil({
    required this.label,
    required this.aktif,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: aktif ? null : AppColors.surface,
          gradient: aktif ? AppColors.gradient : null,
          borderRadius: BorderRadius.circular(999),
          border: aktif ? null : Border.all(color: AppColors.border),
          boxShadow: aktif ? AppShadows.cta : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: aktif ? Colors.white : AppColors.text,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}