import 'package:flutter/foundation.dart';
import '../models/order.dart';
import 'order_state.dart';

class WalletTx {
  final String label;
  final int jumlah; // positif = komisi, negatif = pencairan
  const WalletTx(this.label, this.jumlah);
}

class CourierState extends ChangeNotifier {
  static const minCair = 10000;

  int tab = 0;
  bool online = true;

  String? idAktif; // job yang sedang dikerjakan
  int langkah = 0; // 0 = Diambil (ke stan), 1 = Mengantar
  String? idSelesai; // untuk layar K08
  int komisiTerakhir = 0;
  int tagihTerakhir = 0;

  bool _simulasiKalah = false;
  final Set<String> _diambilLain = {};

  int saldo = 0;
  final List<WalletTx> _tx = [];
  final List<String> _riwayat = [];

  String nama = 'Rizky';
  String email = 'kurir@mhs.unesa.ac.id';
  String noHp = '';
  String tujuan = 'e-wallet';

  List<WalletTx> get tx => List.unmodifiable(_tx);
  List<String> get riwayat => List.unmodifiable(_riwayat);

  void pilihTab(int i) {
    tab = i;
    notifyListeners();
  }

  void setOnline(bool v) {
    online = v;
    notifyListeners();
  }

  // Simulasi K04 (sementara)
  void simulasiJobDiambilLain() {
    _simulasiKalah = true;
  }

  List<Order> jobTersedia(OrderState orders) {
    return orders.orders
        .where((o) =>
    o.antar &&
        o.status == 'menunggu_kurir' &&
        !_diambilLain.contains(o.id))
        .toList();
  }

  // Hasil: 'ok', 'kalah' (diambil kurir lain), atau 'aktif' (masih punya job)
  // Nanti diganti RPC ambil_job di Supabase.
  String ambilJob(OrderState orders, String id) {
    if (idAktif != null) return 'aktif';
    final o = orders.byId(id);
    if (_simulasiKalah || o == null || o.status != 'menunggu_kurir') {
      _simulasiKalah = false;
      _diambilLain.add(id);
      notifyListeners();
      return 'kalah';
    }
    orders.lanjut(id); // menunggu_kurir -> diantar
    idAktif = id;
    langkah = 0;
    notifyListeners();
    return 'ok';
  }

  void sudahAmbilPesanan() {
    langkah = 1;
    notifyListeners();
  }

  // Nanti diganti RPC selesaikan_job di Supabase.
  void selesaikan(OrderState orders) {
    final id = idAktif;
    if (id == null) return;
    final o = orders.byId(id);
    orders.lanjut(id); // diantar -> selesai
    komisiTerakhir = o?.ongkir ?? 0;
    tagihTerakhir = o?.total ?? 0;
    saldo += komisiTerakhir;
    _tx.insert(0, WalletTx('#$id', komisiTerakhir));
    _riwayat.insert(0, id);
    idAktif = null;
    idSelesai = id;
    langkah = 0;
    notifyListeners();
  }

  void tutupSelesai() {
    idSelesai = null;
    tab = 0;
    notifyListeners();
  }

  // Mengembalikan teks error, atau null jika berhasil.
  // Nanti diganti RPC cairkan_saldo di Supabase.
  String? cairkan(int jumlah, String nomor) {
    if (jumlah < minCair) return 'Minimal pencairan Rp10.000';
    if (jumlah > saldo) return 'Saldo tidak cukup';
    if (nomor.trim().isEmpty) return 'Isi nomor tujuan';
    saldo -= jumlah;
    _tx.insert(0, WalletTx('Pencairan', -jumlah));
    notifyListeners();
    return null;
  }

  void simpanProfil({
    required String nama,
    required String noHp,
    required String tujuan,
  }) {
    this.nama = nama;
    this.noHp = noHp;
    this.tujuan = tujuan;
    notifyListeners();
  }
}