import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/cart_state.dart';
import '../../core/format.dart';
import '../../core/order_state.dart';
import '../../models/order.dart';
import '../../service/mock_menu_repository.dart';

/// Tab "Riwayat" milik pembeli: semua pesanan yang pernah dibuat,
/// baik yang masih berjalan, selesai, ditolak, maupun dibatalkan.
class RiwayatScreen extends StatefulWidget {
  const RiwayatScreen({super.key});

  @override
  State<RiwayatScreen> createState() => _RiwayatScreenState();
}

class _RiwayatScreenState extends State<RiwayatScreen> {
  // 0 = semua, 1 = berjalan, 2 = selesai, 3 = dibatalkan / ditolak
  int _filter = 0;

  static const _bulan = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  static const _hijauSoft = AppColors.successBg;
  static const _merahSoft = AppColors.dangerBg;

  String _tanggal(DateTime d) {
    final jam = d.hour.toString().padLeft(2, '0');
    final menit = d.minute.toString().padLeft(2, '0');
    return '${d.day} ${_bulan[d.month - 1]} ${d.year}, $jam:$menit';
  }

  List<Order> _ambil(OrderState state) {
    // state.orders sudah urut dari terbaru ke terlama
    final semua = state.orders.toList();
    switch (_filter) {
      case 1:
        return semua.where((o) => o.aktif).toList();
      case 2:
        return semua.where((o) => o.status == 'selesai').toList();
      case 3:
        return semua
            .where((o) => !o.aktif && o.status != 'selesai')
            .toList();
      default:
        return semua;
    }
  }

  // Isi keranjang dari pesanan lama, lalu buka keranjang
  Future<void> _pesanUlang(Order o) async {
    final cart = context.read<CartState>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final menu = await MockMenuRepository().ambilMenu(idCanteen: o.idCanteen);
      cart.kosongkan();
      var masuk = 0;
      for (final it in o.items) {
        final cocok =
        menu.where((m) => m.id == it.idMenu && m.tersedia).toList();
        if (cocok.isEmpty) continue;
        for (var n = 0; n < it.qty; n++) {
          cart.tambah(cocok.first);
        }
        masuk++;
      }
      if (!mounted) return;
      if (masuk == 0) {
        messenger.showSnackBar(const SnackBar(
            content: Text('Menu dari pesanan ini sedang tidak tersedia.')));
        return;
      }
      context.push('/keranjang');
    } catch (_) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Gagal memuat menu. Coba lagi nanti.')));
    }
  }

  Widget _header(int jumlah) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
          20, MediaQuery.of(context).padding.top + 16, 20, 26),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: Colors.white24,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.history, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Riwayat pesanan',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  jumlah == 0
                      ? 'Belum pernah memesan'
                      : '$jumlah pesanan',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterBar() {
    const label = ['Semua', 'Berjalan', 'Selesai', 'Dibatalkan'];
    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        itemCount: label.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) => ChoiceChip(
          label: Text(label[i]),
          selected: _filter == i,
          showCheckmark: false,
          selectedColor: AppColors.primary,
          backgroundColor: Colors.white,
          side: const BorderSide(color: AppColors.border),
          labelStyle: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: _filter == i ? Colors.white : AppColors.text,
          ),
          onSelected: (_) => setState(() => _filter = i),
        ),
      ),
    );
  }

  Widget _kosong() {
    final adaFilter = _filter != 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 60, 24, 24),
      child: Column(
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: const BoxDecoration(
              color: AppColors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.history, size: 46, color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          Text(
            adaFilter ? 'Tidak ada pesanan di sini' : 'Belum ada riwayat',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            adaFilter
                ? 'Coba pilih filter lain.'
                : 'Pesanan yang pernah kamu buat akan muncul di sini.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted),
          ),
          if (!adaFilter) ...[
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () => context.go('/buyer?tab=0'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: const StadiumBorder(),
                padding:
                const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
              ),
              child: const Text('Mulai pesan',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _badgeStatus(Order o) {
    final selesai = o.status == 'selesai';
    final Color warnaTeks = o.aktif
        ? AppColors.primary
        : (selesai ? AppColors.accent : AppColors.danger);
    final Color warnaLatar = o.aktif
        ? AppColors.primarySoft
        : (selesai ? _hijauSoft : _merahSoft);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: warnaLatar,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        o.statusLabel,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: warnaTeks,
        ),
      ),
    );
  }

  Widget _kartu(Order o) {
    const maksTampil = 2;
    final tampil = o.items.take(maksTampil).toList();
    final sisa = o.items.length - tampil.length;

    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () => context.push('/pesanan/${o.id}'),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
              color: AppColors.shadowSoft,
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        o.namaKantin,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '#${o.id} · ${_tanggal(o.dibuat)}',
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _badgeStatus(o),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  o.antar ? Icons.delivery_dining : Icons.storefront_outlined,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    o.antar ? 'Diantar ke ${o.lokasi}' : 'Ambil sendiri',
                    style:
                    const TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1, color: AppColors.background),
            ),
            for (final it in tampil)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Text('${it.qty}×',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(it.nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13)),
                    ),
                    Text(rupiah(it.harga * it.qty),
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.muted)),
                  ],
                ),
              ),
            if (sisa > 0)
              Text('+$sisa menu lainnya',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total',
                          style:
                          TextStyle(fontSize: 11, color: AppColors.muted)),
                      Text(
                        rupiah(o.total),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: () =>
                  o.aktif ? context.push('/pesanan/${o.id}') : _pesanUlang(o),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    minimumSize: const Size(0, 44),
                    side: const BorderSide(color: AppColors.primary),
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 22, vertical: 12),
                  ),
                  child: Text(o.aktif ? 'Lacak' : 'Pesan lagi',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<OrderState>();
    final daftar = _ambil(state);
    final totalRiwayat = state.orders.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          _header(totalRiwayat),
          _filterBar(),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () => context.read<OrderState>().muat(),
              child: daftar.isEmpty
                  ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [_kosong()],
              )
                  : ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                itemCount: daftar.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) => _kartu(daftar[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}