import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_theme.dart';
import '../../core/session_state.dart';
import '../../core/supabase_config.dart';
import '../../core/tenant_state.dart';

class ProfilScreen extends StatefulWidget {
  /// 'buyer' (default), 'tenant', atau 'courier'
  final String peran;
  const ProfilScreen({super.key, this.peran = 'buyer'});

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  String _nama = '';
  String _email = '';
  String _noHp = '';
  String _fotoUrl = '';
  Map<String, dynamic>? _stan; // khusus tenant
  bool _mengunggah = false;
  bool _memuat = true;

  SupabaseClient get _db => SupabaseConfig.client;

  @override
  void initState() {
    super.initState();
    _muatData();
  }

  // Membaca nama, email, dan no. HP langsung dari Supabase.
  // Kalau gagal (kolom beda nama / diblokir RLS), tampilkan "-" saja.
  Future<void> _muatData() async {
    _email = _db.auth.currentUser?.email ?? '';
    _fotoUrl =
        (_db.auth.currentUser?.userMetadata?['avatar_url'] as String?) ?? '';
    try {
      final uid = _db.auth.currentUser?.id;
      if (uid != null) {
        final data = await _db
            .from('users')
            .select('nama, no_hp')
            .eq('id_user', uid)
            .single();
        _nama = (data['nama'] as String?) ?? '';
        _noHp = (data['no_hp'] as String?) ?? '';
      }
    } catch (e) {
      debugPrint('PROFIL: gagal baca data: $e');
    }

    if (widget.peran == 'tenant') {
      try {
        final uid = _db.auth.currentUser?.id;
        if (uid != null) {
          final rows = await _db
              .from('canteens')
              .select('nama, is_open, jam_buka, jam_tutup, status_verifikasi')
              .eq('id_owner', uid)
              .limit(1);
          if (rows.isNotEmpty) _stan = Map<String, dynamic>.from(rows.first);
        }
      } catch (e) {
        debugPrint('PROFIL: gagal baca stan: $e');
      }
    }

    if (mounted) setState(() => _memuat = false);
  }

  String get _labelPeran => switch (widget.peran) {
    'tenant' => 'Tenant',
    'courier' => 'Kurir',
    _ => 'Pembeli',
  };

  String _rapikan(String? v) {
    if (v == null || v.isEmpty) return '-';
    final t = v.replaceAll('_', ' ');
    return t[0].toUpperCase() + t.substring(1);
  }

  void _info(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  // ---------- Aksi ----------

  Future<void> _pilihFoto() async {
    final aksi = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined,
                  color: AppColors.primary),
              title: const Text('Pilih dari galeri'),
              onTap: () => Navigator.pop(ctx, 'galeri'),
            ),
            ListTile(
              leading:
              const Icon(Icons.camera_alt_outlined, color: AppColors.primary),
              title: const Text('Ambil foto'),
              onTap: () => Navigator.pop(ctx, 'kamera'),
            ),
            if (_fotoUrl.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.delete_outline,
                    color: AppColors.danger),
                title: const Text('Hapus foto',
                    style: TextStyle(color: AppColors.danger)),
                onTap: () => Navigator.pop(ctx, 'hapus'),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (aksi == null) return;
    if (aksi == 'hapus') {
      await _hapusFoto();
    } else {
      await _unggahFoto(
          aksi == 'kamera' ? ImageSource.camera : ImageSource.gallery);
    }
  }

  Future<void> _unggahFoto(ImageSource sumber) async {
    try {
      final gambar = await ImagePicker().pickImage(
        source: sumber,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 80,
      );
      if (gambar == null) return; // dibatalkan

      final uid = _db.auth.currentUser?.id;
      if (uid == null) return;
      setState(() => _mengunggah = true);

      final bytes = await gambar.readAsBytes();
      final tipe =
      gambar.path.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';
      final path = '$uid/avatar';

      await _db.storage.from('avatars').uploadBinary(
        path,
        bytes,
        fileOptions: FileOptions(upsert: true, contentType: tipe),
      );

      // ?v=... supaya gambar lama tidak tertahan di cache
      final url = '${_db.storage.from('avatars').getPublicUrl(path)}'
          '?v=${DateTime.now().millisecondsSinceEpoch}';
      await _db.auth.updateUser(UserAttributes(data: {'avatar_url': url}));

      _fotoUrl = url;
      if (mounted) _info('Foto profil diperbarui');
    } catch (e) {
      if (mounted) _info('Gagal mengunggah foto: $e');
    } finally {
      if (mounted) setState(() => _mengunggah = false);
    }
  }

  Future<void> _hapusFoto() async {
    try {
      final uid = _db.auth.currentUser?.id;
      if (uid == null) return;
      setState(() => _mengunggah = true);
      await _db.storage.from('avatars').remove(['$uid/avatar']);
      await _db.auth.updateUser(UserAttributes(data: {'avatar_url': ''}));
      _fotoUrl = '';
      if (mounted) _info('Foto profil dihapus');
    } catch (e) {
      if (mounted) _info('Gagal menghapus foto: $e');
    } finally {
      if (mounted) setState(() => _mengunggah = false);
    }
  }

  Future<void> _editProfil() async {
    final session = context.read<SessionState>();
    final hasil = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _EditProfilSheet(nama: _nama, noHp: _noHp),
    );
    if (hasil == null) return;

    try {
      final uid = _db.auth.currentUser?.id;
      if (uid == null) return;
      await _db
          .from('users')
          .update({'nama': hasil['nama'], 'no_hp': hasil['no_hp']}).eq(
          'id_user', uid);
      _nama = hasil['nama'] ?? '';
      _noHp = hasil['no_hp'] ?? '';
      await session.muatUlang();
      if (mounted) {
        setState(() {});
        _info('Profil diperbarui');
      }
    } catch (e) {
      // Biasanya karena kebijakan UPDATE di tabel users belum ada (RLS)
      if (mounted) _info('Gagal menyimpan: $e');
    }
  }

  Future<void> _ubahSandi() async {
    final sandiBaru = await showDialog<String>(
      context: context,
      builder: (_) => const _SandiDialog(),
    );
    if (sandiBaru == null) return;
    try {
      await _db.auth.updateUser(UserAttributes(password: sandiBaru));
      if (mounted) _info('Kata sandi berhasil diubah');
    } on AuthException catch (e) {
      if (mounted) _info(e.message);
    } catch (e) {
      if (mounted) _info('Terjadi kesalahan: $e');
    }
  }

  Future<void> _keluar() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu harus masuk lagi untuk memesan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (yakin == true && mounted) {
      await context.read<SessionState>().keluar();
    }
  }

  void _bantuan() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bantuan'),
        content: Text(
          switch (widget.peran) {
            'tenant' => 'Pesanan masuk tidak muncul atau menu bermasalah? '
                'Pastikan stanmu sudah terverifikasi. Untuk kendala lain, '
                'hubungi admin KantinKuy.',
            'courier' => 'Job tidak muncul? Pastikan akunmu sudah '
                'terverifikasi. Untuk kendala lain, hubungi admin '
                'KantinKuy.',
            _ => 'Pesanan bermasalah? Buka tab Pesanan, pilih pesanannya, '
                'lalu hubungi tenant atau kurir. Untuk kendala akun, '
                'hubungi admin KantinKuy.',
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  // ---------- Tampilan ----------

  @override
  Widget build(BuildContext context) {
    // Khusus tenant: status stan ikut berubah langsung (bukan baca sekali)
    final tenant =
    widget.peran == 'tenant' ? context.watch<TenantState>() : null;
    final s = context.watch<SessionState>();
    final inisial = _nama.trim().isNotEmpty ? _nama.trim()[0].toUpperCase() : '?';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Kartu identitas
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppColors.gradient,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                GestureDetector(
                  onTap: _mengunggah ? null : _pilihFoto,
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: Colors.white,
                        backgroundImage:
                        _fotoUrl.isNotEmpty ? NetworkImage(_fotoUrl) : null,
                        onBackgroundImageError:
                        _fotoUrl.isNotEmpty ? (_, __) {} : null,
                        child: _mengunggah
                            ? const SizedBox(
                          width: 26,
                          height: 26,
                          child:
                          CircularProgressIndicator(strokeWidth: 3),
                        )
                            : (_fotoUrl.isEmpty
                            ? Text(
                          inisial,
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        )
                            : null),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(Icons.camera_alt,
                              size: 14, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _nama.isEmpty ? 'Pengguna' : _nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _labelPeran,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              s.isVerified
                                  ? Icons.verified_rounded
                                  : Icons.info_outline_rounded,
                              size: 14,
                              color: s.isVerified
                                  ? AppColors.accent
                                  : AppColors.muted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              s.isVerified
                                  ? 'Akun terverifikasi'
                                  : 'Belum terverifikasi',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: s.isVerified
                                    ? AppColors.accent
                                    : AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Informasi akun
          const _JudulBagian('Informasi akun'),
          _Kartu(children: [
            _BarisInfo(
                ikon: Icons.person_outline,
                label: 'Nama',
                nilai: _nama.isEmpty ? '-' : _nama),
            const _Garis(),
            _BarisInfo(
                ikon: Icons.phone_outlined,
                label: 'No. HP',
                nilai: _memuat ? 'Memuat...' : (_noHp.isEmpty ? '-' : _noHp)),
            const _Garis(),
            _BarisInfo(
                ikon: Icons.mail_outline,
                label: 'Email',
                nilai: _email.isEmpty ? '-' : _email),
          ]),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _editProfil,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit profil'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                minimumSize: const Size.fromHeight(48),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Bagian khusus tenant
          if (widget.peran == 'tenant') ...[
            const _JudulBagian('Informasi stan'),
            _Kartu(children: [
              _BarisInfo(
                  ikon: Icons.storefront_outlined,
                  label: 'Nama stan',
                  nilai: _memuat
                      ? 'Memuat...'
                      : ((_stan?['nama'] as String?) ?? '-')),
              const _Garis(),
              // Jam operasional: ketuk untuk mengubah jadwal
              ListTile(
                leading:
                const Icon(Icons.schedule, color: AppColors.primary),
                title: const Text('Jam operasional',
                    style:
                    TextStyle(fontSize: 12, color: AppColors.muted)),
                subtitle: Text(
                    tenant == null
                        ? '-'
                        : 'Hari ini ${tenant.jadwal[DateTime.now().weekday - 1].ringkas}',
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text)),
                trailing: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Ubah',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary)),
                    Icon(Icons.chevron_right, color: AppColors.muted),
                  ],
                ),
                onTap: () => context.push('/tenant/jam'),
              ),
              const _Garis(),
              // Sakelar cepat buka / tutup
              SwitchListTile(
                secondary: const Icon(Icons.door_front_door_outlined,
                    color: AppColors.primary),
                title: const Text('Terima pesanan',
                    style:
                    TextStyle(fontSize: 12, color: AppColors.muted)),
                subtitle: Text(
                    tenant == null
                        ? '-'
                        : tenant.bukaSekarang
                        ? 'Buka sekarang'
                        : (tenant.buka
                        ? 'Tutup (di luar jadwal)'
                        : 'Tutup (ditutup manual)'),
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text)),
                value: tenant?.buka ?? false,
                onChanged: tenant == null
                    ? null
                    : (v) async {
                  final err =
                  await context.read<TenantState>().setBuka(v);
                  if (!mounted || err == null) return;
                  _info(err);
                },
              ),
              const _Garis(),
              _BarisInfo(
                  ikon: Icons.verified_outlined,
                  label: 'Verifikasi stan',
                  nilai: _rapikan(_stan?['status_verifikasi'] as String?)),
            ]),
            const SizedBox(height: 20),
          ],

          // Bagian khusus kurir
          if (widget.peran == 'courier') ...[
            const _JudulBagian('Status kurir'),
            _Kartu(children: [
              _BarisInfo(
                  ikon: Icons.two_wheeler_outlined,
                  label: 'Status akun',
                  nilai: s.isVerified
                      ? 'Terverifikasi, siap menerima job'
                      : 'Menunggu verifikasi admin'),
            ]),
            const SizedBox(height: 20),
          ],

          // Pengaturan
          const _JudulBagian('Pengaturan'),
          _Kartu(children: [
            if (widget.peran == 'courier') ...[
              _BarisMenu(
                ikon: Icons.history,
                teks: 'Riwayat job',
                onTap: () => context.push('/courier/riwayat'),
              ),
              const _Garis(),
            ],
            _BarisMenu(
              ikon: Icons.lock_outline,
              teks: 'Ubah kata sandi',
              onTap: _ubahSandi,
            ),
            const _Garis(),
            _BarisMenu(
              ikon: Icons.help_outline,
              teks: 'Bantuan',
              onTap: _bantuan,
            ),
            const _Garis(),
            _BarisMenu(
              ikon: Icons.info_outline,
              teks: 'Tentang KantinKuy',
              onTap: () => showAboutDialog(
                context: context,
                applicationName: 'KantinKuy Express',
                applicationVersion: '1.0.0',
                children: const [
                  Text('Pesan makanan kantin kampus, diantar ke gedungmu.'),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 20),

          OutlinedButton.icon(
            onPressed: _keluar,
            icon: const Icon(Icons.logout, color: AppColors.danger),
            label: const Text('Keluar',
                style: TextStyle(color: AppColors.danger)),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              side: const BorderSide(color: AppColors.danger),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

// ======================== Widget kecil ========================

class _JudulBagian extends StatelessWidget {
  final String teks;
  const _JudulBagian(this.teks);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 8),
    child: Text(
      teks,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AppColors.muted,
      ),
    ),
  );
}

class _Kartu extends StatelessWidget {
  final List<Widget> children;
  const _Kartu({required this.children});

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(children: children),
  );
}

class _Garis extends StatelessWidget {
  const _Garis();

  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, indent: 56, color: AppColors.placeholder);
}

class _BarisInfo extends StatelessWidget {
  final IconData ikon;
  final String label;
  final String nilai;
  const _BarisInfo(
      {required this.ikon, required this.label, required this.nilai});

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(ikon, color: AppColors.primary),
    title: Text(label,
        style: const TextStyle(fontSize: 12, color: AppColors.muted)),
    subtitle: Text(nilai,
        style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.text)),
  );
}

class _BarisMenu extends StatelessWidget {
  final IconData ikon;
  final String teks;
  final VoidCallback onTap;
  const _BarisMenu(
      {required this.ikon, required this.teks, required this.onTap});

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(ikon, color: AppColors.primary),
    title: Text(teks, style: const TextStyle(color: AppColors.text)),
    trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
    onTap: onTap,
  );
}

// ======================== Sheet edit profil ========================

class _EditProfilSheet extends StatefulWidget {
  final String nama;
  final String noHp;
  const _EditProfilSheet({required this.nama, required this.noHp});

  @override
  State<_EditProfilSheet> createState() => _EditProfilSheetState();
}

class _EditProfilSheetState extends State<_EditProfilSheet> {
  late final _namaC = TextEditingController(text: widget.nama);
  late final _hpC = TextEditingController(text: widget.noHp);
  String? _error;

  @override
  void dispose() {
    _namaC.dispose();
    _hpC.dispose();
    super.dispose();
  }

  void _simpan() {
    final nama = _namaC.text.trim();
    final hp = _hpC.text.trim();
    if (nama.isEmpty) {
      setState(() => _error = 'Nama tidak boleh kosong');
      return;
    }
    if (hp.isNotEmpty && !RegExp(r'^[0-9+]{9,15}$').hasMatch(hp)) {
      setState(() => _error = 'Nomor HP tidak valid');
      return;
    }
    Navigator.pop(context, {'nama': nama, 'no_hp': hp});
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Edit profil',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          TextField(
            controller: _namaC,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Nama'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _hpC,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'No. HP'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: AppColors.danger)),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _simpan,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                minimumSize: const Size.fromHeight(48),
              ),
              child: const Text('Simpan'),
            ),
          ),
        ],
      ),
    );
  }
}

// ======================== Dialog ubah sandi ========================

class _SandiDialog extends StatefulWidget {
  const _SandiDialog();

  @override
  State<_SandiDialog> createState() => _SandiDialogState();
}

class _SandiDialogState extends State<_SandiDialog> {
  final _baruC = TextEditingController();
  final _ulangC = TextEditingController();
  bool _lihat = false;
  String? _error;

  @override
  void dispose() {
    _baruC.dispose();
    _ulangC.dispose();
    super.dispose();
  }

  void _simpan() {
    if (_baruC.text.length < 6) {
      setState(() => _error = 'Minimal 6 karakter');
    } else if (_baruC.text != _ulangC.text) {
      setState(() => _error = 'Kata sandi tidak sama');
    } else {
      Navigator.pop(context, _baruC.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ubah kata sandi'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _baruC,
            obscureText: !_lihat,
            decoration: InputDecoration(
              labelText: 'Kata sandi baru',
              suffixIcon: IconButton(
                icon: Icon(_lihat ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setState(() => _lihat = !_lihat),
              ),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _ulangC,
            obscureText: !_lihat,
            decoration:
            const InputDecoration(labelText: 'Ulangi kata sandi baru'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: AppColors.danger)),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        TextButton(onPressed: _simpan, child: const Text('Simpan')),
      ],
    );
  }
}