import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_config.dart';

/// Rating pesanan (tabel `reviews` + `order_details.rating_menu`).
/// Satu pesanan hanya boleh dinilai sekali.
class RatingService {
  static SupabaseClient get _db => SupabaseConfig.client;

  /// Rating stan yang sudah diberikan untuk pesanan ini, atau null kalau belum.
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

  /// Mengirim rating lewat fungsi database `beri_rating`.
  /// [rating] = rating untuk stan. [ratingMenu] = {idMenu: 1..5}.
  /// Mengembalikan pesan kesalahan, atau null kalau berhasil.
  static Future<String?> kirim({
    required String idOrder,
    String? idCanteen, // tidak dipakai lagi, stan dilacak lewat pesanan
    required int rating,
    Map<String, int> ratingMenu = const {},
    int? ratingKurir,
    List<String> tags = const [],
    String komentar = '',
  }) async {
    try {
      if (_db.auth.currentUser == null) {
        return 'Sesi habis, silakan masuk lagi.';
      }
      await _db.rpc('beri_rating', params: {
        'p_order_id': idOrder,
        'p_rating_tenant': rating,
        'p_rating_menu': ratingMenu,
        'p_rating_kurir': ratingKurir,
        'p_komentar': komentar.trim().isEmpty ? null : komentar.trim(),
        'p_tags': tags,
      });
      return null;
    } on PostgrestException catch (e) {
      debugPrint('RATING: gagal mengirim: ${e.message}');
      return e.message;
    } catch (e) {
      debugPrint('RATING: gagal mengirim: $e');
      return 'Rating belum bisa dikirim. Coba lagi.';
    }
  }
}