import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/app_theme.dart';
import '../../core/order_state.dart';
import '../../core/widgets/header_melengkung.dart';
import '../../models/order.dart';

/// Kunci unik satu kabar: pesanan + status terakhirnya.
/// Kalau status berubah, kuncinya berubah, jadi muncul sebagai kabar baru.
String _kunci(Order o) => '${o.uuid}:${o.status}';

const _kunciTersimpan = 'notif_dibaca';

Future<Set<String>> _muatDibaca() async {
  try {
    final p = await SharedPreferences.getInstance();
    return (p.getStringList(_kunciTersimpan) ?? []).toSet();
  } catch (_) {
    return {};
  }
}

Future<void> _simpanDibaca(Set<String> s) async {
  try {
    final p = await SharedPreferences.getInstance();
    await p.setStringList(_kunciTersimpan, s.toList());
  } catch (_) {}
}

/// Ikon lonceng di header beranda, lengkap dengan angka kabar yang belum dibuka.
class BelNotifikasi extends StatefulWidget {
  const BelNotifikasi({super.key});

  @override
  State<BelNotifikasi> createState() => _BelNotifikasiState();
}

class _BelNotifikasiState extends State<BelNotifikasi> {
  Set<String> _dibaca = {};

  @override
  void initState() {
    super.initState();
    _segarkan();
  }

  Future<void> _segarkan() async {
    final s = await _muatDibaca();
    if (mounted) setState(() => _dibaca = s);
  }

  Future<void> _buka() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const NotifikasiScreen()),
    );
    _segarkan(); // hitung ulang setelah kembali
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrderState>().orders;
    final belum = orders.where((o) => !_dibaca.contains(_kunci(o))).length;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          icon: const Icon(Icons.notifications_none, color: Colors.white),
          onPressed: _buka,
        ),
        if (belum > 0)
          Positioned(
            right: 4,
            top: 4,
            child: IgnorePointer(
              child: Container(
                constraints: const BoxConstraints(minWidth: 18),
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  belum > 9 ? '9+' : '$belum',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Daftar kabar status pesanan milik pembeli.
class NotifikasiScreen extends StatefulWidget {
  const NotifikasiScreen({super.key});

  @override
  State<NotifikasiScreen> createState() => _NotifikasiScreenState();
}

class _NotifikasiScreenState extends State<NotifikasiScreen> {
  // Kabar yang belum dibuka saat layar ini dibuka (untuk titik penanda)
  Set<String> _barukah = {};
  bool _siap = false;

  static const _bulan = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  @override
  void initState() {
    super.initState();
    _tandai();
  }

  // Catat semua kabar sebagai sudah dibaca, tapi ingat mana yang baru
  // supaya titik penandanya tetap terlihat selama layar ini terbuka.
  Future<void> _tandai() async {
    final orders = context.read<OrderState>().orders;
    final dibaca = await _muatDibaca();
    final baru = {
      for (final o in orders)
        if (!dibaca.contains(_kunci(o))) _kunci(o),
    };
    await _simpanDibaca({...dibaca, for (final o in orders) _kunci(o)});
    if (mounted) {
      setState(() {
        _barukah = baru;
        _siap = true;
      });
    }
  }

  String _waktu(DateTime d) {
    final jam = d.hour.toString().padLeft(2, '0');
    final menit = d.minute.toString().padLeft(2, '0');
    return 'Dipesan ${d.day} ${_bulan[d.month - 1]} ${d.year}, $jam:$menit';
  }

  // (judul, isi, ikon, warna ikon, warna latar ikon)
  (String, String, IconData, Color, Color) _isi(Order o) {
    switch (o.status) {
      case 'menunggu_konfirmasi':
        return (
        'Menunggu konfirmasi stan',
        '${o.namaKantin} belum merespons pesananmu.',
        Icons.hourglass_top_rounded,
        AppColors.primary,
        AppColors.primarySoft
        );
      case 'diproses':
        return (
        'Pesanan sedang disiapkan',
        '${o.namaKantin} sedang menyiapkan pesananmu.',
        Icons.restaurant_rounded,
        AppColors.primary,
        AppColors.primarySoft
        );
      case 'menunggu_kurir':
        return (
        'Pesanan siap, mencari kurir',
        'Pesananmu sudah siap dan menunggu kurir mengambilnya.',
        Icons.two_wheeler_rounded,
        AppColors.primary,
        AppColors.primarySoft
        );
      case 'siap_diambil':
        return (
        'Pesanan siap diambil',
        'Silakan ambil di ${o.namaKantin}.',
        Icons.storefront_rounded,
        AppColors.accent,
        AppColors.successBg
        );
      case 'diantar':
        return (
        'Pesanan sedang diantar',
        'Kurir menuju ${o.lokasi}.',
        Icons.delivery_dining_rounded,
        AppColors.primary,
        AppColors.primarySoft
        );
      case 'selesai':
        return (
        'Pesanan selesai',
        'Pesanan dari ${o.namaKantin} sudah selesai. Selamat menikmati!',
        Icons.check_circle_rounded,
        AppColors.accent,
        AppColors.successBg
        );
      case 'ditolak':
        return (
        'Pesanan ditolak',
        o.alasan.isNotEmpty
            ? '${o.namaKantin}: ${o.alasan}'
            : '${o.namaKantin} tidak bisa memproses pesananmu.',
        Icons.cancel_rounded,
        AppColors.danger,
        AppColors.dangerBg
        );
      default: // dibatalkan, dibatalkan_otomatis
        return (
        'Pesanan dibatalkan',
        'Pesanan dari ${o.namaKantin} dibatalkan.',
        Icons.block_rounded,
        AppColors.danger,
        AppColors.dangerBg
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<OrderState>();
    final daftar = state.orders; // sudah terbaru di atas

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          HeaderMelengkung(
            tinggi: 110,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'Notifikasi',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: !_siap
                ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
                : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () => context.read<OrderState>().muat(),
              child: daftar.isEmpty
                  ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  Padding(
                    padding: EdgeInsets.fromLTRB(24, 90, 24, 24),
                    child: Column(
                      children: [
                        Icon(Icons.notifications_off_outlined,
                            size: 56, color: AppColors.muted),
                        SizedBox(height: 14),
                        Text('Belum ada notifikasi',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold)),
                        SizedBox(height: 4),
                        Text(
                          'Kabar status pesananmu akan muncul di sini.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              )
                  : ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                itemCount: daftar.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) => _kartu(daftar[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartu(Order o) {
    final (judul, isi, ikon, warna, latar) = _isi(o);
    final baru = _barukah.contains(_kunci(o));

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: baru ? AppColors.primary.withAlpha(90) : AppColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/pesanan/${o.id}'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: latar, shape: BoxShape.circle),
                child: Icon(ikon, color: warna, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            judul,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ),
                        if (baru)
                          Container(
                            width: 9,
                            height: 9,
                            margin: const EdgeInsets.only(left: 8),
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(isi,
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 13)),
                    const SizedBox(height: 6),
                    Text(
                      '#${o.id} · ${_waktu(o.dibuat)}',
                      style: const TextStyle(
                          color: AppColors.muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
