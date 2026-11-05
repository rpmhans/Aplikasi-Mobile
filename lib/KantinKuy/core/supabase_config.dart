import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  // Dipanggil sekali saat aplikasi pertama dibuka
  static Future<void> init() async {
    // 1. Baca isi file .env
    await dotenv.load(fileName: '.env');

    // 2. Nyalakan koneksi ke Supabase memakai isi .env
    await Supabase.initialize(
      url: dotenv.env['SUPABASE_URL']!,
      anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
    );
  }

  // Jalan pintas supaya layar lain mudah memanggil Supabase
  static SupabaseClient get client => Supabase.instance.client;
}