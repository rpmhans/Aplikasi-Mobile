import 'package:flutter/foundation.dart';

class SessionState extends ChangeNotifier {
  // null artinya belum login
  String? role;
  bool isVerified = false;

  bool get isLoggedIn => role != null;

  // Sementara dipanggil manual. Nanti diisi dari Supabase.
  void masuk({required String role, required bool isVerified}) {
    this.role = role;
    this.isVerified = isVerified;
    notifyListeners();
  }

  void keluar() {
    role = null;
    isVerified = false;
    notifyListeners();
  }
}