import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../../core/rating_service.dart';
import '../../core/widgets/tombol_gradien.dart';
import '../../models/order.dart';

/// Membuka pop up rating. Mengembalikan jumlah bintang kalau terkirim,
/// atau null kalau ditutup tanpa mengirim.
Future<int?> tampilkanSheetRating(BuildContext context, Order order) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _SheetRating(order: order),
  );
}

/// Tombol di bawah layar pesanan selesai:
/// - belum dinilai  -> tombol "Beri rating" (dan pop up terbuka otomatis
///   kalau pesanannya baru, < 24 jam)
/// - sudah dinilai  -> keterangan terima kasih
class TombolRating extends StatefulWidget {
  const TombolRating({super.key, required this.order});
  final Order order;

  @override
  State<TombolRating> createState() => _TombolRatingState();
}

class _TombolRatingState extends State<TombolRating> {
  int? _nilai;
  bool _memeriksa = true;
  bool _terbuka = false;

  @override
  void initState() {
    super.initState();
    _periksa();
  }

  Future<void> _periksa() async {
    final n = await RatingService.ratingUntuk(widget.order.uuid);
    if (!mounted) return;
    setState(() {
      _nilai = n;
      _memeriksa = false;
    });
    final baru =
        DateTime.now().difference(widget.order.dibuat) < const Duration(hours: 24);
    if (n == null && baru) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _buka();
      });
    }
  }

  Future<void> _buka() async {
    if (_terbuka) return;
    _terbuka = true;
    final hasil = await tampilkanSheetRating(context, widget.order);
    _terbuka = false;
    if (!mounted || hasil == null) return;
    setState(() => _nilai = hasil);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Terima kasih atas ratingmu!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_memeriksa) {
      return const TombolGradien(label: 'Beri rating', onPressed: null);
    }
    if (_nilai != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          color: AppColors.tint,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.star_rounded, color: AppColors.rose500),
            const SizedBox(width: 6),
            Text(
              'Kamu memberi $_nilai bintang. Terima kasih!',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
                color: AppColors.plum700,
              ),
            ),
          ],
        ),
      );
    }
    return TombolGradien(label: 'Beri rating', onPressed: _buka);
  }
}

class _SheetRating extends StatefulWidget {
  const _SheetRating({required this.order});
  final Order order;

  @override
  State<_SheetRating> createState() => _SheetRatingState();
}

class _SheetRatingState extends State<_SheetRating> {
  // Pilihan cepat (rasa) dan bintang yang disarankan bila belum memilih bintang
  static const _pilihan = [
    ('Enak banget!', 5),
    ('Enak', 4),
    ('Biasa aja', 3),
    ('Kurang enak', 2),
  ];

  final _ulasan = TextEditingController();
  int _bintang = 0;
  String? _tag;
  bool _mengirim = false;
  String? _galat;

  // Rating per menu (opsional): {idMenu: 1..5}. Menu yang tidak diisi
  // memakai bintang rasa di atas (diatur oleh fungsi database beri_rating).
  final Map<String, int> _bintangMenu = {};

  // Satu baris per menu, walau menu yang sama muncul lebih dari sekali
  late final Map<String, OrderItem> _menuUnik = {
    for (final it in widget.order.items) it.idMenu: it,
  };

  @override
  void dispose() {
    _ulasan.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    setState(() {
      _mengirim = true;
      _galat = null;
    });
    final err = await RatingService.kirim(
      idOrder: widget.order.uuid,
      idCanteen: widget.order.idCanteen,
      rating: _bintang,
      ratingMenu: Map<String, int>.from(_bintangMenu),
      tags: _tag == null ? const [] : [_tag!],
      komentar: _ulasan.text,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _mengirim = false;
        _galat = err;
      });
      return;
    }
    Navigator.pop(context, _bintang);
  }

  Widget _bintangBaris() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < 5; i++)
          Semantics(
            button: true,
            selected: i < _bintang,
            label: '${i + 1} bintang',
            child: InkResponse(
              radius: 30,
              onTap: _mengirim ? null : () => setState(() => _bintang = i + 1),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: AnimatedScale(
                  scale: i < _bintang ? 1.0 : 0.92,
                  duration: const Duration(milliseconds: 150),
                  child: Icon(
                    i < _bintang
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    size: 44,
                    color:
                    i < _bintang ? AppColors.rose500 : AppColors.borderDashed,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _pil(String label, int nilai) {
    final aktif = _tag == label;
    return Semantics(
      button: true,
      selected: aktif,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _mengirim
            ? null
            : () => setState(() {
          if (aktif) {
            _tag = null;
          } else {
            _tag = label;
            if (_bintang == 0) _bintang = nilai;
          }
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: aktif ? null : AppColors.surface,
            gradient: aktif ? AppColors.gradient : null,
            borderRadius: BorderRadius.circular(999),
            border: aktif ? null : Border.all(color: AppColors.border),
            boxShadow: aktif ? AppShadows.cta : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: aktif ? Colors.white : AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }

  // Satu baris menu dengan 5 bintang kecil. Menekan bintang yang sama
  // sekali lagi menghapus nilainya (menu itu kembali memakai bintang rasa).
  Widget _barisMenu(OrderItem it) {
    final nilai = _bintangMenu[it.idMenu] ?? 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              it.nama,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 5; i++)
                Semantics(
                  button: true,
                  selected: i < nilai,
                  label: '${it.nama}, ${i + 1} bintang',
                  child: InkResponse(
                    radius: 22,
                    onTap: _mengirim
                        ? null
                        : () => setState(() {
                      if (nilai == i + 1) {
                        _bintangMenu.remove(it.idMenu);
                      } else {
                        _bintangMenu[it.idMenu] = i + 1;
                      }
                    }),
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: Icon(
                        i < nilai
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 28,
                        color: i < nilai
                            ? AppColors.rose500
                            : AppColors.borderDashed,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bagianMenu() {
    if (_menuUnik.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 18),
        const Text(
          'Nilai tiap menu (opsional)',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 2),
        const Text(
          'Menu yang tidak kamu nilai ikut memakai bintang di atas.',
          style: TextStyle(fontSize: 12, color: AppColors.inkSoft),
        ),
        const SizedBox(height: 10),
        for (final it in _menuUnik.values) ...[
          _barisMenu(it),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 10, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // pegangan
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderDashed,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: 104,
              height: 104,
              decoration: const BoxDecoration(
                color: AppColors.tint,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.restaurant_rounded,
                  size: 48, color: AppColors.rose500),
            ),
            const SizedBox(height: 16),
            const Text(
              'Bagaimana rasa makanannya?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Beri rating untuk pesanan kamu\ndi ${widget.order.namaKantin}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.inkSoft,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            _bintangBaris(),
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [for (final p in _pilihan) _pil(p.$1, p.$2)],
            ),
            _bagianMenu(),
            const SizedBox(height: 8),
            TextField(
              controller: _ulasan,
              enabled: !_mengirim,
              minLines: 1,
              maxLines: 3,
              maxLength: 200,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                counterText: '',
                prefixIcon: Icon(Icons.edit_outlined, color: AppColors.inkSoft),
                hintText: 'Tambah ulasan (opsional)...',
              ),
            ),
            if (_galat != null) ...[
              const SizedBox(height: 10),
              Text(
                _galat!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.plum700,
                ),
              ),
            ],
            const SizedBox(height: 16),
            TombolGradien(
              label: 'Kirim Rating',
              memuat: _mengirim,
              onPressed: _bintang == 0 ? null : _kirim,
            ),
          ],
        ),
      ),
    );
  }
}
