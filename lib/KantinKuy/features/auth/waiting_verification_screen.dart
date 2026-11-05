import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/session_state.dart';

class WaitingVerificationScreen extends StatelessWidget {
  const WaitingVerificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('KantinKuy')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                height: 72,
                width: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFE9EC),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.access_time, size: 36),
              ),
              const SizedBox(height: 24),
              const Text(
                'Akun sedang diverifikasi',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Pengelola akan memeriksa data kamu. Coba lagi nanti.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 24),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () {
                  // Sementara: pura-pura admin sudah menyetujui
                  final s = context.read<SessionState>();
                  s.masuk(role: s.role!, isVerified: true);
                },
                child: const Text('Segarkan'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => context.read<SessionState>().keluar(),
                child: const Text('Keluar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}