import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'KantinKuy/core/app_theme.dart';
import 'KantinKuy/core/session_state.dart';
import 'KantinKuy/core/admin_state.dart';
import 'KantinKuy/core/supabase_config.dart';
import 'KantinKuy/features/admin/admin_dashboard_screen.dart';

// Entrypoint khusus untuk membuka admin dashboard (lokal saja, jangan di-commit).
// Punya layar login sendiri, jadi bisa dijalankan di Chrome maupun emulator.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseConfig.init();

  final session = SessionState();
  await session.pulihkanSesi();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: session),
        ChangeNotifierProvider(create: (_) => AdminState()),
      ],
      child: const KantinKuyAdminApp(),
    ),
  );
}

class KantinKuyAdminApp extends StatelessWidget {
  const KantinKuyAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const _GerbangAdmin(),
    );
  }
}

/// Belum login -> layar login. Login tapi bukan admin -> pesan.
/// Login sebagai admin -> dashboard.
class _GerbangAdmin extends StatelessWidget {
  const _GerbangAdmin();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SessionState>();
    if (!s.isLoggedIn) return const _LoginAdmin();
    if (s.role != 'admin') return _BukanAdmin(role: '${s.role}');
    return const AdminDashboardScreen();
  }
}

class _LoginAdmin extends StatefulWidget {
  const _LoginAdmin();

  @override
  State<_LoginAdmin> createState() => _LoginAdminState();
}

class _LoginAdminState extends State<_LoginAdmin> {
  final _email = TextEditingController();
  final _sandi = TextEditingController();
  bool _lihat = false;
  bool _memproses = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _sandi.dispose();
    super.dispose();
  }

  Future<void> _masuk() async {
    setState(() {
      _memproses = true;
      _error = null;
    });
    final err = await context
        .read<SessionState>()
        .masuk(_email.text.trim(), _sandi.text);
    if (!mounted) return;
    // Kalau berhasil, _GerbangAdmin otomatis menampilkan dashboard
    setState(() {
      _memproses = false;
      _error = err;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('KantinKuy Admin',
                      style:
                      TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  const Text('Masuk dengan akun admin',
                      style: TextStyle(color: AppColors.muted)),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(hintText: 'Email'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _sandi,
                    obscureText: !_lihat,
                    onSubmitted: (_) => _memproses ? null : _masuk(),
                    decoration: InputDecoration(
                      hintText: 'Kata sandi',
                      suffixIcon: IconButton(
                        icon: Icon(
                            _lihat ? Icons.visibility_off : Icons.visibility),
                        onPressed: () => setState(() => _lihat = !_lihat),
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(_error!,
                        style: const TextStyle(color: AppColors.danger)),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _memproses ? null : _masuk,
                      child: _memproses
                          ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                          : const Text('Masuk'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BukanAdmin extends StatelessWidget {
  final String role;
  const _BukanAdmin({required this.role});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline,
                  size: 56, color: AppColors.primary),
              const SizedBox(height: 12),
              Text('Akun ini berperan "$role", bukan admin.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => context.read<SessionState>().keluar(),
                child: const Text('Keluar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}