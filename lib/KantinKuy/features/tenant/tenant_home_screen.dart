import 'package:flutter/material.dart';
import '../buyer/profil_screen.dart';
import 'tenant_orders_screen.dart';
import 'tenant_menu_screen.dart';
import 'tenant_laporan_screen.dart';

class TenantHomeScreen extends StatefulWidget {
  const TenantHomeScreen({super.key});

  @override
  State<TenantHomeScreen> createState() => _TenantHomeScreenState();
}

class _TenantHomeScreenState extends State<TenantHomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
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
          NavigationDestination(
              icon: Icon(Icons.bar_chart), label: 'Laporan'),
          NavigationDestination(
              icon: Icon(Icons.person_outline), label: 'Profil'),
        ],
      ),
    );
  }
}