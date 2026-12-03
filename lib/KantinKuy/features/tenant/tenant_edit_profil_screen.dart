import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/tenant_state.dart';

class TenantEditProfilScreen extends StatefulWidget {
  const TenantEditProfilScreen({super.key});

  @override
  State<TenantEditProfilScreen> createState() =>
      _TenantEditProfilScreenState();
}

class _TenantEditProfilScreenState extends State<TenantEditProfilScreen> {
  static const _lokasi = [
    'Gedung A1 FT',
    'Gedung A2 FT',
    'Gedung B1 FEB',
    'Gedung C1 FIP',
    'Gedung D1 FMIPA',
  ];

  final _nama = TextEditingController();
  final _deskripsi = TextEditingController();
  late String _pilihLokasi;

  @override
  void initState() {
    super.initState();
    final t = context.read<TenantState>();
    _nama.text = t.namaStan;
    _deskripsi.text = t.deskripsi;
    _pilihLokasi = _lokasi.contains(t.lokasi) ? t.lokasi : _lokasi.first;
  }

  @override
  void dispose() {
    _nama.dispose();
    _deskripsi.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profil stan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _nama,
            decoration: const InputDecoration(hintText: 'Nama stan'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _deskripsi,
            decoration:
            const InputDecoration(hintText: 'Deskripsi singkat'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _pilihLokasi,
            decoration: const InputDecoration(hintText: 'Lokasi'),
            items: _lokasi
                .map((l) => DropdownMenuItem(value: l, child: Text(l)))
                .toList(),
            onChanged: (v) => setState(() => _pilihLokasi = v!),
          ),
          const SizedBox(height: 12),
          Container(
            height: 100,
            decoration: BoxDecoration(
              color: AppColors.tint,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: const Text('Foto stan'),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Ubah kata sandi segera dibuat'))),
            child: const Align(
              alignment: Alignment.centerLeft,
              child: Text('Ubah kata sandi ›'),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton(
            onPressed: () {
              if (_nama.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Nama stan wajib diisi')));
                return;
              }
              context.read<TenantState>().simpanProfil(
                nama: _nama.text.trim(),
                deskripsi: _deskripsi.text.trim(),
                lokasi: _pilihLokasi,
              );
              context.pop();
            },
            child: const Text('Simpan'),
          ),
        ),
      ),
    );
  }
}