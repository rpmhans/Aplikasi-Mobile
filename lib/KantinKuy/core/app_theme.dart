import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Token warna KantinKuy. Sumber kebenaran: kantinkuy-design-spec.md.
/// Jangan menulis warna langsung di layar; pakai token di bawah.
class AppColors {
  // ---- Brand ----
  static const rose300 = Color(0xFFFF8FA8);
  static const rose500 = Color(0xFFE23A5F);
  static const plum700 = Color(0xFF9D174D);
  static const plum900 = Color(0xFF3B0F26);

  // ---- Netral ----
  static const ink = Color(0xFF1C1721); // teks utama
  static const inkSoft = Color(0xFF6B6573); // teks sekunder, placeholder
  static const bg = Color(0xFFFBF7F8); // latar halaman
  static const surface = Color(0xFFFFFFFF); // kartu, input, nav
  static const tint = Color(0xFFFCE9EF); // badge ringan, latar lembut
  static const border = Color(0xFFF0E2E7); // garis pemisah, border kartu
  static const borderDashed = Color(0xFFE8CDD6);

  // ---- Status ----
  static const success = Color(0xFF1E9E6A);
  static const successBg = Color(0xFFE6F6EF);

  // Spec tidak punya warna error terpisah (satu aksen saja), jadi status
  // "Tutup" / gagal memakai plum-700 dan latar lembutnya.
  static const danger = plum700;
  static const dangerBg = Color(0x1F9D174D);

  // ---- Bayangan lembut (bukan hitam) ----
  static const shadowSoft = Color(0x149D174D);
  static const shadowSoft2 = Color(0x1A9D174D);

  // ---- Gradasi: hanya untuk header dan tombol utama ----
  static const gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF7A95), rose500, plum700],
    stops: [0.0, 0.55, 1.0],
  );
  static const gradientSurface = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [tint, bg],
  );

  // ---- Nama lama (dipetakan ke token baru supaya semua layar ikut berubah) ----
  static const primary = rose500;
  static const primaryLight = rose300;
  static const primarySoft = tint;
  static const accent = success;
  static const background = bg;
  static const text = ink;
  static const muted = inkSoft;
  static const placeholder = tint;
}

class AppShadows {
  /// Kartu dan search bar yang menumpang.
  static const card = [
    BoxShadow(
      color: Color(0x599D174D), // plum-700, 35%
      blurRadius: 30,
      spreadRadius: -12,
      offset: Offset(0, 10),
    ),
  ];

  /// Tombol utama, chip aktif, item nav aktif.
  static const cta = [
    BoxShadow(
      color: Color(0xB3E23A5F), // rose-500, 70%
      blurRadius: 18,
      spreadRadius: -8,
      offset: Offset(0, 8),
    ),
  ];
}

class AppTheme {
  static const Color primary = AppColors.primary;
  static const Color background = AppColors.background;
  static const Color border = AppColors.border;

  static ThemeData get light {
    final skema = ColorScheme.fromSeed(
      seedColor: AppColors.rose500,
      primary: AppColors.rose500,
      onPrimary: Colors.white,
      secondary: AppColors.success,
      error: AppColors.plum700,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      surfaceContainerLow: AppColors.surface,
      surfaceContainer: AppColors.surface,
      surfaceContainerHigh: AppColors.surface,
      surfaceContainerHighest: AppColors.surface,
    );

    OutlineInputBorder garis(Color warna, [double lebar = 1.2]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: warna, width: lebar),
        );

    // Plus Jakarta Sans (cadangan: font bawaan sistem kalau belum terunduh)
    final dasar = ThemeData.light().textTheme.apply(
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    );
    final teks = GoogleFonts.plusJakartaSansTextTheme(dasar).copyWith(
      bodyMedium: GoogleFonts.plusJakartaSans(
        fontSize: 13.5,
        color: AppColors.ink,
      ),
      bodySmall: GoogleFonts.plusJakartaSans(
        fontSize: 12,
        color: AppColors.inkSoft,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: skema,
      scaffoldBackgroundColor: AppColors.bg,
      dividerColor: AppColors.border,
      textTheme: teks,

      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.rose500,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.rose500,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.tint,
          disabledForegroundColor: AppColors.inkSoft,
          minimumSize: const Size.fromHeight(48),
          elevation: 0,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.rose500,
          backgroundColor: AppColors.surface,
          side: const BorderSide(color: AppColors.rose500, width: 1.5),
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.rose500),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        hintStyle: const TextStyle(color: AppColors.inkSoft, fontSize: 13.5),
        border: garis(AppColors.border),
        enabledBorder: garis(AppColors.border),
        focusedBorder: garis(AppColors.rose500, 2),
        disabledBorder: garis(AppColors.border),
      ),

      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.rose500,
        side: const BorderSide(color: AppColors.border),
        labelStyle: const TextStyle(
          color: AppColors.ink,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: const TextStyle(
          color: Colors.white,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
        checkmarkColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),

      // Cadangan saja. Bottom nav aplikasi memakai widget NavBawah
      // (pill gradasi) supaya sesuai spec.
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.rose500,
        surfaceTintColor: Colors.transparent,
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
          color: s.contains(WidgetState.selected)
              ? Colors.white
              : AppColors.inkSoft,
        )),
        labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: s.contains(WidgetState.selected)
              ? AppColors.rose500
              : AppColors.inkSoft,
        )),
      ),

      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected)
              ? AppColors.tint
              : AppColors.surface),
          foregroundColor: const WidgetStatePropertyAll(AppColors.ink),
          side: const WidgetStatePropertyAll(
              BorderSide(color: AppColors.border)),
        ),
      ),

      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith((s) =>
        s.contains(WidgetState.selected)
            ? AppColors.rose500
            : AppColors.inkSoft),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),

      progressIndicatorTheme:
      const ProgressIndicatorThemeData(color: AppColors.rose500),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: const TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
