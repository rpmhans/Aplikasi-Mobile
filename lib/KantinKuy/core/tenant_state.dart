import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/menu.dart';
import 'jam_buka.dart';
import 'supabase_config.dart';

/// State tenant yang tersambung ke Supabase.
/// Stan yang dibaca = baris `canteens` dengan id_owner = akun yang login.
class TenantState extends ChangeNotifier {
  /// Diisi setelah stan milik akun termuat. Kosong = akun belum punya stan.
  /// (Tetap `static` supaya layar Pesanan dan Laporan tidak perlu diubah.)
  static String idCanteen = '';

  // Nilai di kolom menus.stok_status. 'ada' sudah pasti benar (default tabel).
  // Cek nilai "habis"-nya dengan query constraint, ubah di sini kalau beda.
  static const _stokAda = 'ada';
  static const _stokHabis = 'habis';

  /// Nama bucket Supabase Storage untuk foto menu.
  static const _bucketFoto = 'menu-foto';

  /// Awal pesan kalau menu sudah tersimpan tapi foto gagal diunggah.
  /// Layar form memakainya supaya tidak menyimpan menu yang sama dua kali.
  static const awalanFotoGagal = 'Menu tersimpan, tapi foto gagal diunggah';

  String namaStan = '';
  String deskripsi = '';
  String lokasi = '';
  bool buka = false;
  String jamBuka = '07.00';
  String jamTutup = '16.00';

  /// Jadwal per hari (Senin = indeks 0). Kalau kolom `jadwal_mingguan` belum
  /// ada di database, isinya sama untuk ketujuh hari (dari jamBuka/jamTutup).
  List<JadwalHari> jadwal = JadwalHari.samaSetiapHari('07.00', '16.00');

  /// Buka sungguhan saat ini: sakelar buka menyala DAN masuk jadwal hari ini.
  bool get bukaSekarang => buka && dalamJadwal(jadwal);

  bool memuat = true;
  bool adaStan = false;
  String galat = '';

  final List<Menu> _menu = [];
  List<Menu> get menu => List.unmodifiable(_menu);

  SupabaseClient get _db => SupabaseConfig.client;

  // Denyut tiap 30 detik: status Buka/Tutup dihitung dari jam sekarang,
  // jadi layar perlu digambar ulang saat jam buka atau jam tutup tiba.
  Timer? _denyut;

  @override
  void dispose() {
    _denyut?.cancel();
    super.dispose();
  }

  // ---------- Pemuatan ----------

  Future<void> muat() async {
    idCanteen = '';
    adaStan = false;
    galat = '';
    namaStan = '';
    deskripsi = '';
    lokasi = '';
    buka = false;
    jadwal = JadwalHari.samaSetiapHari(jamBuka, jamTutup);
    _menu.clear();
    memuat = true;
    notifyListeners();

    try {
      final uid = _db.auth.currentUser?.id;
      if (uid != null) {
        final rows = await _db
            .from('canteens')
            .select(
            'id_canteen, id_faculty, nama, deskripsi, jam_buka, jam_tutup, is_open')
            .eq('id_owner', uid)
            .limit(1);
        if (rows.isNotEmpty) {
          final r = rows.first;
          idCanteen = '${r['id_canteen']}';
          namaStan = (r['nama'] as String?) ?? '';
          deskripsi = (r['deskripsi'] as String?) ?? '';
          buka = r['is_open'] == true;
          jamBuka = _dariWaktu(r['jam_buka'], jamBuka);
          jamTutup = _dariWaktu(r['jam_tutup'], jamTutup);
          adaStan = true;
          jadwal = JadwalHari.samaSetiapHari(jamBuka, jamTutup);
          await _muatJadwal();
          await _muatLokasi(r['id_faculty']);
          await _muatMenu();
        }
      }
    } catch (e) {
      debugPrint('TENANT: gagal memuat stan: $e');
      galat = _pesan(e);
    }

    memuat = false;
    _denyut?.cancel();
    if (adaStan) {
      _denyut = Timer.periodic(
          const Duration(seconds: 30), (_) => notifyListeners());
    }
    notifyListeners();
  }

  // Jadwal per hari ada di kolom jsonb `jadwal_mingguan`. Dibaca terpisah dan
  // boleh gagal (kolom belum dibuat), supaya stan tetap bisa dimuat.
  Future<void> _muatJadwal() async {
    try {
      final rows = await _db
          .from('canteens')
          .select('jadwal_mingguan')
          .eq('id_canteen', idCanteen)
          .limit(1);
      if (rows.isNotEmpty) {
        final j = JadwalHari.dariJson(rows.first['jadwal_mingguan']);
        if (j != null) jadwal = j;
      }
    } catch (e) {
      debugPrint('TENANT: jadwal per hari belum tersedia: $e');
    }
  }

  // Lokasi = nama fakultas stan. Hanya dibaca, tidak bisa diubah dari sini.
  Future<void> _muatLokasi(dynamic idFaculty) async {
    if (idFaculty == null) return;
    try {
      final rows = await _db
          .from('faculties')
          .select('nama')
          .eq('id_faculty', idFaculty)
          .limit(1);
      if (rows.isNotEmpty) lokasi = (rows.first['nama'] as String?) ?? '';
    } catch (e) {
      debugPrint('TENANT: gagal membaca fakultas: $e');
    }
  }

  Future<void> _muatMenu() async {
    final rows = await _db
        .from('menus')
        .select(
        'id_menu, id_canteen, nama_menu, harga, kategori, stok_status, foto_url')
        .eq('id_canteen', idCanteen)
        .eq('is_active', true)
        .order('nama_menu');
    _menu
      ..clear()
      ..addAll(rows.map<Menu>(_dariRow));
  }

  Menu _dariRow(Map<String, dynamic> r) => Menu(
    id: '${r['id_menu']}',
    idCanteen: '${r['id_canteen']}',
    nama: (r['nama_menu'] as String?) ?? '',
    harga: (r['harga'] as num).toInt(),
    kategori: (r['kategori'] as String?) ?? 'Makanan',
    tersedia: (r['stok_status'] ?? _stokAda) == _stokAda,
    fotoUrl: r['foto_url'] as String?,
  );

  // ---------- Menu ----------

  Menu? menuById(String id) {
    for (final m in _menu) {
      if (m.id == id) return m;
    }
    return null;
  }

  /// Alamat foto menu dari kolom menus.foto_url (null kalau belum ada foto).
  Future<String?> fotoMenu(String id) async {
    try {
      final rows = await _db
          .from('menus')
          .select('foto_url')
          .eq('id_menu', id)
          .limit(1);
      if (rows.isEmpty) return null;
      return rows.first['foto_url'] as String?;
    } catch (e) {
      debugPrint('TENANT: gagal membaca foto menu: $e');
      return null;
    }
  }

  /// Semua aksi di bawah mengembalikan null kalau berhasil,
  /// atau teks pesan error kalau gagal.
  Future<String?> tambahMenu({
    required String nama,
    required int harga,
    required String kategori,
    Uint8List? foto,
  }) async {
    if (!adaStan) return 'Stan belum terdaftar';
    try {
      final r = await _db
          .from('menus')
          .insert({
        'id_canteen': idCanteen,
        'nama_menu': nama,
        'harga': harga,
        'kategori': kategori,
      })
          .select()
          .single();
      _menu.add(_dariRow(r));
      notifyListeners();

      if (foto != null) {
        final errFoto = await _unggahFoto('${r['id_menu']}', foto);
        if (errFoto != null) return '$awalanFotoGagal: $errFoto';
      }
      return null;
    } catch (e) {
      return _pesan(e);
    }
  }

  Future<String?> ubahMenu(
      String id, {
        required String nama,
        required int harga,
        required String kategori,
        required bool tersedia,
        Uint8List? foto,
      }) async {
    final i = _menu.indexWhere((m) => m.id == id);
    if (i == -1) return 'Menu tidak ditemukan';
    final lama = _menu[i];

    // Tampilkan perubahan dulu, kembalikan kalau database menolak
    _menu[i] = Menu(
      id: id,
      idCanteen: idCanteen,
      nama: nama,
      harga: harga,
      kategori: kategori,
      tersedia: tersedia,
      fotoUrl: lama.fotoUrl,
    );
    notifyListeners();

    final err = await _update('menus', 'id_menu', id, {
      'nama_menu': nama,
      'harga': harga,
      'kategori': kategori,
      'stok_status': tersedia ? _stokAda : _stokHabis,
    });
    if (err != null) {
      final j = _menu.indexWhere((m) => m.id == id);
      if (j != -1) _menu[j] = lama;
      notifyListeners();
      return err;
    }

    if (foto != null) {
      final errFoto = await _unggahFoto(id, foto);
      if (errFoto != null) return '$awalanFotoGagal: $errFoto';
    }
    return null;
  }

  Future<String?> toggleStok(String id) async {
    final m = menuById(id);
    if (m == null) return 'Menu tidak ditemukan';
    return ubahMenu(id,
        nama: m.nama,
        harga: m.harga,
        kategori: m.kategori,
        tersedia: !m.tersedia);
  }

  /// Menu disembunyikan (is_active = false), bukan dihapus, supaya
  /// pesanan lama yang merujuk ke menu ini tidak rusak.
  Future<String?> hapusMenu(String id) async {
    final err = await _update('menus', 'id_menu', id, {'is_active': false});
    if (err == null) {
      _menu.removeWhere((m) => m.id == id);
      notifyListeners();
    }
    return err;
  }

  /// Mengunggah foto ke Storage (folder = id stan, sesuai aturan izin),
  /// lalu menyimpan alamatnya ke menus.foto_url.
  Future<String?> _unggahFoto(String idMenu, Uint8List bytes) async {
    try {
      final path = '$idCanteen/$idMenu.jpg';
      await _db.storage.from(_bucketFoto).uploadBinary(
        path,
        bytes,
        fileOptions: const FileOptions(
          contentType: 'image/jpeg',
          upsert: true,
        ),
      );
      final url = _db.storage.from(_bucketFoto).getPublicUrl(path);
      // Parameter ?v= supaya foto yang diganti langsung tampil (bukan versi cache)
      final urlBaru = '$url?v=${DateTime.now().millisecondsSinceEpoch}';
      final err =
      await _update('menus', 'id_menu', idMenu, {'foto_url': urlBaru});
      if (err == null) {
        // Perbarui daftar menu di layar supaya foto baru langsung tampil
        final i = _menu.indexWhere((m) => m.id == idMenu);
        if (i != -1) {
          final m = _menu[i];
          _menu[i] = Menu(
            id: m.id,
            idCanteen: m.idCanteen,
            nama: m.nama,
            harga: m.harga,
            kategori: m.kategori,
            tersedia: m.tersedia,
            fotoUrl: urlBaru,
          );
          notifyListeners();
        }
      }
      return err;
    } catch (e) {
      debugPrint('TENANT: gagal mengunggah foto: $e');
      return _pesan(e);
    }
  }

  // ---------- Membuat stan ----------

  /// Daftar fakultas untuk pilihan di form Buat stan.
  Future<List<Map<String, dynamic>>> daftarFakultas() async {
    final rows =
    await _db.from('faculties').select('id_faculty, nama').order('nama');
    return List<Map<String, dynamic>>.from(rows);
  }

  /// Membuat stan baru milik akun yang login. Statusnya 'pending' sampai
  /// admin memverifikasi, jadi belum tampil ke pembeli.
  Future<String?> buatStan({
    required String nama,
    required String deskripsi,
    required String idFaculty,
    required String jamBuka,
    required String jamTutup,
  }) async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return 'Kamu belum masuk';
    try {
      await _db.from('canteens').insert({
        'id_owner': uid,
        'id_faculty': idFaculty,
        'nama': nama,
        'deskripsi': deskripsi.isEmpty ? null : deskripsi,
        'jam_buka': _keWaktu(jamBuka),
        'jam_tutup': _keWaktu(jamTutup),
        'is_open': true,
      });
      await muat();
      return null;
    } catch (e) {
      return _pesan(e);
    }
  }

  // ---------- Stan ----------

  Future<String?> setBuka(bool v) async {
    if (!adaStan) return 'Stan belum terdaftar';
    final lama = buka;
    buka = v;
    notifyListeners();
    final err = await _update('canteens', 'id_canteen', idCanteen, {'is_open': v});
    if (err != null) {
      buka = lama;
      notifyListeners();
    }
    return err;
  }

  /// Menyimpan sakelar buka dan jadwal per hari.
  /// jam_buka/jam_tutup diisi dari hari buka pertama supaya layar lain yang
  /// masih membaca kolom lama tetap benar.
  Future<String?> simpanJam({
    required bool buka,
    required List<JadwalHari> jadwal,
  }) async {
    if (!adaStan) return 'Stan belum terdaftar';
    final acuan = jadwal.firstWhere((h) => h.buka, orElse: () => jadwal.first);
    final err = await _update('canteens', 'id_canteen', idCanteen, {
      'is_open': buka,
      'jam_buka': _keWaktu(acuan.jamBuka),
      'jam_tutup': _keWaktu(acuan.jamTutup),
    });
    if (err != null) return err;

    this.buka = buka;
    jamBuka = acuan.jamBuka;
    jamTutup = acuan.jamTutup;
    this.jadwal = List.of(jadwal);
    notifyListeners();

    final errJadwal = await _update('canteens', 'id_canteen', idCanteen, {
      'jadwal_mingguan': [for (final h in jadwal) h.toJson()],
    });
    if (errJadwal != null) {
      return 'Jam dasar tersimpan, tetapi jadwal per hari belum bisa '
          'disimpan. Pastikan kolom jadwal_mingguan sudah dibuat di database.';
    }
    return null;
  }

  /// Nama dan deskripsi disimpan ke database. Lokasi tidak punya kolom
  /// sendiri (diambil dari fakultas), jadi hanya berubah di layar.
  Future<String?> simpanProfil({
    required String nama,
    required String deskripsi,
    required String lokasi,
  }) async {
    if (!adaStan) return 'Stan belum terdaftar';
    final err = await _update('canteens', 'id_canteen', idCanteen, {
      'nama': nama,
      'deskripsi': deskripsi,
    });
    if (err == null) {
      namaStan = nama;
      this.deskripsi = deskripsi;
      this.lokasi = lokasi;
      notifyListeners();
    }
    return err;
  }

  // ---------- Pembantu ----------

  /// UPDATE yang ditolak RLS tidak melempar error, hanya mengubah 0 baris.
  /// Karena itu hasilnya dicek lewat .select().
  Future<String?> _update(
      String tabel,
      String kolomId,
      String id,
      Map<String, dynamic> data,
      ) async {
    try {
      final r = await _db.from(tabel).update(data).eq(kolomId, id).select();
      if (r.isEmpty) {
        return 'Perubahan ditolak database (izin belum diatur). Hubungi pengelola.';
      }
      return null;
    } catch (e) {
      return _pesan(e);
    }
  }

  String _pesan(Object e) {
    if (e is PostgrestException) {
      if (e.code == '42501') {
        return 'Ditolak database (izin belum diatur). Hubungi pengelola.';
      }
      return e.message;
    }
    if (e is StorageException) {
      final p = e.message.toLowerCase();
      if (p.contains('bucket not found')) {
        return 'Tempat penyimpanan foto (menu-foto) belum disiapkan di Supabase.';
      }
      if (p.contains('row-level security') || p.contains('unauthorized')) {
        return 'Ditolak database (izin unggah foto belum diatur).';
      }
      return e.message;
    }
    return '$e';
  }

  // Database: '07:00:00'  <->  Aplikasi: '07.00'
  String _dariWaktu(dynamic v, String cadangan) {
    final s = v?.toString() ?? '';
    return s.length >= 5 ? '${s.substring(0, 2)}.${s.substring(3, 5)}' : cadangan;
  }

  String _keWaktu(String s) => '${s.replaceAll('.', ':')}:00';
}