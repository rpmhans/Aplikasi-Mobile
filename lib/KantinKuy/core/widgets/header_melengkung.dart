import 'package:flutter/material.dart';
import '../app_theme.dart';

/// Header gradasi brand dengan sudut bawah membulat 28px dan cahaya halus
/// di pojok kanan atas. Dipakai bersama oleh layar pembeli, tenant, dan kurir.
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
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        gradient: AppColors.gradient,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Stack(
        children: [
          // Overlay cahaya: radial putih 22% -> transparan
          Positioned(
            top: -70,
            right: -50,
            child: Container(
              width: 220,
              height: 220,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [Color(0x38FFFFFF), Color(0x00FFFFFF)],
                ),
              ),
            ),
          ),
          // Positioned.fill: isi header memenuhi tinggi, jadi bisa rata tengah
          Positioned.fill(child: SafeArea(bottom: false, child: child)),
        ],
      ),
    );
  }
}
