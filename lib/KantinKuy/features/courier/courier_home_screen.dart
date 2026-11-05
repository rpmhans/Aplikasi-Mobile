import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/courier_state.dart';
import 'courier_board_screen.dart';
import 'courier_aktif_screen.dart';
import 'courier_dompet_screen.dart';
import 'courier_profil_screen.dart';

class CourierHomeScreen extends StatelessWidget {
  const CourierHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<CourierState>();
    return Scaffold(
      body: IndexedStack(
        index: c.tab,
        children: const [
          CourierBoardScreen(),
          CourierAktifScreen(),
          CourierDompetScreen(),
          CourierProfilScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: c.tab,
        onDestinationSelected: c.pilihTab,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.work_outline), label: 'Job'),
          NavigationDestination(
              icon: Icon(Icons.directions_run), label: 'Aktif'),
          NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined),
              label: 'Dompet'),
          NavigationDestination(
              icon: Icon(Icons.person_outline), label: 'Profil'),
        ],
      ),
    );
  }
}