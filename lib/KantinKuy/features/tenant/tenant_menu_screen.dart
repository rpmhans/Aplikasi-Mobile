import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/format.dart';
import '../../core/tenant_state.dart';

class TenantMenuScreen extends StatelessWidget {
  const TenantMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tenant = context.watch<TenantState>();
    final menu = tenant.menu;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Menu'),
        actions: [
          TextButton(
            onPressed: () => context.push('/tenant/menu/baru'),
            child: const Text('+ Tambah'),
          ),
        ],
      ),
      body: menu.isEmpty
      // T11
          ? Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.restaurant_menu, size: 56),
            const SizedBox(height: 12),
            const Text('Belum ada menu',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const Text(
                'Tambahkan menu supaya muncul di katalog pembeli.',
                style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => context.push('/tenant/menu/baru'),
              child: const Text('+ Tambah menu'),
            ),
          ],
        ),
      )
      // T10
          : ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: menu.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final m = menu[i];
          return InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => context.push('/tenant/menu/${m.id}'),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFFFB3C1)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE9EC),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: const Text('IMG',
                        style: TextStyle(fontSize: 10)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.nama,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold)),
                        Text(rupiah(m.harga),
                            style: const TextStyle(
                                fontSize: 12, color: Colors.grey)),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 80,
                    height: 40,
                    child: m.tersedia
                        ? ElevatedButton(
                      onPressed: () => context
                          .read<TenantState>()
                          .toggleStok(m.id),
                      child: const Text('Ada'),
                    )
                        : OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          minimumSize:
                          const Size.fromHeight(40)),
                      onPressed: () => context
                          .read<TenantState>()
                          .toggleStok(m.id),
                      child: const Text('Habis'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}