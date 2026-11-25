import 'package:flutter/material.dart';
import '../app_theme.dart';

/// Header berwarna koral-pink dengan sudut bawah melengkung.
/// Dipakai bersama oleh layar pembeli, tenant, dan kurir supaya tampilannya sama.
/// Warna diambil dari AppColors, jadi ikut berubah kalau tema diganti.
class HeaderMelengkung extends StatelessWidget {
  const HeaderMelengkung({
    super.key,
    required this.child,
    this.tinggi = 140,
  });

  final Widget child;
  final double tinggi;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: tinggi,
      decoration: const BoxDecoration(
        gradient: AppColors.gradient,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: child,
      ),
    );
  }
}