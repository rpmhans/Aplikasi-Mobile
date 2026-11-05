import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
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
        title: const Text('Hapus menu?'),
        content: const Text(
            'Menu hilang dari katalog pembeli. Pesanan yang sudah masuk tidak terpengaruh.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ya == true) {
      t.hapusMenu(widget.idMenu!);
      if (mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_edit ? 'Edit menu' : 'Tambah menu')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            height: 100,
            decoration: BoxDecoration(
              color: const Color(0xFFFFE9EC),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: const Text('Foto'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nama,
            decoration: const InputDecoration(hintText: 'Nama menu'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _harga,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(hintText: 'Harga (Rp)'),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: ['Makanan', 'Minuman', 'Snack']
                .map((k) => ChoiceChip(
              label: Text(k),
              selected: _kategori == k,
              onSelected: (_) => setState(() => _kategori = k),
            ))
                .toList(),
          ),
          if (_edit) ...[
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Stok tersedia'),
              value: _tersedia,
              onChanged: (v) => setState(() => _tersedia = v),
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ElevatedButton(
                onPressed: _simpan,
                child: const Text('Simpan'),
              ),
              if (_edit) ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48)),
                  onPressed: _hapus,
                  child: const Text('Hapus menu'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}