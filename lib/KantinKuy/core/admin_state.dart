import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_config.dart';

class AkunVerifikasi {
  final String id;
  final String nama;
  final String email;
  final String noHp;
  final String role; // 'tenant' atau 'courier'
  final String status; // pending, approved, verified, rejected
  final String alasan;
  final DateTime dibuat;

  const AkunVerifikasi({
    required this.id,
    required this.nama,
    required this.email,
    required this.noHp,
    required this.role,
    required this.status,
    required this.alasan,
    required this.dibuat,
  });

  factory AkunVerifikasi.dariJson(Map<String, dynamic> j) => AkunVerifikasi(
    id: j['id'] as String,
    nama: (j['nama'] ?? '') as String,
    email: (j['email'] ?? '') as String,
    noHp: (j['no_hp'] ?? '') as String,
    role: (j['role'] as String) == 'kurir' ? 'courier' : j['role'] as String,
    status: (j['verif_status'] ?? 'pending') as String,
    alasan: (j['verif_alasan'] ?? '') as String,
    dibuat: DateTime.parse(j['dibuat'] as String).toLocal(),
  );
}

class AdminState extends ChangeNotifier {
  SupabaseClient get _db => SupabaseConfig.client;

  bool memuat = false;
  String? error;
  List<AkunVerifikasi> akun = [];

  List<AkunVerifikasi> byRole(String role) =>
      akun.where((a) => a.role == role).toList();

  int menungguByRole(String role) =>
      akun.where((a) => a.role == role && a.status == 'pending').length;

  Future<void> muat() async {
    memuat = true;
    error = null;
    notifyListeners();
    try {
      final data = await _db.rpc('daftar_akun_verifikasi') as List;
      akun = data
          .map((e) => AkunVerifikasi.dariJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      error = 'Gagal memuat daftar akun: $e';
    }
    memuat = false;
    notifyListeners();
  }

  // Setujui + kirim kode ke email. Juga dipakai untuk "Kirim ulang kode".
  // Mengembalikan teks error, atau null jika berhasil.
  Future<String?> setujui(String id) async {
    try {
      await _db.rpc('setujui_akun', params: {'p_user': id});
      await muat();
      return null;
    } on PostgrestException catch (e) {
      return e.message;
    } catch (_) {
      return 'Gagal menghubungi server';
    }
  }

  Future<String?> tolak(String id, String alasan) async {
    try {
      await _db.rpc('tolak_akun', params: {'p_user': id, 'p_alasan': alasan});
      await muat();
      return null;
    } on PostgrestException catch (e) {
      return e.message;
    } catch (_) {
      return 'Gagal menghubungi server';
    }
  }
}