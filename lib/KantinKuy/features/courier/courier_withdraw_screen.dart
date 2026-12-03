import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/courier_state.dart';
import '../../core/format.dart';

class CourierWithdrawScreen extends StatefulWidget {
  const CourierWithdrawScreen({super.key});

  @override
  State<CourierWithdrawScreen> createState() => _CourierWithdrawScreenState();
}

class _CourierWithdrawScreenState extends State<CourierWithdrawScreen> {
  final _jumlah = TextEditingController();
  final _nomor = TextEditingController();
  late String _tujuan;
  bool _proses = false;

  @override
  void initState() {
    super.initState();
    _tujuan = context.read<CourierState>().tujuan;
  }

  @override
  void dispose() {
    _jumlah.dispose();
    _nomor.dispose();
    super.dispose();
  }

  Future<void> _ajukan() async {
    if (_proses) return;
    final c = context.read<CourierState>();
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);

    setState(() => _proses = true);
    final err =
    await c.cairkan(int.tryParse(_jumlah.text.trim()) ?? 0, _nomor.text);
    if (!mounted) return;
    setState(() => _proses = false);

    if (err != null) {
      messenger.showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    messenger.showSnackBar(
        const SnackBar(content: Text('Pencairan diajukan')));
    router.pop();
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

  Widget _header(BuildContext context, CourierState c) {
    final bisaKembali = context.canPop();
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
          bisaKembali ? 8 : 20,
          MediaQuery.of(context).padding.top + (bisaKembali ? 8 : 16),
          20,
          26),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (bisaKembali)
                IconButton(
                  onPressed: () => context.pop(),
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                ),
              const Expanded(
                child: Text(
                  'Cairkan saldo',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: EdgeInsets.only(left: bisaKembali ? 16 : 0, top: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Saldo tersedia',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(
                  rupiah(c.saldo),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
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
    final c = context.watch<CourierState>();
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          _header(context, c),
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
                      const Text(
                        'Detail pencairan',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _jumlah,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly
                        ],
                        decoration:
                        _dekor('Jumlah (Rp)', Icons.payments_outlined),
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: _tujuan,
                        isExpanded: true,
                        decoration: _dekor(
                            'Tujuan', Icons.account_balance_wallet_outlined),
                        items: const [
                          DropdownMenuItem(
                              value: 'e-wallet', child: Text('E-wallet')),
                          DropdownMenuItem(
                              value: 'rekening',
                              child: Text('Rekening bank')),
                        ],
                        onChanged: (v) => setState(() => _tujuan = v!),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _nomor,
                        keyboardType: TextInputType.number,
                        decoration:
                        _dekor('Nomor tujuan', Icons.pin_outlined),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    'Batas minimum pencairan Rp10.000 berlaku (asumsi).',
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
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
              onPressed: _proses ? null : _ajukan,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: const StadiumBorder(),
              ),
              child: _proses
                  ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2.5, color: Colors.white),
              )
                  : const Text('Ajukan pencairan',
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold)),
            ),
          ),
        ),
      ),
    );
  }
}