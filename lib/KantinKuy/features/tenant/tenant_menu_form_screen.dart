import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/tenant_state.dart';


class TenantMenuFormScreen extends StatefulWidget {
  final String? idMenu;
  const TenantMenuFormScreen({super.key, this.idMenu});

  @override
  State<TenantMenuFormScreen> createState() => _TenantMenuFormScreenState();
}

class _TenantMenuFormScreenState extends State<TenantMenuFormScreen> {
  final _nama = TextEditingController();
  final _harga = TextEditingController();
  String _kategori = 'Makanan';
  bool _tersedia = true;

  bool get _edit => widget.idMenu != null;

  @override
  void initState() {
    super.initState();
    if (_edit) {
      final m = context.read<TenantState>().menuById(widget.idMenu!);
      if (m != null) {
        _nama.text = m.nama;
        _harga.text = m.harga.toString();
        _kategori = m.kategori;
        _tersedia = m.tersedia;
      }
    }
  }

  @override
  void dispose() {
    _nama.dispose();
    _harga.dispose();
    super.dispose();
  }

  void _simpan() {
    final nama = _nama.text.trim();
    final harga = int.tryParse(_harga.text.trim()) ?? 0;
    if (nama.isEmpty || harga <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Isi nama dan harga dengan benar')));
      return;
    }
    final t = context.read<TenantState>();
    if (_edit) {
      t.ubahMenu(widget.idMenu!,
          nama: nama, harga: harga, kategori: _kategori, tersedia: _tersedia);
    } else {
      t.tambahMenu(nama: nama, harga: harga, kategori: _kategori);
    }
    context.pop();
  }

  // T14
  Future<void> _hapus() async {
    final t = context.read<TenantState>();
    final ya = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Hapus menu?'),
        content: const Text(
            'Menu hilang dari katalog pembeli. Pesanan yang sudah masuk tidak terpengaruh.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal',
                style: TextStyle(color: AppColors.primary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (ya == true) {
      t.hapusMenu(widget.idMenu!);
      if (mounted) context.pop();
    }
  }

  // ---------- Komponen kecil ----------

  InputDecoration _dekor(String hint, IconData ikon) {
    OutlineInputBorder garis(Color warna, double lebar) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: warna, width: lebar),
    );
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(ikon, color: AppColors.primary, size: 20),
      filled: true,
      fillColor: AppColors.surface,
      contentPadding:
      const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: garis(AppColors.border, 1),
      focusedBorder: garis(AppColors.primary, 1.6),
      border: garis(AppColors.border, 1),
    );
  }

  Widget _kartu({required Widget child}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _pilKategori(String k) {
    final aktif = _kategori == k;
    return GestureDetector(
      onTap: () => setState(() => _kategori = k),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: aktif ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: aktif ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          k,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: aktif ? Colors.white : AppColors.primary,
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
          8, MediaQuery.of(context).padding.top + 8, 20, 24),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => context.pop(),
            icon: const Icon(Icons.arrow_back, color: Colors.white),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              _edit ? 'Edit menu' : 'Tambah menu',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Layar ----------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          _header(context),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Foto (tempat foto, belum bisa diunggah)
                _kartu(
                  child: Container(
                    height: 110,
                    decoration: BoxDecoration(
                      color: AppColors.placeholder,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: const BoxDecoration(
                            color: AppColors.primarySoft,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.photo_camera_outlined,
                              color: AppColors.primary),
                        ),
                        const SizedBox(height: 8),
                        const Text('Foto menu',
                            style: TextStyle(color: AppColors.muted)),
                      ],
                    ),
                  ),
                ),
                _kartu(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Detail menu',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15)),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _nama,
                        textCapitalization: TextCapitalization.sentences,
                        decoration:
                        _dekor('Nama menu', Icons.restaurant_menu),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _harga,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly
                        ],
                        decoration:
                        _dekor('Harga (Rp)', Icons.payments_outlined),
                      ),
                      const SizedBox(height: 16),
                      const Text('Kategori',
                          style: TextStyle(fontSize: 12, color: AppColors.muted)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: ['Makanan', 'Minuman', 'Snack']
                            .map(_pilKategori)
                            .toList(),
                      ),
                    ],
                  ),
                ),
                if (_edit)
                  _kartu(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Stok tersedia',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15)),
                              const SizedBox(height: 2),
                              Text(
                                _tersedia
                                    ? 'Menu bisa dipesan pembeli'
                                    : 'Menu tampil sebagai Habis',
                                style: const TextStyle(
                                    fontSize: 12, color: AppColors.muted),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _tersedia,
                          activeColor: AppColors.primary,
                          onChanged: (v) => setState(() => _tersedia = v),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: Color(0x1A000000),
              blurRadius: 16,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _simpan,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Simpan',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.bold)),
                ),
              ),
              if (_edit) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: _hapus,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: const BorderSide(color: AppColors.danger),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text('Hapus menu'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}