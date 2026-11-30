import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/session_state.dart';
import '../../core/tenant_state.dart';
import '../buyer/profil_screen.dart';
import 'tenant_orders_screen.dart';
import 'tenant_menu_screen.dart';
import 'tenant_laporan_screen.dart';
import 'tenant_buat_stan_screen.dart';

class TenantHomeScreen extends StatefulWidget {
  const TenantHomeScreen({super.key});

  @override
  State<TenantHomeScreen> createState() => _TenantHomeScreenState();
}

class _TenantHomeScreenState extends State<TenantHomeScreen> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    // Baca stan milik akun yang sedang login
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<TenantState>().muat();
    });
  }

  Widget _stanKosong(TenantState t) {
    final gagal = t.galat.isNotEmpty;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: const BoxDecoration(
                  color: AppColors.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  gagal ? Icons.wifi_off_rounded : Icons.storefront_outlined,
                  size: 46,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                gagal ? 'Stan tidak bisa dimuat' : 'Stanmu belum terdaftar',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                gagal
                    ? t.galat
                    : 'Akun ini belum punya stan di database. Hubungi pengelola untuk membuatkan stanmu.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => context.read<TenantState>().muat(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: const StadiumBorder(),
                  padding:
                  const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                ),
                child: const Text('Muat ulang',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              TextButton(
                onPressed: () => context.read<SessionState>().keluar(),
                child: const Text('Keluar',
                    style: TextStyle(color: AppColors.danger)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<TenantState>();

    if (t.memuat) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }
    if (!t.adaStan) {
      // Gagal memuat -> tombol muat ulang. Belum punya stan -> form Buat stan.
      return t.galat.isNotEmpty
          ? _stanKosong(t)
          : const TenantBuatStanScreen();
    }

    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: const [
          TenantOrdersScreen(),
          TenantMenuScreen(),
          TenantLaporanScreen(),
          ProfilScreen(peran: 'tenant'),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined), label: 'Pesanan'),
          NavigationDestination(
              icon: Icon(Icons.restaurant_menu), label: 'Menu'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Laporan'),
          NavigationDestination(
              icon: Icon(Icons.person_outline), label: 'Profil'),
        ],
      ),
    );
  }
}