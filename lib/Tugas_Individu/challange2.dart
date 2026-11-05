import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

// =====================================================================
// Challenge 2: Navigasi modern dengan go_router
//   1. Persisten Shell  -> ShellRoute + BottomNavigationBar (3 tab)
//   2. Data Transit     -> push('/detail', extra: ...) dari ListView Katalog
//   3. Boomerang Effect -> await context.push<bool>() lalu pop(isFav)
//   4. Penjaga Gerbang  -> redirect guard untuk tab Profil + halaman Login
// =====================================================================

const hijau = Color(0xFF03AC0E);
const merah = Color(0xFFE53935);

// ---------------------------- DATA -----------------------------------
class Produk {
  final int id;
  final String nama;
  final int harga;
  final IconData ikon;
  final Color warna;
  const Produk(this.id, this.nama, this.harga, this.ikon, this.warna);
}

const daftarProduk = <Produk>[
  Produk(1, 'Jam Tangan Pria Analog Anti Air', 149000, Icons.watch, Colors.blue),
  Produk(2, 'Sepatu Lari Ringan Pria Wanita', 215000, Icons.directions_run,
      Colors.orange),
  Produk(3, 'Headset Bluetooth Bass Super', 89000, Icons.headphones,
      Colors.teal),
  Produk(4, 'Tas Ransel Laptop Anti Air', 129000, Icons.backpack,
      Colors.purple),
  Produk(5, 'Speaker Mini Portable', 99000, Icons.speaker, Colors.pink),
  Produk(6, 'Kacamata Hitam Retro', 59000, Icons.wb_sunny, Colors.amber),
];

// Data yang DIKIRIM ke halaman Detail
class DetailArgs {
  final Produk produk;
  final bool isFavorit;
  const DetailArgs(this.produk, this.isFavorit);
}

// Daftar id produk favorit (disimpan di luar widget supaya tidak hilang
// saat pindah tab, karena ShellRoute mengganti widget di dalam body)
final Set<int> favorit = {};

String rupiah(int n) =>
    'Rp${n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';

// ---------------------------- AUTH -----------------------------------
class AuthNotifier extends ChangeNotifier {
  bool isLoggedIn = false;

  void login() {
    isLoggedIn = true;
    notifyListeners(); // memberi tahu router untuk mengecek ulang redirect
  }

  void logout() {
    isLoggedIn = false;
    notifyListeners();
  }
}

final auth = AuthNotifier();

// ---------------------------- ROUTER ---------------------------------
final router = GoRouter(
  initialLocation: '/home',
  refreshListenable: auth,
  // Penjaga gerbang: dicek setiap kali rute berubah
  redirect: (context, state) {
    final menujuProfil = state.matchedLocation.startsWith('/profil');
    if (!auth.isLoggedIn && menujuProfil) {
      return '/login?redirect=${Uri.encodeComponent(state.uri.toString())}';
    }
    return null; // bebas lewat
  },
  routes: [
    // Cangkang persisten: Bottom Nav tidak hilang saat pindah tab
    ShellRoute(
      builder: (context, state, child) => MainShell(child: child),
      routes: [
        GoRoute(path: '/home', builder: (_, __) => const HomePage()),
        GoRoute(path: '/katalog', builder: (_, __) => const KatalogPage()),
        GoRoute(path: '/profil', builder: (_, __) => const ProfilPage()),
      ],
    ),
    // Di luar shell -> menutupi Bottom Nav (halaman detail penuh)
    GoRoute(
      path: '/detail',
      builder: (_, state) {
        final args = state.extra as DetailArgs?;
        if (args == null) {
          return const Scaffold(
              body: Center(child: Text('Data produk tidak ditemukan')));
        }
        return DetailPage(args: args);
      },
    ),
    GoRoute(
      path: '/login',
      builder: (_, state) =>
          LoginPage(redirectTo: state.uri.queryParameters['redirect']),
    ),
  ],
);

void main() => runApp(MaterialApp.router(
  debugShowCheckedModeBanner: false,
  routerConfig: router,
));

// ---------------------------- SHELL ----------------------------------
class MainShell extends StatelessWidget {
  final Widget child; // isi tab yang sedang aktif
  const MainShell({super.key, required this.child});

  static const tabs = ['/home', '/katalog', '/profil'];

  @override
  Widget build(BuildContext context) {
    final lokasi = GoRouterState.of(context).matchedLocation;
    final index = tabs.indexWhere((t) => lokasi.startsWith(t));

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(child: child),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: index < 0 ? 0 : index,
        selectedItemColor: hijau,
        unselectedItemColor: Colors.grey,
        // go() = pindah tab (bukan menumpuk layar)
        onTap: (i) => context.go(tabs[i]),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(
              icon: Icon(Icons.storefront), label: 'Katalog'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
}

// ---------------------------- TAB 1: HOME ----------------------------
// (tampilan Tokopedia dari challenge 1, diringkas)
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        header(),
        Expanded(
          child: ListView(
            children: [
              banner(),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Text('Rekomendasi untuk Kamu',
                    style:
                    TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 0.68,
                children: [
                  for (final p in daftarProduk.take(4)) kartu(p),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget header() => Container(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
    child: Row(
      children: [
        Expanded(
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade400),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              children: [
                Icon(Icons.search, color: Colors.grey),
                SizedBox(width: 8),
                Text('Cari di Tokopedia',
                    style: TextStyle(color: Colors.grey)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Stack(
          clipBehavior: Clip.none,
          children: [
            const Icon(Icons.notifications_none),
            Positioned(
              top: -4,
              right: -4,
              child: CircleAvatar(
                radius: 8,
                backgroundColor: merah,
                child: const Text('3',
                    style: TextStyle(fontSize: 10, color: Colors.white)),
              ),
            ),
          ],
        ),
        const SizedBox(width: 12),
        const Icon(Icons.shopping_cart_outlined),
      ],
    ),
  );

  Widget banner() => Container(
    height: 130,
    margin: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      gradient: const LinearGradient(colors: [hijau, Color(0xFF7ED957)]),
    ),
    child: const Center(
      child: Text('Promo Gajian!\nDiskon hingga 70%',
          textAlign: TextAlign.center,
          style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold)),
    ),
  );

  Widget kartu(Produk p) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: p.warna.withAlpha(60),
              borderRadius:
              const BorderRadius.vertical(top: Radius.circular(8)),
            ),
            child: Center(child: Icon(p.ikon, size: 48, color: p.warna)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.nama,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 4),
              Text(rupiah(p.harga),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ],
    ),
  );
}

// ---------------------------- TAB 2: KATALOG -------------------------
class KatalogPage extends StatefulWidget {
  const KatalogPage({super.key});

  @override
  State<KatalogPage> createState() => _KatalogPageState();
}

class _KatalogPageState extends State<KatalogPage> {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text('Katalog',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: daftarProduk.length,
            itemBuilder: (context, i) {
              final p = daftarProduk[i];
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: p.warna.withAlpha(60),
                  child: Icon(p.ikon, color: p.warna),
                ),
                title: Text(p.nama, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(rupiah(p.harga)),
                trailing: favorit.contains(p.id)
                    ? const Icon(Icons.favorite, color: merah)
                    : const Icon(Icons.favorite_border, color: Colors.grey),
                onTap: () async {
                  // 2. Data Transit: kirim data lewat extra
                  // 3. Boomerang: await menunggu hasil dari halaman Detail
                  final hasil = await context.push<bool>(
                    '/detail',
                    extra: DetailArgs(p, favorit.contains(p.id)),
                  );
                  if (!mounted || hasil == null) return;
                  setState(() {
                    hasil ? favorit.add(p.id) : favorit.remove(p.id);
                  });
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

// ---------------------------- DETAIL ---------------------------------
class DetailPage extends StatefulWidget {
  final DetailArgs args;
  const DetailPage({super.key, required this.args});

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  late bool isFav = widget.args.isFavorit;

  @override
  Widget build(BuildContext context) {
    final p = widget.args.produk;

    // Supaya tombol back (sistem) juga mengembalikan status favorit
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.pop(isFav);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: () => context.pop(isFav)),
          title: const Text('Detail Produk'),
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: p.warna.withAlpha(60),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(p.ikon, size: 90, color: p.warna),
              ),
              const SizedBox(height: 16),
              Text(p.nama,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(rupiah(p.harga),
                  style: const TextStyle(fontSize: 16, color: hijau)),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => setState(() => isFav = !isFav),
                icon: Icon(isFav ? Icons.favorite : Icons.favorite_border),
                label: Text(isFav ? 'Hapus dari Favorit' : 'Tambah ke Favorit'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------- TAB 3: PROFIL --------------------------
class ProfilPage extends StatelessWidget {
  const ProfilPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircleAvatar(
              radius: 40, child: Icon(Icons.person, size: 40)),
          const SizedBox(height: 12),
          const Text('Halo, Pengguna!',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('Favorit kamu: ${favorit.length} produk'),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              context.go('/home'); // pindah dulu, baru logout
              auth.logout();
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}

// ---------------------------- LOGIN ----------------------------------
class LoginPage extends StatelessWidget {
  final String? redirectTo; // tujuan awal sebelum dihadang guard
  const LoginPage({super.key, this.redirectTo});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_outline, size: 64, color: hijau),
              const SizedBox(height: 12),
              const Text('Login dulu ya',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const Text('Halaman Profil hanya untuk pengguna yang login.'),
              const SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: hijau, foregroundColor: Colors.white),
                onPressed: () {
                  auth.login();
                  context.go(redirectTo ?? '/home'); // lanjut ke tujuan awal
                },
                child: const Text('Login'),
              ),
              TextButton(
                onPressed: () => context.go('/home'),
                child: const Text('Kembali ke Home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}