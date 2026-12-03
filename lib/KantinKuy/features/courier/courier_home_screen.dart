import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/courier_state.dart';
import '../../core/widgets/nav_bawah.dart';
import '../buyer/profil_screen.dart';
import 'courier_board_screen.dart';
import 'courier_aktif_screen.dart';
import 'courier_dompet_screen.dart';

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
          ProfilScreen(peran: 'courier'),
        ],
      ),
      bottomNavigationBar: NavBawah(
        indeks: c.tab,
        onPilih: c.pilihTab,
        item: const [
          ItemNav(Icons.work_outline, 'Job'),
          ItemNav(Icons.directions_run, 'Aktif'),
          ItemNav(Icons.account_balance_wallet_outlined, 'Dompet'),
          ItemNav(Icons.person_outline, 'Profil'),
        ],
      ),
    );
  }
}