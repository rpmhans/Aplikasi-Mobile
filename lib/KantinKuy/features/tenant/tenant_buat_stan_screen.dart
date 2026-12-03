import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/session_state.dart';
import '../../core/tenant_state.dart';

/// Muncul otomatis untuk akun tenant yang belum punya stan.
/// Setelah berhasil, TenantState memuat ulang dan tab tenant tampil sendiri.
class TenantBuatStanScreen extends StatefulWidget {
  const TenantBuatStanScreen({super.key});

  @override
  State<TenantBuatStanScreen> createState() => _TenantBuatStanScreenState();
}

class _TenantBuatStanScreenState extends State<TenantBuatStanScreen> {
  final _nama = TextEditingController();
  final _deskripsi = TextEditingController();
  String? _idFaculty;
  String _jamBuka = '07.00';
  String _jamTutup = '16.00';
  List<Map<String, dynamic>> _fakultas = [];
  bool _memuatFakultas = true;
  bool _menyimpan = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _muatFakultas();
  }

  @override
  void dispose() {
    _nama.dispose();
    _deskripsi.dispose();
    super.dispose();
  }

  Future<void> _muatFakultas() async {
    try {
      final data = await context.read<TenantState>().daftarFakultas();
      if (!mounted) return;
      setState(() => _fakultas = data);
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal memuat fakultas: $e');
    } finally {
      if (mounted) setState(() => _memuatFakultas = false);
    }
  }

  TimeOfDay _parse(String s) {
    final p = s.split('.');
    return TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
  }

  String _fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}.${t.minute.toString().padLeft(2, '0')}';

  Future<void> _pilihJam(bool buka) async {
    final hasil = await showTimePicker(
      context: context,
      initialTime: _parse(buka ? _jamBuka : _jamTutup),
    );
    if (hasil == null) return;
    setState(() {
      if (buka) {
        _jamBuka = _fmt(hasil);
      } else {
        _jamTutup = _fmt(hasil);
      }
    });
  }

  Future<void> _buat() async {
    final nama = _nama.text.trim();
    if (nama.isEmpty) {
      setState(() => _error = 'Nama stan tidak boleh kosong');
      return;
    }
    if (_idFaculty == null) {
      setState(() => _error = 'Pilih fakultas tempat stanmu berada');
      return;
    }
    setState(() {
      _menyimpan = true;
      _error = null;
    });
    final err = await context.read<TenantState>().buatStan(
      nama: nama,
      deskripsi: _deskripsi.text.trim(),
      idFaculty: _idFaculty!,
      jamBuka: _jamBuka,
      jamTutup: _jamTutup,
    );
    // Kalau berhasil, layar ini diganti tab tenant oleh TenantHomeScreen
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _menyimpan = false;
        _error = err;
      });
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

  Widget _pilJam(String label, String jam, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style:
                  const TextStyle(fontSize: 11, color: AppColors.muted)),
              Row(
                children: [
                  Text(
                    jam,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  const Spacer(),
                  const Icon(Icons.keyboard_arrow_down,
                      size: 18, color: AppColors.primary),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
          20, MediaQuery.of(context).padding.top + 16, 20, 24),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: Colors.white24,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.storefront_outlined, color: Colors.white),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Buat stanmu',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Isi data stan untuk mulai berjualan',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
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
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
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
                      TextField(
                        controller: _nama,
                        textCapitalization: TextCapitalization.words,
                        decoration:
                        _dekor('Nama stan', Icons.storefront_outlined),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _deskripsi,
                        maxLines: 2,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: _dekor(
                            'Deskripsi (opsional)', Icons.notes_outlined),
                      ),
                      const SizedBox(height: 14),
                      if (_memuatFakultas)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          child: Center(
                            child: SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: AppColors.primary),
                            ),
                          ),
                        )
                      else
                        DropdownButtonFormField<String>(
                          value: _idFaculty,
                          isExpanded: true,
                          decoration: _dekor(
                              'Fakultas', Icons.school_outlined),
                          items: _fakultas
                              .map((f) => DropdownMenuItem<String>(
                            value: '${f['id_faculty']}',
                            child: Text('${f['nama']}'),
                          ))
                              .toList(),
                          onChanged: (v) => setState(() => _idFaculty = v),
                        ),
                      const SizedBox(height: 16),
                      const Text('Jam operasional',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.muted)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _pilJam('Jam buka', _jamBuka, () => _pilihJam(true)),
                          const SizedBox(width: 10),
                          _pilJam(
                              'Jam tutup', _jamTutup, () => _pilihJam(false)),
                        ],
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        Text(_error!,
                            style: const TextStyle(color: AppColors.danger)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline,
                          size: 18, color: AppColors.primary),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Stan baru berstatus menunggu verifikasi admin. Stanmu baru tampil ke pembeli setelah diverifikasi. Menu bisa kamu siapkan lebih dulu.',
                          style:
                          TextStyle(fontSize: 12, color: AppColors.text),
                        ),
                      ),
                    ],
                  ),
                ),
                Center(
                  child: TextButton(
                    onPressed: () => context.read<SessionState>().keluar(),
                    child: const Text('Keluar',
                        style: TextStyle(color: AppColors.danger)),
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
          color: AppColors.surface,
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
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _menyimpan ? null : _buat,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.primarySoft,
                elevation: 0,
                shape: const StadiumBorder(),
              ),
              child: _menyimpan
                  ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2.5, color: Colors.white),
              )
                  : const Text('Buat stan',
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold)),
            ),
          ),
        ),
      ),
    );
  }
}