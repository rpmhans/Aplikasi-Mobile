import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/courier_state.dart';

class CourierEditProfilScreen extends StatefulWidget {
  const CourierEditProfilScreen({super.key});

  @override
  State<CourierEditProfilScreen> createState() =>
      _CourierEditProfilScreenState();
}

class _CourierEditProfilScreenState extends State<CourierEditProfilScreen> {
  final _nama = TextEditingController();
  final _hp = TextEditingController();
  late String _tujuan;

  @override
  void initState() {
    super.initState();
    final c = context.read<CourierState>();
    _nama.text = c.nama;
    _hp.text = c.noHp;
    _tujuan = c.tujuan;
  }

  @override
  void dispose() {
    _nama.dispose();
    _hp.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.read<CourierState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profil')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _nama,
            decoration: const InputDecoration(hintText: 'Nama'),
          ),
          const SizedBox(height: 12),
          TextField(
            enabled: false,
            controller: TextEditingController(text: c.email),
            decoration: const InputDecoration(hintText: 'Email'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _hp,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(hintText: 'No. HP'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _tujuan,
            decoration: const InputDecoration(hintText: 'Tujuan pencairan'),
            items: const [
              DropdownMenuItem(value: 'e-wallet', child: Text('E-wallet')),
              DropdownMenuItem(value: 'rekening', child: Text('Rekening bank')),
            ],
            onChanged: (v) => setState(() => _tujuan = v!),
          ),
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
                    const SnackBar(content: Text('Nama wajib diisi')));
                return;
              }
              c.simpanProfil(
                nama: _nama.text.trim(),
                noHp: _hp.text.trim(),
                tujuan: _tujuan,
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