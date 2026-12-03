import 'package:flutter/material.dart';
import '../app_theme.dart';

class ItemNav {
  final IconData ikon;
  final String label;
  const ItemNav(this.ikon, this.label);
}

/// Bottom navigation sesuai spec: latar putih, garis atas, item aktif
/// berupa pill gradasi brand dengan teks putih.
class NavBawah extends StatelessWidget {
  const NavBawah({
    super.key,
    required this.indeks,
    required this.onPilih,
    required this.item,
  });

  final int indeks;
  final ValueChanged<int> onPilih;
  final List<ItemNav> item;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
          child: Row(
            children: [
              for (var i = 0; i < item.length; i++)
                Expanded(
                  flex: i == indeks ? 3 : 2,
                  child: _Butir(
                    data: item[i],
                    aktif: i == indeks,
                    onTap: () => onPilih(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Butir extends StatelessWidget {
  const _Butir({required this.data, required this.aktif, required this.onTap});

  final ItemNav data;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: aktif,
      label: data.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          heightFactor: 1, // tinggi = tinggi isi, jangan memenuhi layar
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              gradient: aktif ? AppColors.gradient : null,
              borderRadius: BorderRadius.circular(999),
              boxShadow: aktif ? AppShadows.cta : null,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: aktif
                  ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(data.ikon, size: 20, color: Colors.white),
                  const SizedBox(width: 6),
                  Text(
                    data.label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              )
                  : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(data.ikon, size: 22, color: AppColors.inkSoft),
                  const SizedBox(height: 2),
                  Text(
                    data.label,
                    style: const TextStyle(
                      color: AppColors.inkSoft,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
