import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/jam_buka.dart';
import '../core/supabase_config.dart';
import '../models/canteen.dart';
import '../models/drop_point.dart';
import '../models/menu.dart';

class MockMenuRepository {
  SupabaseClient get _db => SupabaseConfig.client;

  final Map<String, String> _namaKantin = {};

  Future<Map<String, String>> _kodeFakultas() async {
    final rows = await _db.from('faculties').select('id_faculty, kode');
    return {
      for (final r in rows) r['id_faculty'] as String: r['kode'] as String,
    };
  }

  static const _kolomDasar =
      'id_canteen, nama, id_faculty, is_open, jam_buka, jam_tutup';
  static const _kolomJadwal = '$_kolomDasar, jadwal_mingguan';

  // Kolom jadwal_mingguan boleh belum ada di database. Kalau query pertama
  // gagal, ulangi tanpa kolom itu dan ingat supaya tidak dicoba lagi.
  bool _adaKolomJadwal = true;

  Future<T> _kueriKantin<T>(Future<T> Function(String kolom) q) async {
    if (_adaKolomJadwal) {
      try {
        return await q(_kolomJadwal);
      } on PostgrestException {
        _adaKolomJadwal = false;
      }
    }
    return await q(_kolomDasar);
  }

  Canteen _keCanteen(Map<String, dynamic> r, Map<String, String> fak) {
    final id = r['id_canteen'] as String;
    final nama = r['nama'] as String;
    _namaKantin[id] = nama;

    // Buka = sakelar tenant menyala DAN sekarang masuk jadwal
    final sakelar = (r['is_open'] as bool?) ?? false;
    final jadwal = JadwalHari.dariJson(r['jadwal_mingguan']);
    final dalam = jadwal != null
        ? dalamJadwal(jadwal)
        : dalamJam(r['jam_buka']?.toString(), r['jam_tutup']?.toString());

    return Canteen(
      id: id,
      nama: nama,
      fakultas: fak[r['id_faculty']] ?? '-',
      buka: sakelar && dalam,
    );
  }

  Menu _keMenu(Map<String, dynamic> r) {
    final aktif = (r['is_active'] as bool?) ?? false;
    final stok = (r['stok_status'] as String?) ?? '';
    return Menu(
      id: r['id_menu'] as String,
      idCanteen: r['id_canteen'] as String,
      nama: r['nama_menu'] as String,
      harga: r['harga'] as int,
      kategori: (r['kategori'] as String?) ?? 'Makanan',
      tersedia: aktif && stok == 'ada',
      fotoUrl: r['foto_url'] as String?,
    );
  }

  static const _kolomMenu =
      'id_menu, id_canteen, nama_menu, harga, kategori, stok_status, is_active, foto_url';

  Future<List<Canteen>> ambilKantin() async {
    final fak = await _kodeFakultas();
    final rows = await _kueriKantin((kolom) async => await _db
        .from('canteens')
        .select(kolom)
        .eq('status_verifikasi', 'verified')
        .order('nama'));
    return rows.map((r) => _keCanteen(r, fak)).toList();
  }

  Future<Canteen> ambilKantinById(String id) async {
    final fak = await _kodeFakultas();
    final r = await _kueriKantin((kolom) async => await _db
        .from('canteens')
        .select(kolom)
        .eq('id_canteen', id)
        .single());
    return _keCanteen(r, fak);
  }

  Future<List<Menu>> ambilMenu({String? idCanteen}) async {
    var q = _db.from('menus').select(_kolomMenu).eq('is_active', true);
    if (idCanteen != null) q = q.eq('id_canteen', idCanteen);
    final rows = await q.order('nama_menu');
    return rows.map(_keMenu).toList();
  }

  Future<List<Menu>> ambilTop5() async {
    final rank = await _db
        .from('weekly_rankings')
        .select('id_menu, peringkat, periode_mulai')
        .order('periode_mulai', ascending: false)
        .order('peringkat', ascending: true)
        .limit(30);
    if (rank.isEmpty) return [];

    final terbaru = rank.first['periode_mulai'];
    final ids = rank
        .where((r) => r['periode_mulai'] == terbaru)
        .take(5)
        .map((r) => r['id_menu'] as String)
        .toList();

    final rows =
    await _db.from('menus').select(_kolomMenu).inFilter('id_menu', ids);
    final peta = {for (final r in rows) r['id_menu'] as String: r};

    await ambilKantin(); // isi cache nama kantin

    return [
      for (final id in ids)
        if (peta[id] != null) _keMenu(peta[id]!),
    ];
  }

  Future<List<TitikAntar>> ambilTitikAntar() async {
    final fak = await _kodeFakultas();
    final rows = await _db
        .from('drop_points')
        .select('id_drop_point, id_faculty, gedung, lantai, nama_titik')
        .eq('is_active', true)
        .order('gedung');
    return rows
        .map((r) => TitikAntar(
      id: r['id_drop_point'] as String,
      fakultas: fak[r['id_faculty']] ?? '-',
      gedung: r['gedung'] as String,
      lantai: (r['lantai'] as String?) ?? '',
      namaTitik: r['nama_titik'] as String,
    ))
        .toList();
  }

  String namaKantin(String idCanteen) => _namaKantin[idCanteen] ?? 'Stan';
}