import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/lokasi_state.dart';
import '../../models/drop_point.dart';
import '../../service/mock_menu_repository.dart';


class PilihLokasiScreen extends StatefulWidget {
  const PilihLokasiScreen({super.key});

  @override
  State<PilihLokasiScreen> createState() => _PilihLokasiScreenState();
}

class _PilihLokasiScreenState extends State<PilihLokasiScreen> {
  final _repo = MockMenuRepository();
  late Future<List<TitikAntar>> _data;
  List<TitikAntar> _semua = [];

  String? _fakultas;
  String? _gedung;
  String? _idTitik;
  final _catatanController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _data = _repo.ambilTitikAntar();
    _catatanController.text = context.read<LokasiState>().catatan;
  }

  @override
  void dispose() {
    _catatanController.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final t = _semua.firstWhere((x) => x.id == _idTitik);
    await context.read<LokasiState>().simpan(
      idDropPoint: t.id,
      fakultas: t.fakultas,
      gedung: t.gedung,
      lantai: t.lantaiTampil,
      catatan: _catatanController.text.trim(),
    );
    if (mounted) context.go('/buyer');
  }

  // ---------- Komponen kecil ----------

  InputDecoration _dekor(String hint, IconData ikon) {
    OutlineInputBorder garis(Color warna, double lebar) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: warna, width: lebar),
    );
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(ikon, color: AppColors.primary, size: 20),
      filled: true,
      fillColor: AppColors.surface,
      contentPadding:
      const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: garis(AppColors.border, 1),
      focusedBorder: garis(AppColors.primary, 1.6),
      disabledBorder: garis(AppColors.border, 1),
      border: garis(AppColors.border, 1),
    );
  }

  Widget _header(BuildContext context) {
    final bisaKembali = context.canPop();
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
          bisaKembali ? 8 : 20,
          MediaQuery.of(context).padding.top + (bisaKembali ? 8 : 16),
          20,
          24),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (bisaKembali)
            IconButton(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back, color: Colors.white),
            ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: bisaKembali ? 8 : 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Antar ke mana?',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Pilih lokasimu di Kampus Ketintang supaya kurir tahu tujuan antar.',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pesanTengah(IconData ikon, String judul, {Widget? aksi}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: Icon(ikon, size: 46, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            Text(judul,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.bold)),
            if (aksi != null) ...[
              const SizedBox(height: 12),
              aksi,
            ],
          ],
        ),
      ),
    );
  }

  // ---------- Layar ----------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          _header(context),
          Expanded(
            child: FutureBuilder<List<TitikAntar>>(
              future: _data,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                }
                if (snap.hasError) {
                  return _pesanTengah(
                    Icons.wifi_off_rounded,
                    'Gagal memuat titik antar',
                    aksi: OutlinedButton(
                      onPressed: () =>
                          setState(() => _data = _repo.ambilTitikAntar()),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 28, vertical: 14),
                      ),
                      child: const Text('Coba lagi'),
                    ),
                  );
                }
                _semua = snap.data ?? [];
                if (_semua.isEmpty) {
                  return _pesanTengah(
                    Icons.location_off_outlined,
                    'Belum ada titik antar. Hubungi pengelola.',
                  );
                }

                final daftarFakultas =
                _semua.map((t) => t.fakultas).toSet().toList()..sort();
                final daftarGedung = _semua
                    .where((t) => t.fakultas == _fakultas)
                    .map((t) => t.gedung)
                    .toSet()
                    .toList()
                  ..sort();
                final daftarTitik = _semua
                    .where(
                        (t) => t.fakultas == _fakultas && t.gedung == _gedung)
                    .toList();

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Container(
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DropdownButtonFormField<String>(
                          value: _fakultas,
                          isExpanded: true,
                          decoration: _dekor('Fakultas', Icons.school_outlined),
                          items: daftarFakultas
                              .map((f) =>
                              DropdownMenuItem(value: f, child: Text(f)))
                              .toList(),
                          onChanged: (v) => setState(() {
                            _fakultas = v;
                            _gedung = null;
                            _idTitik = null;
                          }),
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          value: _gedung,
                          isExpanded: true,
                          decoration:
                          _dekor('Gedung', Icons.apartment_outlined),
                          items: daftarGedung
                              .map((g) =>
                              DropdownMenuItem(value: g, child: Text(g)))
                              .toList(),
                          onChanged: _fakultas == null
                              ? null
                              : (v) => setState(() {
                            _gedung = v;
                            _idTitik = null;
                          }),
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          value: _idTitik,
                          isExpanded: true,
                          decoration: _dekor(
                              'Lantai / titik antar', Icons.location_on_outlined),
                          items: daftarTitik
                              .map((t) => DropdownMenuItem(
                              value: t.id, child: Text(t.label)))
                              .toList(),
                          onChanged: _gedung == null
                              ? null
                              : (v) => setState(() => _idTitik = v),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _catatanController,
                          decoration: _dekor(
                            'Catatan (opsional): depan lab, baju hitam',
                            Icons.edit_note,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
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
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _idTitik != null ? _simpan : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppColors.primarySoft,
                    disabledForegroundColor: Colors.white,
                    elevation: 0,
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Simpan lokasi',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.bold)),
                ),
              ),
              TextButton(
                onPressed: () => context.go('/buyer'),
                child: const Text('Lewati, pilih nanti',
                    style: TextStyle(color: AppColors.muted)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}