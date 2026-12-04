import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/app_theme.dart';
import '../../core/session_state.dart';
import '../../core/supabase_config.dart';

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _email = TextEditingController();
  final _sandi = TextEditingController();
  bool _sembunyikan = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _sandi.dispose();
    super.dispose();
  }

  void _gagal(String pesan) {
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = pesan;
    });
  }

  Future<void> _masuk() async {
    final email = _email.text.trim();
    final sandi = _sandi.text;
    if (email.isEmpty || sandi.isEmpty) {
      setState(() => _error = 'Email dan kata sandi wajib diisi');
      return;
    }

    final session = context.read<SessionState>();
    setState(() {
      _loading = true;
      _error = null;
    });

    final db = SupabaseConfig.client;
    try {
      final res =
      await db.auth.signInWithPassword(email: email, password: sandi);
      final profil = await db
          .from('users')
          .select('role')
          .eq('id_user', res.user!.id)
          .single();

      // Hanya admin yang boleh lewat pintu ini
      if (profil['role'] != 'admin') {
        await db.auth.signOut();
        _gagal('Akun ini bukan admin');
        return;
      }

      // Baca ulang role dari database; router otomatis memindahkan ke /admin
      final err = await session.muatUlang();
      if (err != null) _gagal(err);
    } on AuthException catch (e) {
      _gagal(e.message);
    } catch (_) {
      _gagal('Gagal masuk. Coba lagi');
    }
  }

  Widget _form() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Masuk sebagai Admin',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        const Text('Gunakan akun administrator KantinKuy',
            style: TextStyle(color: AppColors.muted)),
        const SizedBox(height: 28),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            hintText: 'Email',
            prefixIcon: Icon(Icons.email_outlined),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _sandi,
          obscureText: _sembunyikan,
          onSubmitted: (_) => _loading ? null : _masuk(),
          decoration: InputDecoration(
            hintText: 'Kata sandi',
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              icon: Icon(
                  _sembunyikan ? Icons.visibility_off : Icons.visibility),
              onPressed: () => setState(() => _sembunyikan = !_sembunyikan),
            ),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!,
              style: const TextStyle(color: AppColors.danger, fontSize: 13)),
        ],
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: _loading ? null : _masuk,
            child: Text(_loading ? 'Memproses...' : 'Masuk'),
          ),
        ),
        const SizedBox(height: 16),
        const Text('Halaman ini khusus administrator.',
            style: TextStyle(fontSize: 12, color: AppColors.muted)),
      ],
    );
  }

  Widget _panelMerek() {
    Widget poin(IconData ikon, String teks) => Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        children: [
          Icon(ikon, color: Colors.white, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(teks,
                style: const TextStyle(color: Colors.white, fontSize: 15)),
          ),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.all(56),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, Color(0xFFFF8A9B)],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.storefront, color: Colors.white, size: 44),
          ),
          const SizedBox(height: 24),
          const Text('KantinKuy Admin',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 38,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          const Text('Pusat pengelolaan akun tenant dan kurir',
              style: TextStyle(color: Colors.white, fontSize: 17)),
          const SizedBox(height: 28),
          poin(Icons.fact_check_outlined, 'Periksa pendaftaran tenant dan kurir'),
          poin(Icons.touch_app_outlined, 'Setujui atau tolak dengan satu klik'),
          poin(Icons.shield_outlined, 'Akses khusus administrator'),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lebar = MediaQuery.sizeOf(context).width >= 900;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: lebar
          ? Row(
        children: [
          Expanded(flex: 5, child: _panelMerek()),
          Expanded(
            flex: 4,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: _form(),
                ),
              ),
            ),
          ),
        ],
      )
          : SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.storefront,
                      size: 48, color: AppColors.primary),
                  const SizedBox(height: 24),
                  _form(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}