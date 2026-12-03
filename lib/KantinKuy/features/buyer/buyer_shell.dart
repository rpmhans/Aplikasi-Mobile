import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/session_state.dart';
import '../../core/widgets/nav_bawah.dart';
import 'buyer_home_screen.dart';
import 'pesanan_screen.dart';
import 'riwayat_screen.dart';
import 'profil_screen.dart';

class BuyerShell extends StatefulWidget {
  final int tabAwal;
  const BuyerShell({super.key, this.tabAwal = 0});

  @override
  State<BuyerShell> createState() => _BuyerShellState();
}

class _BuyerShellState extends State<BuyerShell> {
  late int _tab = widget.tabAwal;

  @override
  void didUpdateWidget(BuyerShell old) {
    super.didUpdateWidget(old);
    if (old.tabAwal != widget.tabAwal) _tab = widget.tabAwal;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: const [
          BuyerHomeScreen(),
          PesananScreen(),
          RiwayatScreen(),
          ProfilScreen()
        ],
      ),
      bottomNavigationBar: NavBawah(
        indeks: _tab,
        onPilih: (i) => setState(() => _tab = i),
        item: const [
          ItemNav(Icons.home_outlined, 'Beranda'),
          ItemNav(Icons.receipt_long_outlined, 'Pesanan'),
          ItemNav(Icons.history, 'Riwayat'),
          ItemNav(Icons.person_outline, 'Profil'),
        ],
      ),
    );
  }
}

// Sementara. Diganti P32-P34 (Profil). Tombol Keluar sudah berfungsi.
class _ProfilSementara extends StatelessWidget {
  const _ProfilSementara();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Keluar'),
            onTap: () => context.read<SessionState>().keluar(),
          ),
        ],
      ),
    );
  }
}