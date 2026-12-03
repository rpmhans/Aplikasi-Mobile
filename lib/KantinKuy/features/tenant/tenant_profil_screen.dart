import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/session_state.dart';
import '../../core/app_theme.dart';
import '../../core/tenant_state.dart';

class TenantProfilScreen extends StatelessWidget {
  const TenantProfilScreen({super.key});

  Future<void> _keluar(BuildContext context) async {
    final session = context.read<SessionState>();
    final ya = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ya == true) session.keluar();
  }

  Widget _menu(String teks, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        title: Text(teks),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<TenantState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.tint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.storefront),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.namaStan,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  const Text('pemilik@email.com',
                      style: TextStyle(fontSize: 12, color: AppColors.muted)),
                  const SizedBox(height: 2),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.tint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text('Pemilik Kantin',
                        style: TextStyle(fontSize: 10)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          _menu('Jam operasional', () => context.push('/tenant/jam')),
          _menu('Edit profil stan', () => context.push('/tenant/profil/edit')),
          _menu(
              'Bantuan',
                  () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Bantuan segera dibuat')))),
          _menu('Keluar', () => _keluar(context)),
        ],
      ),
    );
  }
}