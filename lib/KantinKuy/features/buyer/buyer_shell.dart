import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/session_state.dart';
import 'buyer_home_screen.dart';
import 'pesanan_screen.dart';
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
          _RiwayatSementara(),
          ProfilScreen()
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined), label: 'Beranda'),
          NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined), label: 'Pesanan'),
          NavigationDestination(icon: Icon(Icons.history), label: 'Riwayat'),
          NavigationDestination(
              icon: Icon(Icons.person_outline), label: 'Profil'),
        ],
      ),
    );
  }
}

// Sementara. Diganti P27-P30 (Riwayat)
class _RiwayatSementara extends StatelessWidget {
  const _RiwayatSementara();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat')),
      body: const Center(child: Text('Riwayat (segera dibuat)')),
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