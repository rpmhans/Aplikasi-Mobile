import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/jam_buka.dart';
import '../../core/tenant_state.dart';
import '../../core/widgets/header_melengkung.dart';
import '../../core/widgets/tombol_gradien.dart';

class TenantJamScreen extends StatefulWidget {
  const TenantJamScreen({super.key});

  @override
  State<TenantJamScreen> createState() => _TenantJamScreenState();
}

class _TenantJamScreenState extends State<TenantJamScreen> {
  late bool _buka;
  late List<JadwalHari> _jadwal;
  bool _menyimpan = false;

  // Pilihan cepat: diterapkan ke semua hari (status libur tidak berubah)
  static const _preset = [
    ('Pagi', '06.00', '11.00'),
    ('Siang', '10.00', '15.00'),
    ('Seharian', '07.00', '17.00'),
    ('Malam', '17.00', '22.00'),
    ('24 jam', '00.00', '00.00'),
  ];

  @override
  void initState() {
    super.initState();
    final t = context.read<TenantState>();
    _buka = t.buka;
    _jadwal = List.of(t.jadwal);
  }

  TimeOfDay _parse(String s) {
    final m = menitDariJam(s) ?? 0;
    return TimeOfDay(hour: m ~/ 60, minute: m % 60);
  }

  String _fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}.${t.minute.toString().padLeft(2, '0')}';

  Future<void> _pilihJam(int i, bool jamBuka) async {
    final h = _jadwal[i];
    final hasil = await showTimePicker(
      context: context,
      initialTime: _parse(jamBuka ? h.jamBuka : h.jamTutup),
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (hasil == null) return;
    setState(() {
      _jadwal[i] = jamBuka
          ? h.salin(jamBuka: _fmt(hasil))
          : h.salin(jamTutup: _fmt(hasil));
    });
  }

  void _samakanSemua(String jamBuka, String jamTutup) {
    setState(() {
      _jadwal = [
        for (final h in _jadwal) h.salin(jamBuka: jamBuka, jamTutup: jamTutup),
      ];
    });
  }

  Future<void> _simpan() async {
    setState(() => _menyimpan = true);
    final err = await context
        .read<TenantState>()
        .simpanJam(buka: _buka, jadwal: _jadwal);
    if (!mounted) return;
    setState(() => _menyimpan = false);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    context.pop();
  }

  // ---------- Komponen kecil ----------

  Widget _kartu({required Widget child, EdgeInsets? padding}) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }

  Widget _ikonBulat(IconData ikon) {
    return Container(
      width: 40,
      height: 40,
      decoration: const BoxDecoration(
        color: AppColors.tint,
        shape: BoxShape.circle,
      ),
      child: Icon(ikon, size: 20, color: AppColors.rose500),
    );
  }

  Widget _pilJam(String jam, VoidCallback onTap, String label) {
    return Semantics(
      button: true,
      label: '$label $jam',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 92),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppColors.tint,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                jam,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                  color: AppColors.plum700,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.keyboard_arrow_down,
                  size: 18, color: AppColors.plum700),
            ],
          ),
        ),
      ),
    );
  }

  Widget _barisHari(int i) {
    final h = _jadwal[i];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _kartu(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Switch(
                  value: h.buka,
                  onChanged: (v) => setState(() => _jadwal[i] = h.salin(buka: v)),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        namaHari[i],
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        h.ringkas,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ),
                if (h.buka)
                  IconButton(
                    tooltip: 'Samakan semua hari dengan ${namaHari[i]}',
                    onPressed: () => _samakanSemua(h.jamBuka, h.jamTutup),
                    icon: const Icon(Icons.copy_all_outlined,
                        color: AppColors.rose500),
                  ),
              ],
            ),
            if (h.buka)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    _pilJam(h.jamBuka, () => _pilihJam(i, true), 'Jam buka'),
                    const Text('sampai',
                        style: TextStyle(
                            fontSize: 12, color: AppColors.inkSoft)),
                    _pilJam(h.jamTutup, () => _pilihJam(i, false), 'Jam tutup'),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ---------- Layar ----------

  @override
  Widget build(BuildContext context) {
    final semuaLibur = _jadwal.every((h) => !h.buka);
    final sesuaiJadwal = dalamJadwal(_jadwal);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Column(
        children: [
          HeaderMelengkung(
            tinggi: 110,
            child: Row(
              children: [
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Kembali',
                  onPressed: () => context.pop(),
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                ),
                const SizedBox(width: 4),
                const Expanded(
                  child: Text(
                    'Jam operasional',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
              children: [
                // Sakelar manual
                _kartu(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 8),
                  child: Row(
                    children: [
                      _ikonBulat(Icons.storefront_outlined),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Terima pesanan',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                            Text(
                              _buka
                                  ? 'Menerima pesanan sesuai jadwal'
                                  : 'Ditutup manual, abaikan jadwal',
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.inkSoft),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _buka,
                        onChanged: (v) => setState(() => _buka = v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Status menurut jadwal sekarang
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: (_buka && sesuaiJadwal)
                        ? AppColors.successBg
                        : AppColors.tint,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        (_buka && sesuaiJadwal)
                            ? Icons.check_circle_outline
                            : Icons.do_not_disturb_on_outlined,
                        size: 18,
                        color: (_buka && sesuaiJadwal)
                            ? AppColors.success
                            : AppColors.plum700,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          !_buka
                              ? 'Saat ini Tutup (ditutup manual).'
                              : sesuaiJadwal
                              ? 'Saat ini Buka sesuai jadwal.'
                              : 'Saat ini Tutup (di luar jadwal).',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: (_buka && sesuaiJadwal)
                                ? AppColors.success
                                : AppColors.plum700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Pilihan cepat
                const Text('Atur cepat',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink)),
                const SizedBox(height: 4),
                const Text('Terapkan satu jam ke semua hari.',
                    style: TextStyle(fontSize: 12, color: AppColors.inkSoft)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final p in _preset)
                      ActionChip(
                        label: Text(p.$1 == '24 jam'
                            ? '24 jam'
                            : '${p.$1} ${p.$2}-${p.$3}'),
                        onPressed: () => _samakanSemua(p.$2, p.$3),
                      ),
                  ],
                ),
                const SizedBox(height: 20),

                // Jadwal per hari
                const Text('Jadwal per hari',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink)),
                const SizedBox(height: 4),
                const Text(
                    'Matikan sakelar untuk hari libur. Jam tutup lebih awal dari jam buka berarti buka sampai lewat tengah malam.',
                    style: TextStyle(fontSize: 12, color: AppColors.inkSoft)),
                const SizedBox(height: 10),
                for (var i = 0; i < _jadwal.length; i++) _barisHari(i),
                if (semuaLibur)
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Text(
                      'Semua hari libur: stan akan selalu tampil Tutup.',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.plum700),
                    ),
                  ),
                const SizedBox(height: 6),
                const Text(
                  'Di luar jadwal, stan tampil Tutup dan tidak menerima pesanan.',
                  style: TextStyle(fontSize: 12, color: AppColors.inkSoft),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: TombolGradien(
            label: 'Simpan',
            memuat: _menyimpan,
            onPressed: _simpan,
          ),
        ),
      ),
    );
  }
}
