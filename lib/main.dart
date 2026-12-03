import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'KantinKuy/core/app_theme.dart';
import 'KantinKuy/core/app_router.dart';
import 'KantinKuy/core/session_state.dart';
import 'KantinKuy/core/lokasi_state.dart';
import 'KantinKuy/core/cart_state.dart';
import 'KantinKuy/core/order_state.dart';
import 'KantinKuy/core/tenant_state.dart';
import 'KantinKuy/core/courier_state.dart';
import 'KantinKuy/core/admin_state.dart';
import 'KantinKuy/core/kantin_live.dart';
import 'KantinKuy/core/supabase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseConfig.init();

  final session = SessionState();
  await session.pulihkanSesi();

  final lokasi = LokasiState();
  await lokasi.muat();

  // Pesanan dimuat saat login dan dihentikan saat logout.
  // CourierState ikut hidup hanya untuk akun kurir.
  final orders = OrderState();
  final courier = CourierState();
  final kantin = KantinLive();
  void sinkron() {
    if (session.isLoggedIn) {
      orders.mulai();
      kantin.mulai();
      if (session.role == 'courier') {
        courier.mulai(orders);
      } else {
        courier.berhenti();
      }
    } else {
      orders.berhenti();
      courier.berhenti();
      kantin.berhenti();
    }
  }

  session.addListener(sinkron);
  sinkron();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: session),
        ChangeNotifierProvider.value(value: lokasi),
        ChangeNotifierProvider(create: (_) => CartState()),
        ChangeNotifierProvider.value(value: orders),
        ChangeNotifierProvider.value(value: kantin),
        ChangeNotifierProvider(create: (_) => TenantState()),
        ChangeNotifierProvider.value(value: courier),
        ChangeNotifierProvider(create: (_) => AdminState()),
      ],
      child: const KantinKuyApp(),
    ),
  );
}

class KantinKuyApp extends StatefulWidget {
  const KantinKuyApp({super.key});

  @override
  State<KantinKuyApp> createState() => _KantinKuyAppState();
}

class _KantinKuyAppState extends State<KantinKuyApp> {
  late final _router = buatRouter(context.read<SessionState>());

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: _router,
    );
  }
}