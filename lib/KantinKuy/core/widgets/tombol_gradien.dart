import 'package:flutter/material.dart';
import '../app_theme.dart';

/// Tombol utama (CTA) bergradasi brand, teks putih tebal, bayangan CTA.
/// Kalau onPressed null, tampil lembut (tint) dan tidak bisa ditekan.
class TombolGradien extends StatelessWidget {
  const TombolGradien({
    super.key,
    required this.label,
    required this.onPressed,
    this.ikon,
    this.tinggi = 52,
    this.memuat = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? ikon;
  final double tinggi;
  final bool memuat;

  @override
  Widget build(BuildContext context) {
    final hidup = onPressed != null;
    final fg = hidup ? Colors.white : AppColors.inkSoft;
    return Semantics(
      button: true,
      enabled: hidup && !memuat,
      label: label,
      child: Container(
        height: tinggi,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: hidup ? AppColors.gradient : null,
          color: hidup ? null : AppColors.tint,
          borderRadius: BorderRadius.circular(999),
          boxShadow: hidup ? AppShadows.cta : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: (hidup && !memuat) ? onPressed : null,
            child: Center(
              child: memuat
                  ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2.4, color: Colors.white),
              )
                  : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (ikon != null) ...[
                    Icon(ikon, size: 20, color: fg),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    label,
                    style: TextStyle(
                      color: fg,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
