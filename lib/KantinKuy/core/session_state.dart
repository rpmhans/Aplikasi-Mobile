import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_config.dart';

class SessionState extends ChangeNotifier {
  String? role;
  bool isVerified = false;

  bool get isLoggedIn => role != null;
  SupabaseClient get _db => SupabaseConfig.client;

  // Dipanggil saat aplikasi dibuka: pulihkan sesi lama
  Future<void> pulihkanSesi() async {
    if (_db.auth.currentSession != null) {
      await muatUlang();
    }
  }

  // Mengembalikan null jika berhasil, atau teks error
  Future<String?> masuk(String email, String password) async {
    try {
      await _db.auth.signInWithPassword(email: email, password: password);
      return await muatUlang();
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return 'Terjadi kesalahan: $e';
    }
  }

  Future<String?> daftar({
    required String nama,
    required String email,
    required String noHp,
    required String password,
    required String peran,
  }) async {
    try {
      final res = await _db.auth.signUp(
        email: email,
        password: password,
        data: {'nama': nama, 'no_hp': noHp, 'role': peran},
      );
      if (res.session == null) {
        return 'Akun dibuat. Cek email untuk konfirmasi, lalu masuk.';
      }
      return await muatUlang();
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return 'Terjadi kesalahan: $e';
    }
  }

  // Baca role dan status verifikasi dari tabel users.
  // Mengembalikan null jika berhasil, atau teks error.
  Future<String?> muatUlang() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return 'Sesi tidak ditemukan';
    try {
      final data = await _db
          .from('users')
          .select('role, is_verified')
          .eq('id_user', uid)
          .single();
      final roleDb = data['role'] as String;
      role = switch (roleDb) {
        'pembeli' => 'buyer',
        'kurir' => 'courier',
        _ => roleDb, // tenant, admin
      };
      isVerified = data['is_verified'] as bool;
      notifyListeners(); // router otomatis memindahkan layar
      return null;
    } catch (e) {
      return 'Data pengguna belum ada di tabel users: $e';
    }
  }

  Future<void> keluar() async {
    await _db.auth.signOut();
    role = null;
    isVerified = false;
    notifyListeners();
  }
}