import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/tenant_state.dart';

class TenantJamScreen extends StatefulWidget {
  const TenantJamScreen({super.key});

  @override
  State<TenantJamScreen> createState() => _TenantJamScreenState();
}

class _TenantJamScreenState extends State<TenantJamScreen> {
  late bool _buka;
  late String _jamBuka;
  late String _jamTutup;

  @override
  void initState() {
    super.initState();
    final t = context.read<TenantState>();
    _buka = t.buka;
    _jamBuka = t.jamBuka;
    _jamTutup = t.jamTutup;
  }

  TimeOfDay _parse(String s) {
    final p = s.split('.');
    return TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
  }

  String _fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}.${t.minute.toString().padLeft(2, '0')}';

  Future<void> _pilih(bool buka) async {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Jam operasional')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFFFB3C1)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: SwitchListTile(
              title: const Text('Stan buka sekarang'),
              value: _buka,
              onChanged: (v) => setState(() => _buka = v),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFFFB3C1)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                ListTile(
                  title: const Text('Jam buka'),
                  trailing: Text('$_jamBuka ▾'),
                  onTap: () => _pilih(true),
                ),
                ListTile(
                  title: const Text('Jam tutup'),
                  trailing: Text('$_jamTutup ▾'),
                  onTap: () => _pilih(false),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Di luar jam ini stan tampil Tutup dan tidak menerima pesanan.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton(
            onPressed: () {
              context.read<TenantState>().simpanJam(
                buka: _buka,
                jamBuka: _jamBuka,
                jamTutup: _jamTutup,
              );
              context.pop();
            },
            child: const Text('Simpan'),
          ),
        ),
      ),
    );
  }
}