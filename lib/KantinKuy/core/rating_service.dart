import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_config.dart';

/// Rating pesanan (tabel `reviews`). Satu pesanan hanya boleh dinilai sekali.
class RatingService {
  static SupabaseClient get _db => SupabaseConfig.client;

  /// Rating yang sudah diberikan untuk pesanan ini, atau null kalau belum.
  static Future<int?> ratingUntuk(String idOrder) async {
    try {
      final rows = await _db
          .from('reviews')
          .select('rating_tenant')
          .eq('id_order', idOrder)
          .limit(1);
      if (rows.isEmpty) return null;
      return (rows.first['rating_tenant'] as num?)?.toInt();
    } catch (e) {
      debugPrint('RATING: gagal membaca: $e');
      return null;
    }
  }

  /// Mengirim rating. Mengembalikan pesan kesalahan, atau null kalau berhasil.
  static Future<String?> kirim({
    required String idOrder,
    required String idCanteen, // tidak disimpan, stan dilacak lewat id_order
    required int rating,
    List<String> tags = const [],
    String komentar = '',
  }) async {
    try {
      if (_db.auth.currentUser == null) {
        return 'Sesi habis, silakan masuk lagi.';
      }
      // Tabel belum punya kolom tags, jadi disatukan dengan komentar
      final teks = [...tags, komentar.trim()]
          .where((s) => s.isNotEmpty)
          .join(' - ');
      await _db.from('reviews').insert({
        'id_order': idOrder,
        'rating_tenant': rating,
        'komentar': teks.isEmpty ? null : teks,
      });
      return null;
    } on PostgrestException catch (e) {
      debugPrint('RATING: gagal mengirim: ${e.message}');
      if (e.code == '23505') return 'Pesanan ini sudah kamu beri rating.';
      return 'Rating belum bisa dikirim: ${e.message}';
    } catch (e) {
      debugPrint('RATING: gagal mengirim: $e');
      return 'Rating belum bisa dikirim. Coba lagi.';
    }
  }
}