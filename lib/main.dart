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
import 'KantinKuy/core/supabase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseConfig.init();

  final session = SessionState();
  await session.pulihkanSesi();

  final lokasi = LokasiState();
  await lokasi.muat();

  // Pesanan dimuat saat login dan dihentikan saat logout
  final orders = OrderState();
  void sinkron() {
    if (session.isLoggedIn) {
      orders.mulai();
    } else {
      orders.berhenti();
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
        ChangeNotifierProvider(create: (_) => TenantState()),
        ChangeNotifierProvider(create: (_) => CourierState()),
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