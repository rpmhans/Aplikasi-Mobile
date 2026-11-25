import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/app_theme.dart';

/// Layar sambutan KantinKuy (tema pink-putih, warna dari AppColors).
/// Latar berganti nuansa pink mengikuti menu yang tampil, dengan sheet putih
/// bergelombang di bawah berisi tombol Masuk dan Daftar. Tanpa paket baru.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({
    super.key,
    required this.onMasuk,
    required this.onDaftar,
  });

  final VoidCallback onMasuk;
  final VoidCallback onDaftar;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _Menu {
  final String nama;
  final String deskripsi;
  final String foto; // path gambar di assets/images/
  final Color warna;
  const _Menu(this.nama, this.deskripsi, this.foto, this.warna);
}

// Semua warna latar masih keluarga pink, supaya tetap sama dengan tema aplikasi.
final _daftar = <_Menu>[
  _Menu('Ayam geprek', 'Pedas, renyah, bikin nagih',
      'assets/images/ayam_geprek.jpg', AppColors.primary),
  _Menu('Mie ayam bakso', 'Hangat, pas buat jeda kelas',
      'assets/images/mie_ayam.jpg', AppColors.primaryLight),
  _Menu('Boba stroberi', 'Dingin, manis, segar',
      'assets/images/boba_stroberi.jpg', const Color(0xFFE8456B)),
  _Menu('Beef steak', 'Porsi mewah, harga mahasiswa',
      'assets/images/steak.jpg', const Color(0xFFFF6B8B)),
];

class _WelcomeScreenState extends State<WelcomeScreen> {
  int _i = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _mulaiTimer();
  }

  void _mulaiTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      setState(() => _i = (_i + 1) % _daftar.length);
    });
  }

  void _pilih(int index) {
    setState(() => _i = index);
    _mulaiTimer(); // hitung ulang supaya tidak langsung ganti sendiri
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = _daftar[_i];
    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeInOut,
        color: r.warna,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _header(),
              Expanded(child: _hero(r)),
              _sheetBawah(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
      child: Row(
        children: [
          const Text(
            'KantinKuy',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0x33FFFFFF),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Express',
              style: TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _hero(_Menu r) {
    final n = _daftar.length;
    final berikut = [(_i + 1) % n, (_i + 2) % n];
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Lapar?\nPesan tanpa antre.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 34,
              height: 1.1,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Dari kantin kampus langsung ke tanganmu.',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 500),
                    transitionBuilder: (child, anim) => ScaleTransition(
                      scale: anim,
                      child: FadeTransition(opacity: anim, child: child),
                    ),
                    child: Column(
                      key: ValueKey(_i),
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 210,
                          height: 210,
                          padding: const EdgeInsets.all(5),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: ClipOval(
                            child: Image.asset(r.foto, fit: BoxFit.cover),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          r.nama,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          r.deskripsi,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final idx in berikut) _thumbnail(idx),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _thumbnail(int index) {
    return GestureDetector(
      onTap: () => _pilih(index),
      child: Container(
        width: 64,
        height: 64,
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(3),
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: ClipOval(
          child: Image.asset(_daftar[index].foto, fit: BoxFit.cover),
        ),
      ),
    );
  }

  Widget _sheetBawah() {
    final bawah = MediaQuery.of(context).padding.bottom;
    return ClipPath(
      clipper: _GelombangClipper(),
      child: Container(
        width: double.infinity,
        color: AppColors.surface, // putih
        padding: EdgeInsets.fromLTRB(24, 52, 24, 20 + bawah),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int k = 0; k < _daftar.length; k++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: k == _i ? 22 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: k == _i ? AppColors.primary : AppColors.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 52,
              width: double.infinity,
              child: ElevatedButton(
                onPressed: widget.onMasuk,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(26),
                  ),
                ),
                child: const Text(
                  'Masuk',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 52,
              width: double.infinity,
              child: OutlinedButton(
                onPressed: widget.onDaftar,
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.surface,
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(26),
                  ),
                ),
                child: const Text(
                  'Daftar akun baru',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Memotong tepi atas sheet menjadi gelombang.
class _GelombangClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final w = size.width;
    final p = Path()..moveTo(0, 28);
    p.quadraticBezierTo(w * 0.15, 0, w * 0.35, 22);
    p.quadraticBezierTo(w * 0.55, 44, w * 0.75, 18);
    p.quadraticBezierTo(w * 0.9, 2, w, 24);
    p.lineTo(w, size.height);
    p.lineTo(0, size.height);
    p.close();
    return p;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}