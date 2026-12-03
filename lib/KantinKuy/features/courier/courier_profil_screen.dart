import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/courier_state.dart';
import '../../core/session_state.dart';

class CourierProfilScreen extends StatelessWidget {
  const CourierProfilScreen({super.key});

  Future<void> _keluar(BuildContext context) async {
    final session = context.read<SessionState>();
    final ya = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Keluar dari akun?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal',
                style: TextStyle(color: AppColors.primary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (ya == true) session.keluar();
  }

  Widget _menu(IconData ikon, String teks, VoidCallback onTap,
      {bool bahaya = false}) {
    final warna = bahaya ? AppColors.danger : AppColors.primary;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowSoft,
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: ListTile(
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          contentPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: bahaya ? AppColors.background : AppColors.primarySoft,
            ),
            child: Icon(ikon, size: 20, color: warna),
          ),
          title: Text(
            teks,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: bahaya ? AppColors.danger : AppColors.text,
            ),
          ),
          trailing: Icon(Icons.chevron_right,
              color: bahaya ? AppColors.danger : AppColors.muted),
          onTap: onTap,
        ),
      ),
    );
  }

  Widget _header(BuildContext context, CourierState c) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
          20, MediaQuery.of(context).padding.top + 16, 20, 26),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person,
                size: 34, color: AppColors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  c.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 6),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Kurir · Terverifikasi',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<CourierState>();
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          _header(context, c),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _menu(Icons.history, 'Riwayat job',
                        () => context.push('/courier/riwayat')),
                _menu(Icons.edit_outlined, 'Edit profil',
                        () => context.push('/courier/profil/edit')),
                _menu(
                  Icons.help_outline,
                  'Bantuan',
                      () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Bantuan segera dibuat'))),
                ),
                _menu(Icons.logout, 'Keluar', () => _keluar(context),
                    bahaya: true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}