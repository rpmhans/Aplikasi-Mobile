import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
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

  // Foto: _fotoUrl = foto yang sudah tersimpan, _fotoBaru = foto yang baru dipilih
  String? _fotoUrl;
  Uint8List? _fotoBaru;
  bool _menyimpan = false;

  bool get _edit => widget.idMenu != null;

  @override
  void initState() {
    super.initState();
    if (_edit) {
      final t = context.read<TenantState>();
      final m = t.menuById(widget.idMenu!);
      if (m != null) {
        _nama.text = m.nama;
        _harga.text = m.harga.toString();
        _kategori = m.kategori;
        _tersedia = m.tersedia;
      }
      // Foto lama dibaca terpisah dari database
      t.fotoMenu(widget.idMenu!).then((url) {
        if (mounted) setState(() => _fotoUrl = url);
      });
    }
  }

  @override
  void dispose() {
    _nama.dispose();
    _harga.dispose();
    super.dispose();
  }

  // Pilih foto dari galeri atau kamera. Fotonya dikecilkan dulu (maks 1000 px)
  // supaya unggahan cepat dan hemat kuota.
  Future<void> _pilihFoto() async {
    final sumber = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined,
                  color: AppColors.primary),
              title: const Text('Pilih dari galeri'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined,
                  color: AppColors.primary),
              title: const Text('Ambil foto'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (sumber == null) return;

    try {
      final x = await ImagePicker().pickImage(
        source: sumber,
        maxWidth: 1000,
        maxHeight: 1000,
        imageQuality: 80,
      );
      if (x == null) return;
      final bytes = await x.readAsBytes();
      if (!mounted) return;
      setState(() => _fotoBaru = bytes);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Foto tidak bisa dibuka. Coba lagi.')));
    }
  }

  Future<void> _simpan() async {
    final nama = _nama.text.trim();
    final harga = int.tryParse(_harga.text.trim()) ?? 0;
    if (nama.isEmpty || harga <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Isi nama dan harga dengan benar')));
      return;
    }
    final t = context.read<TenantState>();
    setState(() => _menyimpan = true);
    final err = _edit
        ? await t.ubahMenu(widget.idMenu!,
        nama: nama,
        harga: harga,
        kategori: _kategori,
        tersedia: _tersedia,
        foto: _fotoBaru)
        : await t.tambahMenu(
        nama: nama,
        harga: harga,
        kategori: _kategori,
        foto: _fotoBaru);
    if (!mounted) return;
    setState(() => _menyimpan = false);
    if (err != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(err)));
      // Menu sudah tersimpan, hanya fotonya yang gagal: tutup layar supaya
      // menu yang sama tidak tersimpan dua kali.
      if (err.startsWith(TenantState.awalanFotoGagal)) context.pop();
      return;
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
      final err = await t.hapusMenu(widget.idMenu!);
      if (!mounted) return;
      if (err != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(err)));
        return;
      }
      context.pop();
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
            color: AppColors.shadowSoft,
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

  // Isi kotak foto kalau belum ada foto
  Widget _fotoKosong() {
    return Column(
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
        const Text('Ketuk untuk menambah foto menu',
            style: TextStyle(color: AppColors.muted)),
      ],
    );
  }

  Widget _kotakFoto() {
    Widget isi;
    bool adaFoto = true;
    if (_fotoBaru != null) {
      isi = Image.memory(_fotoBaru!,
          fit: BoxFit.cover, width: double.infinity, height: double.infinity);
    } else if (_fotoUrl != null && _fotoUrl!.isNotEmpty) {
      isi = Image.network(
        _fotoUrl!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => Center(child: _fotoKosong()),
      );
    } else {
      adaFoto = false;
      isi = Center(child: _fotoKosong());
    }

    return GestureDetector(
      onTap: _menyimpan ? null : _pilihFoto,
      child: Container(
        height: 170,
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.placeholder,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            isi,
            if (adaFoto)
              Positioned(
                right: 10,
                bottom: 10,
                child: Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.photo_camera_outlined,
                          color: Colors.white, size: 16),
                      SizedBox(width: 6),
                      Text('Ganti foto',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
          ],
        ),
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
                _kartu(child: _kotakFoto()),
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
              color: AppColors.shadowSoft2,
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
                  onPressed: _menyimpan ? null : _simpan,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppColors.border,
                    elevation: 0,
                    shape: const StadiumBorder(),
                  ),
                  child: _menyimpan
                      ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                      : const Text('Simpan',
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
                    onPressed: _menyimpan ? null : _hapus,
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