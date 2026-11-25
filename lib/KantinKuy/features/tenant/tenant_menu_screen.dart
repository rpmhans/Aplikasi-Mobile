import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/tenant_state.dart';

class TenantMenuScreen extends StatelessWidget {
  const TenantMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tenant = context.watch<TenantState>();
    final menu = tenant.menu;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Kelola menu dan stok',
            style:
            TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 2,
        icon: const Icon(Icons.add),
        label: const Text('Tambah menu',
            style: TextStyle(fontWeight: FontWeight.bold)),
        onPressed: () => context.push('/tenant/menu/baru'),
      ),
      body: menu.isEmpty
      // T11
          ? Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(
                color: AppColors.placeholder,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.restaurant_menu,
                  size: 44, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            const Text('Belum ada menu',
                style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 4),
            const Text(
                'Tambahkan menu supaya muncul di katalog pembeli.',
                style: TextStyle(color: AppColors.muted)),
          ],
        ),
      )
      // T10
          : ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
        itemCount: menu.length + 1,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          if (i == 0) {
            return const Text(
              'Geser tombol di kanan untuk menandai menu ada atau habis. Ketuk kartu untuk mengubah menu.',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            );
          }
          final m = menu[i - 1];
          return Material(
            color: AppColors.surface,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: AppColors.border),
            ),
            child: InkWell(
              onTap: () => context.push('/tenant/menu/${m.id}'),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    // Tempat foto menu (nanti diisi foto dari database)
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppColors.placeholder,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.restaurant,
                          color: AppColors.primary),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m.nama,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15)),
                          const SizedBox(height: 4),
                          Text(rupiah(m.harga),
                              style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Switch(
                          value: m.tersedia,
                          activeColor: Colors.white,
                          activeTrackColor: AppColors.primary,
                          onChanged: (_) => context
                              .read<TenantState>()
                              .toggleStok(m.id),
                        ),
                        Text(
                          m.tersedia ? 'Ada' : 'Habis',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: m.tersedia
                                ? AppColors.primary
                                : AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}