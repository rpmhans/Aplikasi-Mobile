import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/canteen.dart';
import 'jam_buka.dart';
import 'supabase_config.dart';

class _StatusKantin {
  final bool sakelar; // is_open (sakelar tenant)
  final String? jamBuka;
  final String? jamTutup;
  final List<JadwalHari>? jadwal;

  const _StatusKantin({
    required this.sakelar,
    this.jamBuka,
    this.jamTutup,
    this.jadwal,
  });

  // Dihitung ulang setiap dibaca, jadi pergantian jam ikut berlaku.
  bool get buka =>
      sakelar &&
          (jadwal != null ? dalamJadwal(jadwal!) : dalamJam(jamBuka, jamTutup));
}

/// Status buka/tutup semua stan, diperbarui langsung (realtime) untuk pembeli.
/// - Realtime: tenant menekan sakelar -> pembeli langsung melihat Tutup.
/// - Polling 15 detik: cadangan kalau realtime belum aktif, sekaligus
///   menangkap pergantian jadwal (misalnya tepat jam tutup).
class KantinLive extends ChangeNotifier {
  static const _dasar = 'id_canteen, is_open, jam_buka, jam_tutup';
  static const _denganJadwal = '$_dasar, jadwal_mingguan';

  SupabaseClient get _db => SupabaseConfig.client;

  final Map<String, _StatusKantin> _data = {};
  bool _aktif = false;
  bool _adaKolomJadwal = true;
  Timer? _timer;
  RealtimeChannel? _channel;
  String _tanda = '';

  /// Status terbaru stan [id]; null kalau belum pernah dimuat.
  bool? buka(String id) => _data[id]?.buka;

  /// Status langsung kalau ada, kalau belum pakai nilai bawaan dari [k].
  bool bukaDari(Canteen k) => buka(k.id) ?? k.buka;

  void mulai() {
    if (_aktif) return;
    _aktif = true;
    muat();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => muat());
    try {
      _channel = _db
          .channel('canteens-live')
          .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'canteens',
        callback: (_) => muat(),
      )
          .subscribe();
    } catch (e) {
      debugPrint('Realtime kantin gagal: $e');
    }
  }

  void berhenti() {
    if (!_aktif) return;
    _aktif = false;
    _timer?.cancel();
    _timer = null;
    if (_channel != null) {
      _db.removeChannel(_channel!);
      _channel = null;
    }
    _data.clear();
    _tanda = '';
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _ambil() async {
    if (_adaKolomJadwal) {
      try {
        return await _db.from('canteens').select(_denganJadwal);
      } on PostgrestException {
        _adaKolomJadwal = false; // kolom jadwal_mingguan belum dibuat
      }
    }
    return await _db.from('canteens').select(_dasar);
  }

  Future<void> muat() async {
    try {
      final rows = await _ambil();
      _data
        ..clear()
        ..addAll({
          for (final r in rows)
            '${r['id_canteen']}': _StatusKantin(
              sakelar: r['is_open'] == true,
              jamBuka: r['jam_buka']?.toString(),
              jamTutup: r['jam_tutup']?.toString(),
              jadwal: JadwalHari.dariJson(r['jadwal_mingguan']),
            ),
        });
    } catch (e) {
      debugPrint('Gagal memuat status kantin: $e');
    }
    _periksa();
  }

  // Beri tahu layar hanya kalau ada stan yang berubah status.
  void _periksa() {
    final kunci = _data.keys.toList()..sort();
    final tanda = kunci.map((k) => '$k:${_data[k]!.buka}').join('|');
    if (tanda != _tanda) {
      _tanda = tanda;
      notifyListeners();
    }
  }
}
