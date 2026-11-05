import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/lokasi_state.dart';

class PilihLokasiScreen extends StatefulWidget {
  const PilihLokasiScreen({super.key});

  @override
  State<PilihLokasiScreen> createState() => _PilihLokasiScreenState();
}

class _PilihLokasiScreenState extends State<PilihLokasiScreen> {
  // Data contoh. Nanti diambil dari tabel drop_points.
  static const _fakultas = ['FT', 'FEB', 'FIP', 'FMIPA'];
  static const _gedung = {
    'FT': ['Gedung A1', 'Gedung A2'],
    'FEB': ['Gedung B1'],
    'FIP': ['Gedung C1'],
    'FMIPA': ['Gedung D1'],
  };
  static const _lantai = ['Lantai 1', 'Lantai 2', 'Lantai 3'];

  String? _pilihFakultas;
  String? _pilihGedung;
  String? _pilihLantai;
  final _catatanController = TextEditingController();

  @override
  void dispose() {
    _catatanController.dispose();
    super.dispose();
  }

  bool get _lengkap =>
      _pilihFakultas != null && _pilihGedung != null && _pilihLantai != null;

  Future<void> _simpan() async {
    await context.read<LokasiState>().simpan(
      fakultas: _pilihFakultas!,
      gedung: _pilihGedung!,
      lantai: _pilihLantai!,
      catatan: _catatanController.text.trim(),
    );
    if (mounted) context.go('/buyer');
  }

  @override
  Widget build(BuildContext context) {
    final daftarGedung = _gedung[_pilihFakultas] ?? <String>[];

    return Scaffold(
      appBar: AppBar(title: const Text('Antar ke mana?')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pilih lokasimu di Kampus Ketintang supaya kurir tahu tujuan antar.',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 24),
              DropdownButtonFormField<String>(
                value: _pilihFakultas,
                decoration: const InputDecoration(hintText: 'Fakultas'),
                items: _fakultas
                    .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                    .toList(),
                onChanged: (v) => setState(() {
                  _pilihFakultas = v;
                  _pilihGedung = null; // gedung direset saat fakultas berganti
                }),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _pilihGedung,
                decoration: const InputDecoration(hintText: 'Gedung'),
                items: daftarGedung
                    .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                    .toList(),
                onChanged: _pilihFakultas == null
                    ? null
                    : (v) => setState(() => _pilihGedung = v),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _pilihLantai,
                decoration: const InputDecoration(hintText: 'Lantai / titik antar'),
                items: _lantai
                    .map((l) => DropdownMenuItem(value: l, child: Text(l)))
                    .toList(),
                onChanged: (v) => setState(() => _pilihLantai = v),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _catatanController,
                decoration: const InputDecoration(
                  hintText: 'Catatan (opsional): depan lab, baju hitam',
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _lengkap ? _simpan : null,
                child: const Text('Simpan lokasi'),
              ),
              Center(
                child: TextButton(
                  onPressed: () => context.go('/buyer'),
                  child: const Text('Lewati, pilih nanti'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}