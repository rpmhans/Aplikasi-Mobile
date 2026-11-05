import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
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

  void _ajukan() {
    final c = context.read<CourierState>();
    final err = c.cairkan(int.tryParse(_jumlah.text.trim()) ?? 0, _nomor.text);
    if (err != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pencairan diajukan')));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<CourierState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Cairkan saldo')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFFFB3C1)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Saldo tersedia',
                    style: TextStyle(fontSize: 11, color: Colors.grey)),
                Text(rupiah(c.saldo),
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _jumlah,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(hintText: 'Jumlah (Rp)'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _tujuan,
            decoration: const InputDecoration(hintText: 'Tujuan'),
            items: const [
              DropdownMenuItem(value: 'e-wallet', child: Text('E-wallet')),
              DropdownMenuItem(value: 'rekening', child: Text('Rekening bank')),
            ],
            onChanged: (v) => setState(() => _tujuan = v!),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nomor,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(hintText: 'Nomor tujuan'),
          ),
          const SizedBox(height: 8),
          const Text(
            'Batas minimum pencairan Rp10.000 berlaku (asumsi).',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton(
            onPressed: _ajukan,
            child: const Text('Ajukan pencairan'),
          ),
        ),
      ),
    );
  }
}