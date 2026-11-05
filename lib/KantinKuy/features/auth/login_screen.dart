import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Pengendali untuk membaca teks yang diketik pengguna
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  // Menyembunyikan atau menampilkan kata sandi
  bool _sembunyikanSandi = true;

  // Dibersihkan saat layar ditutup supaya tidak boros memori
  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onMasuk() {
    // Nanti diisi: login ke Supabase
    debugPrint('Email: ${_emailController.text}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Tempat logo (sementara kotak abu-abu)
                Container(
                  height: 100,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE9EC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: const Text('LOGO'),
                ),
                const SizedBox(height: 32),

                // Kolom email
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(hintText: 'Email'),
                ),
                const SizedBox(height: 16),

                // Kolom kata sandi
                TextField(
                  controller: _passwordController,
                  obscureText: _sembunyikanSandi,
                  decoration: InputDecoration(
                    hintText: 'Kata sandi',
                    suffixIcon: IconButton(
                      icon: Icon(_sembunyikanSandi
                          ? Icons.visibility_off
                          : Icons.visibility),
                      onPressed: () {
                        setState(() {
                          _sembunyikanSandi = !_sembunyikanSandi;
                        });
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Tombol Masuk (gayanya otomatis dari tema)
                ElevatedButton(
                  onPressed: _onMasuk,
                  child: const Text('Masuk'),
                ),
                const SizedBox(height: 16),

                // Tautan ke layar Daftar
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Belum punya akun? '),
                    GestureDetector(
                        onTap: () => context.go('/register'),
                      child: const Text(
                        'Daftar',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}