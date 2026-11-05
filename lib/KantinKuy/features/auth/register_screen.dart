import 'package:flutter/material.dart';
import '../buyer/buyer_home_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/session_state.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _namaController = TextEditingController();
  final _emailController = TextEditingController();
  final _hpController = TextEditingController();
  final _passwordController = TextEditingController();

  // Peran yang dipilih. Nilainya sementara, nanti disamakan
  // dengan isi kolom role di tabel users (tanya Gerald/Fajrul).
  String _peran = 'buyer';

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _hpController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onDaftar() {
    // Sementara: pura-pura daftar. Tenant/kurir belum terverifikasi.
    context.read<SessionState>().masuk(
      role: _peran,
      isVerified: _peran == 'buyer',
    );
  }

  // Membuat satu chip pilihan peran
  Widget _chipPeran(String nilai, String label) {
    return ChoiceChip(
      label: Text(label),
      selected: _peran == nilai,
      onSelected: (_) => setState(() => _peran = nilai),
    );
  }

  @override
  Widget build(BuildContext context) {
    final perluVerifikasi = _peran != 'buyer';

    return Scaffold(
      appBar: AppBar(title: const Text('Daftar')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _namaController,
                decoration: const InputDecoration(hintText: 'Nama'),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(hintText: 'Email'),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _hpController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(hintText: 'No. HP'),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(hintText: 'Kata sandi'),
              ),
              const SizedBox(height: 24),

              const Text(
                'Daftar sebagai',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  _chipPeran('buyer', 'Pembeli'),
                  _chipPeran('tenant', 'Pemilik Kantin'),
                  _chipPeran('courier', 'Kurir'),
                ],
              ),

              // Keterangan hanya muncul untuk tenant dan kurir
              if (perluVerifikasi) ...[
                const SizedBox(height: 8),
                const Text(
                  'Pemilik kantin dan kurir perlu diverifikasi pengelola sebelum akun aktif.',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
              const SizedBox(height: 32),

              ElevatedButton(
                onPressed: _onDaftar,
                child: const Text('Daftar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}