import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/app_theme.dart';
import '../../core/order_state.dart';
import '../../core/supabase_config.dart';

/// Room chat per pesanan.
/// [room] = 'pembeli_kurir' atau 'tenant_kurir'.
/// [judul] = nama lawan bicara yang ditampilkan di header.
class ChatScreen extends StatefulWidget {
  final String idOrder;
  final String room;
  final String judul;
  const ChatScreen({
    super.key,
    required this.idOrder,
    required this.room,
    this.judul = 'Chat',
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _teks = TextEditingController();
  bool _mengirim = false;

  // widget.idOrder adalah kode pendek (mis. 068EEE) untuk tampilan.
  // Database butuh UUID penuh, jadi dicari dulu dari OrderState.
  String? _idDb;
  Stream<List<Map<String, dynamic>>>? _stream;
  bool _tidakDitemukan = false;

  SupabaseClient get _db => SupabaseConfig.client;
  String? get _uid => _db.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    _siapkan();
  }

  // Cari UUID pesanan. Kalau daftar pesanan belum termuat (misalnya
  // aplikasi baru dibuka), muat dulu sebelum menyerah.
  Future<void> _siapkan() async {
    final orders = context.read<OrderState>();
    String? uuid;

    final sudahUuid =
        widget.idOrder.length == 36 && widget.idOrder.contains('-');
    if (sudahUuid) {
      uuid = widget.idOrder;
    } else {
      uuid = orders.byId(widget.idOrder)?.uuid;
      if (uuid == null) {
        await orders.muat();
        uuid = orders.byId(widget.idOrder)?.uuid;
      }
    }
    if (!mounted) return;

    if (uuid == null) {
      setState(() => _tidakDitemukan = true);
      return;
    }
    final idDb = uuid;
    setState(() {
      _idDb = idDb;
      _stream = _db
          .from('order_messages')
          .stream(primaryKey: ['id'])
          .eq('id_order', idDb)
          .order('dibuat', ascending: true);
    });
  }

  @override
  void dispose() {
    _teks.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    final isi = _teks.text.trim();
    if (isi.isEmpty || _mengirim) return;
    final idDb = _idDb;
    if (idDb == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Pesanan belum siap, coba sebentar lagi.')));
      return;
    }
    setState(() => _mengirim = true);
    _teks.clear();
    try {
      // id_pengirim diisi otomatis oleh database (auth.uid())
      await _db.from('order_messages').insert({
        'id_order': idDb,
        'room': widget.room,
        'isi': isi,
      });
    } catch (e) {
      _teks.text = isi; // kembalikan teks supaya tidak hilang
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal mengirim: $e')));
      }
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  String _jam(dynamic v) {
    final d = DateTime.tryParse('$v')?.toLocal();
    if (d == null) return '';
    return '${d.hour.toString().padLeft(2, '0')}.${d.minute.toString().padLeft(2, '0')}';
  }

  // ---------- Komponen kecil ----------

  Widget _header(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
          8, MediaQuery.of(context).padding.top + 8, 20, 18),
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
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.judul,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Pesanan #${widget.idOrder.length > 8 ? widget.idOrder.substring(0, 8) : widget.idOrder}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _gelembung(Map<String, dynamic> m) {
    final saya = m['id_pengirim'] == _uid;
    final lebarMaks = MediaQuery.of(context).size.width * 0.75;
    return Align(
      alignment: saya ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: lebarMaks),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        decoration: BoxDecoration(
          color: saya ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(saya ? 18 : 4),
            bottomRight: Radius.circular(saya ? 4 : 18),
          ),
          boxShadow: const [
            BoxShadow(
              color: AppColors.shadowSoft,
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${m['isi']}',
              style: TextStyle(
                fontSize: 14,
                color: saya ? Colors.white : AppColors.text,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              _jam(m['dibuat']),
              style: TextStyle(
                fontSize: 10,
                color: saya ? Colors.white70 : AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pesanTengah(IconData ikon, String judul, String ket) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: Icon(ikon, size: 40, color: AppColors.primary),
            ),
            const SizedBox(height: 14),
            Text(judul,
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.text)),
            const SizedBox(height: 4),
            Text(ket,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted)),
          ],
        ),
      ),
    );
  }

  Widget _kolomKirim() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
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
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _teks,
                minLines: 1,
                maxLines: 4,
                maxLength: 1000,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Tulis pesan...',
                  counterText: '',
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18, vertical: 12),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(26),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(26),
                    borderSide:
                    const BorderSide(color: AppColors.primary, width: 1.6),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(26),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 48,
              height: 48,
              child: ElevatedButton(
                onPressed: _mengirim ? null : _kirim,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppColors.primarySoft,
                  elevation: 0,
                  padding: EdgeInsets.zero,
                  shape: const CircleBorder(),
                ),
                child: _mengirim
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.5, color: Colors.white),
                )
                    : const Icon(Icons.send_rounded, size: 20),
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
            child: _tidakDitemukan
                ? _pesanTengah(
              Icons.search_off_rounded,
              'Pesanan tidak ditemukan',
              'Kembali, lalu buka chat dari halaman pesanan lagi.',
            )
                : _stream == null
                ? const Center(
              child:
              CircularProgressIndicator(color: AppColors.primary),
            )
                : StreamBuilder<List<Map<String, dynamic>>>(
              stream: _stream,
              builder: (context, snap) {
                if (snap.hasError) {
                  return _pesanTengah(
                    Icons.wifi_off_rounded,
                    'Chat tidak bisa dimuat',
                    'Periksa koneksi, atau hubungi pengelola kalau terus berulang.',
                  );
                }
                if (!snap.hasData) {
                  return const Center(
                    child:
                    CircularProgressIndicator(color: AppColors.primary),
                  );
                }
                final pesan = snap.data!
                    .where((m) => m['room'] == widget.room)
                    .toList();
                if (pesan.isEmpty) {
                  return _pesanTengah(
                    Icons.chat_bubble_outline,
                    'Belum ada pesan',
                    'Mulai percakapan untuk koordinasi pesanan ini.',
                  );
                }
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: pesan.length,
                  itemBuilder: (context, i) =>
                      _gelembung(pesan[pesan.length - 1 - i]),
                );
              },
            ),
          ),
          _kolomKirim(),
        ],
      ),
    );
  }
}