import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/admin_state.dart';
import '../../core/app_theme.dart';
import '../../core/session_state.dart';
import '../../core/supabase_config.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  String _role = 'tenant';
  final Set<String> _sibuk = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AdminState>().muat();
    });
  }

  void _info(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  Future<void> _keluar() async {
    await context.read<SessionState>().keluar();
  }

  Future<void> _kirimKode(AkunVerifikasi a) async {
    setState(() => _sibuk.add(a.id));
    final err = await context.read<AdminState>().setujui(a.id);
    if (!mounted) return;
    setState(() => _sibuk.remove(a.id));
    _info(err ?? 'Akun ${a.nama} disetujui');
  }

  Future<void> _tolak(AkunVerifikasi a) async {
    final c = TextEditingController();
    final alasan = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text('Tolak ${a.nama}?'),
          content: TextField(
            controller: c,
            maxLines: 2,
            onChanged: (_) => setD(() {}),
            decoration:
            const InputDecoration(hintText: 'Alasan penolakan (wajib)'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(90, 40)),
              onPressed: c.text.trim().isEmpty
                  ? null
                  : () => Navigator.pop(ctx, c.text.trim()),
              child: const Text('Tolak'),
            ),
          ],
        ),
      ),
    );
    if (alasan == null || !mounted) return;
    setState(() => _sibuk.add(a.id));
    final err = await context.read<AdminState>().tolak(a.id, alasan);
    if (!mounted) return;
    setState(() => _sibuk.remove(a.id));
    if (err != null) _info(err);
  }

  (String, Color) _tampilStatus(String s) => switch (s) {
    'approved' => ('Kode terkirim', Colors.blue.shade700),
    'verified' => ('Terverifikasi', AppColors.accent),
    'rejected' => ('Ditolak', AppColors.danger),
    _ => ('Menunggu', Colors.orange.shade800),
  };

  String _tgl(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Widget _kartu(AkunVerifikasi a) {
    final sibuk = _sibuk.contains(a.id);
    final (label, warna) = _tampilStatus(a.status);

    final tombol = <Widget>[
      if (a.status == 'pending')
        OutlinedButton(
          onPressed: sibuk ? null : () => _tolak(a),
          child: const Text('Tolak'),
        ),
      if (a.status == 'pending' || a.status == 'rejected')
        ElevatedButton(
          style: ElevatedButton.styleFrom(minimumSize: const Size(150, 40)),
          onPressed: sibuk ? null : () => _kirimKode(a),
          child: Text(sibuk ? 'Memproses...' : 'Setujui'),
        ),
      if (a.status == 'approved')
        OutlinedButton(
          onPressed: sibuk ? null : () => _kirimKode(a),
          child: Text(sibuk ? 'Mengirim...' : 'Kirim ulang kode'),
        ),
    ];

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.placeholder,
                  child: Icon(
                    a.role == 'tenant'
                        ? Icons.storefront
                        : Icons.delivery_dining,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a.nama,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text(a.email, style: const TextStyle(fontSize: 12)),
                      if (a.noHp.isNotEmpty)
                        Text(a.noHp,
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.muted)),
                      Text('Daftar ${_tgl(a.dibuat)}',
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.muted)),
                      if (a.status == 'rejected' && a.alasan.isNotEmpty)
                        Text('Alasan: ${a.alasan}',
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.danger)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: warna.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(label,
                      style: TextStyle(
                          color: warna,
                          fontSize: 12,
                          fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            if (tombol.isNotEmpty) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(spacing: 8, runSpacing: 8, children: tombol),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _isi(AdminState s, List<AkunVerifikasi> daftar) {
    if (s.memuat && s.akun.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (s.error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(s.error!),
            TextButton(onPressed: s.muat, child: const Text('Coba lagi')),
          ],
        ),
      );
    }
    if (daftar.isEmpty) return const Center(child: Text('Belum ada akun'));

    return ListView.separated(
      itemCount: daftar.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) => _kartu(daftar[i]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AdminState>();
    final daftar = s.byRole(_role);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verifikasi akun'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: s.memuat ? null : s.muat,
            icon: const Icon(Icons.refresh),
          ),
          TextButton(
            onPressed: _keluar,
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            child: const Text('Keluar'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(
                        value: 'tenant',
                        label: Text('Stan · ${s.menungguByRole('tenant')}')),
                    ButtonSegment(
                        value: 'courier',
                        label: Text('Kurir · ${s.menungguByRole('courier')}')),
                  ],
                  selected: {_role},
                  onSelectionChanged: (v) => setState(() => _role = v.first),
                ),
                const SizedBox(height: 16),
                Expanded(child: _isi(s, daftar)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}