import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/session_state.dart';
import '../../core/widgets/header_melengkung.dart';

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

  // True selama proses masuk berjalan (mencegah ketuk ganda)
  bool _memproses = false;

  // Dibersihkan saat layar ditutup supaya tidak boros memori
  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _onMasuk() async {
    if (_memproses) return;
    setState(() => _memproses = true);

    final error = await context.read<SessionState>().masuk(
      _emailController.text.trim(),
      _passwordController.text,
    );

    // Kalau berhasil, router memindahkan layar dan widget ini sudah tidak ada
    if (!mounted) return;
    setState(() => _memproses = false);
    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Column(
          children: [
            HeaderMelengkung(
              tinggi: 230,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 24, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => context.go('/welcome'),
                    ),
                    const Spacer(),
                    const Padding(
                      padding: EdgeInsets.only(left: 12),
                      child: Text('Masuk',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 30,
                              fontWeight: FontWeight.w900)),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(left: 12),
                      child: Text('Selamat datang kembali di KantinKuy',
                          style: TextStyle(color: Colors.white70)),
                    ),
                    const SizedBox(height: 44),
                  ],
                ),
              ),
            ),

            // Kartu formulir (menimpa sedikit bagian bawah header)
            Transform.translate(
              offset: const Offset(0, -28),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: AppColors.border),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.shadowSoft,
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Kolom email
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        hintText: 'Email',
                        prefixIcon: Icon(Icons.mail_outline),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Kolom kata sandi
                    TextField(
                      controller: _passwordController,
                      obscureText: _sembunyikanSandi,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _onMasuk(),
                      decoration: InputDecoration(
                        hintText: 'Kata sandi',
                        prefixIcon: const Icon(Icons.lock_outline),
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

                    // Tombol Masuk
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: AppColors.border,
                          elevation: 0,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: _memproses ? null : _onMasuk,
                        child: _memproses
                            ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                            : const Text('Masuk',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Tautan ke layar Daftar
            Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Belum punya akun? '),
                  GestureDetector(
                    onTap: () => context.go('/register'),
                    child: const Text(
                      'Daftar',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}