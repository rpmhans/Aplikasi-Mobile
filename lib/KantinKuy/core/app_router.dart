import 'package:go_router/go_router.dart';
import 'session_state.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/auth/welcome_screen.dart';
import '../features/auth/waiting_verification_screen.dart';
import '../features/admin/admin_dashboard_screen.dart';
import '../features/buyer/buyer_home_screen.dart';
import '../features/buyer/pilih_lokasi_screen.dart';
import '../features/tenant/tenant_home_screen.dart';
import '../features/courier/courier_home_screen.dart';
import '../features/buyer/stan_screen.dart';
import '../features/buyer/cart_screen.dart';
import '../features/buyer/order_sent_screen.dart';
import '../features/buyer/buyer_shell.dart';
import '../features/buyer/tracking_screen.dart';
import '../features/tenant/tenant_order_detail_screen.dart';
import '../features/tenant/tenant_menu_form_screen.dart';
import '../features/tenant/tenant_jam_screen.dart';
import '../features/tenant/tenant_edit_profil_screen.dart';
import '../features/courier/courier_job_detail_screen.dart';
import '../features/courier/courier_withdraw_screen.dart';
import '../features/courier/courier_riwayat_screen.dart';
import '../features/courier/courier_edit_profil_screen.dart';
import '../features/chat/chat_screen.dart';
import '../features/admin/admin_login_screen.dart';
import '../features/admin/admin_dashboard_screen.dart';
import '../features/admin/admin_login_screen.dart';

GoRouter buatRouter(SessionState session) {
  return GoRouter(
    initialLocation: '/welcome',
    refreshListenable: session,
    redirect: (context, state) {
      final lokasi = state.matchedLocation;
      final diHalamanAuth = lokasi == '/welcome' || lokasi == '/login' || lokasi == '/register' || lokasi == '/admin-login';

      // Belum login: hanya boleh di halaman auth.
      // Yang mencoba membuka /admin diarahkan ke login admin.
      if (!session.isLoggedIn) {
        if (diHalamanAuth) return null;
        return lokasi == '/admin' ? '/admin-login' : '/welcome';
      }

      // Tenant/kurir yang belum diverifikasi: tahan di layar menunggu
      // (admin tidak perlu diverifikasi)
      if (session.role != 'buyer' &&
          session.role != 'admin' &&
          !session.isVerified) {
        return lokasi == '/waiting' ? null : '/waiting';
      }

      // Sudah login dan valid: arahkan ke beranda sesuai peran
      final beranda = switch (session.role) {
        'tenant' => '/tenant',
        'courier' => '/courier',
        'admin' => '/admin',
        _ => '/buyer',
      };
      if (diHalamanAuth || lokasi == '/waiting') return beranda;

      // Halaman admin hanya untuk admin (penjaga tampilan saja,
      // keamanan sebenarnya ada di database)
      if (lokasi == '/admin' && session.role != 'admin') return beranda;
      return null;
    },
    routes: [
      GoRoute(
        path: '/welcome',
        builder: (context, _) => WelcomeScreen(
          onMasuk: () => context.go('/login'),
          onDaftar: () => context.go('/register'),
        ),
      ),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),
      GoRoute(path: '/waiting', builder: (_, __) => const WaitingVerificationScreen()),
      GoRoute(path: '/admin', builder: (_, __) => const AdminDashboardScreen()),
      GoRoute(path: '/admin-login', builder: (_, __) => const AdminLoginScreen()),
      GoRoute(
        path: '/buyer',
        builder: (_, state) => BuyerShell(
          tabAwal: int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        path: '/pesanan/:id',
        builder: (_, state) =>
            TrackingScreen(idOrder: state.pathParameters['id']!),
      ),
      GoRoute(path: '/lokasi', builder: (_, __) => const PilihLokasiScreen()),
      GoRoute(path: '/tenant', builder: (_, __) => const TenantHomeScreen()),
      GoRoute(path: '/courier', builder: (_, __) => const CourierHomeScreen()),
      GoRoute(
        path: '/stan/:id',
        builder: (_, state) =>
            StanScreen(idCanteen: state.pathParameters['id']!),
      ),
      GoRoute(path: '/keranjang', builder: (_, __) => const CartScreen()),
      GoRoute(
        path: '/pesanan-terkirim/:id',
        builder: (_, state) =>
            OrderSentScreen(idOrder: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/tenant/pesanan/:id',
        builder: (_, state) =>
            TenantOrderDetailScreen(idOrder: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/tenant/menu/baru',
        builder: (_, __) => const TenantMenuFormScreen(),
      ),
      GoRoute(
        path: '/tenant/menu/:id',
        builder: (_, state) =>
            TenantMenuFormScreen(idMenu: state.pathParameters['id']),
      ),
      GoRoute(path: '/tenant/jam', builder: (_, __) => const TenantJamScreen()),
      GoRoute(
        path: '/tenant/profil/edit',
        builder: (_, __) => const TenantEditProfilScreen(),
      ),
      GoRoute(
        path: '/courier/job/:id',
        builder: (_, state) =>
            CourierJobDetailScreen(idOrder: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/courier/cairkan',
        builder: (_, __) => const CourierWithdrawScreen(),
      ),
      GoRoute(
        path: '/courier/riwayat',
        builder: (_, __) => const CourierRiwayatScreen(),
      ),
      GoRoute(
        path: '/courier/profil/edit',
        builder: (_, __) => const CourierEditProfilScreen(),
      ),
      GoRoute(
        path: '/chat/:idOrder/:room',
        builder: (_, state) => ChatScreen(
          idOrder: state.pathParameters['idOrder']!,
          room: state.pathParameters['room']!,
          judul: state.uri.queryParameters['nama'] ?? 'Chat',
        ),
      ),
    ],

  );
}