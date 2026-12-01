import 'package:flutter/material.dart';
import '../app_theme.dart';

/// Foto menu dari alamat (foto_url). Kalau belum ada foto atau gagal dimuat,
/// yang tampil kotak pink dengan ikon makanan. Dipakai bersama oleh layar
/// pembeli dan tenant supaya tampilannya sama.
class FotoMenu extends StatelessWidget {
  const FotoMenu({
    super.key,
    required this.url,
    required this.tinggi,
    this.lebar,
    this.radius = 14,
    this.ukuranIkon = 26,
  });

  final String? url;
  final double tinggi;
  final double? lebar; // null atau double.infinity = selebar induknya
  final double radius;
  final double ukuranIkon;

  Widget _kosong() {
    return Container(
      color: AppColors.placeholder,
      alignment: Alignment.center,
      child: Icon(Icons.restaurant,
          color: AppColors.primary, size: ukuranIkon),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ada = url != null && url!.isNotEmpty;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: lebar,
        height: tinggi,
        child: ada
            ? Image.network(
          url!,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _kosong(),
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return _kosong();
          },
        )
            : _kosong(),
      ),
    );
  }
}