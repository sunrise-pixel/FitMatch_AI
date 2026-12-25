import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:universal_io/universal_io.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'ui/onboarding/onboarding_screen.dart';
import 'data/services/app_data.dart';
import 'data/services/catalog_service.dart';
import 'data/services/auth_service.dart';
import 'data/services/firebase_auth_service.dart';
import 'data/services/session_storage.dart';
import 'data/services/ai_service.dart';
import 'data/services/order_service.dart';
import 'ui/wardrobe/wardrobe_page.dart';
import 'ui/transaction/transaction_page.dart';
import 'screens/virtual_try_on_screen.dart';
import 'ui/profile/profile_page.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) {
    try {
      await dotenv.load(fileName: '.env');
    } catch (_) {
      // The app still works with built-in fallback recommendations.
    }
  }
  await FirebaseAuthService.initialize();
  final restored = await AuthService.instance.restoreSession();
  runApp(FitMatchApp(initialLoggedIn: restored));
}

const ink = Color(0xFF292522);
const cream = Color(0xFFFFF8F2);
const peach = Color(0xFFFFE8DC);
const orange = Color(0xFFB7471D);
const sage = Color(0xFFDCE9D9);

void showCheckoutDialog(BuildContext context, ProductItem product) {
  AppData.I.addToCart(product.id);
  bool submitting = false;
  showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) {
        final data = AppData.I;
        final entries = data.cart.entries.toList();
        return AlertDialog(
          title: const Text('Keranjang & Pembayaran'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (entries.isEmpty) const Text('Keranjang kosong.'),
                ...entries.map((entry) {
                  final item =
                      data.products.firstWhere((p) => p.id == entry.key);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(children: [
                      Expanded(child: Text('${item.title}\nRp${item.price}')),
                      IconButton(
                        onPressed: () {
                          data.setCartQuantity(item.id, entry.value - 1);
                          setDialogState(() {});
                        },
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text('${entry.value}'),
                      IconButton(
                        onPressed: () {
                          data.setCartQuantity(item.id, entry.value + 1);
                          setDialogState(() {});
                        },
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ]),
                  );
                }),
                const Divider(),
                Text('Total pembayaran: Rp${data.cartTotal}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7F1EC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Pembayaran aman melalui Midtrans. Pilih QRIS, transfer, atau metode lain di halaman pembayaran.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Lanjut Belanja')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: orange),
              onPressed: data.cart.isEmpty || submitting
                  ? null
                  : () async {
                      setDialogState(() => submitting = true);
                      try {
                        final cart = Map<String, int>.from(data.cart);
                        final order =
                            await OrderService.instance.checkout(cart);
                        for (final entry in cart.entries) {
                          final matches = data.products
                              .where((candidate) => candidate.id == entry.key);
                          if (matches.isNotEmpty) {
                            matches.first.stock -= entry.value;
                          }
                        }
                        data.clearCart();
                        if (ctx.mounted) Navigator.pop(ctx);

                        final paymentUrl = order.paymentRedirectUrl;
                        final opened = paymentUrl != null &&
                            await launchUrl(
                              Uri.parse(paymentUrl),
                              mode: LaunchMode.externalApplication,
                            );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              opened
                                  ? 'Pesanan dibuat. Selesaikan pembayaran di halaman Midtrans.'
                                  : 'Pesanan dibuat, tetapi halaman Midtrans tidak dapat dibuka. Periksa konfigurasi pembayaran.',
                            ),
                          ),
                        );
                      } catch (error) {
                        setDialogState(() => submitting = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Checkout gagal: ${error.toString().replaceFirst('Exception: ', '')}',
                            ),
                          ),
                        );
                      }
                    },
              child: submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Lanjut ke Pembayaran'),
            ),
          ],
        );
      },
    ),
  );
}

class FitMatchApp extends StatelessWidget {
  const FitMatchApp({super.key, this.initialLoggedIn = false});
  final bool initialLoggedIn;
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'FitMatch AI',
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: cream,
          colorScheme: ColorScheme.fromSeed(seedColor: orange, surface: cream),
          fontFamily: 'Roboto',
          appBarTheme:
              const AppBarTheme(backgroundColor: cream, foregroundColor: ink),
        ),
        home: initialLoggedIn ? const MainShell() : const OnboardingScreen(),
      );
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int index = 0;
  Timer? _catalogRefreshTimer;
  bool _catalogErrorShown = false;

  @override
  void initState() {
    super.initState();
    final savedTab = int.tryParse(readStorage('fitmatch_tab_index') ?? '');
    if (savedTab != null && savedTab >= 0 && savedTab <= 5) {
      index = savedTab;
    }
    _refreshCatalog();
    _catalogRefreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _refreshCatalog(),
    );
  }

  @override
  void dispose() {
    _catalogRefreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _refreshCatalog() async {
    try {
      await CatalogService.instance.refreshProducts();
      _catalogErrorShown = false;
    } catch (error) {
      if (!mounted || _catalogErrorShown) return;
      _catalogErrorShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Katalog online belum tersinkron. Produk lokal tetap tersedia. $error',
            ),
          ),
        );
      });
    }
  }

  List<Widget> get pages => [
        const HomePage(),
        const ExplorePage(),
        VirtualTryOnScreen(
          active: index == 2,
          onBuyViaChat: (productName) {
            setState(() => index = 0);
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChatPage(
                  initialMessage:
                      'Aku tertarik dengan $productName dari Virtual Try-On. Bisa bantu cek detail dan cara membelinya?',
                ),
              ),
            );
          },
        ),
        const ChatPage(),
        const WardrobePage(),
        const TransactionPage(),
      ];
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: IndexedStack(index: index, children: pages),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (v) {
          writeStorage('fitmatch_tab_index', '$v');
          setState(() => index = v);
        },
        backgroundColor: Colors.white,
        indicatorColor: peach,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Beranda'),
          NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore),
              label: 'Explore'),
          NavigationDestination(
              icon: Icon(Icons.auto_awesome_outlined),
              selectedIcon: Icon(Icons.auto_awesome),
              label: 'Try-On'),
          NavigationDestination(
              icon: Icon(Icons.chat_bubble_outline),
              selectedIcon: Icon(Icons.chat_bubble),
              label: 'Chatbot'),
          NavigationDestination(
              icon: Icon(Icons.checkroom_outlined),
              selectedIcon: Icon(Icons.checkroom),
              label: 'Lemari'),
          NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'Transaksi'),
        ],
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _selectedOccasion = 'Semua';
  final List<String> _occasions = [
    'Semua',
    'Kuliah',
    'Nongkrong',
    'Kerja',
    'Formal'
  ];

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppData.I,
      builder: (context, _) {
        final firstName = AppData.I.name.trim().split(RegExp(r'\s+')).first;
        final filteredProducts = _selectedOccasion == 'Semua'
            ? AppData.I.products
            : AppData.I.products.where((p) {
                final q = _selectedOccasion.toLowerCase();
                return p.occasion.toLowerCase() == q ||
                    p.category.toLowerCase() == q ||
                    p.title.toLowerCase().contains(q) ||
                    p.subtitle.toLowerCase().contains(q);
              }).toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
          children: [
            Row(
              children: [
                const CircleAvatar(
                    backgroundColor: peach,
                    child: Icon(Icons.auto_awesome, color: orange)),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('FITMATCH AI',
                          style: TextStyle(
                              fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                      Text('Style that matches you',
                          style:
                              TextStyle(color: Colors.black54, fontSize: 12)),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const ProfilePage())),
                  child: CircleAvatar(
                    backgroundColor: ink,
                    foregroundColor: Colors.white,
                    child: Text(
                      AppData.I.name
                          .trim()
                          .split(RegExp(r'\s+'))
                          .map((e) => e.isEmpty ? '' : e[0])
                          .take(2)
                          .join()
                          .toUpperCase(),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const _LiveWeatherBanner(),
            const SizedBox(height: 22),
            Text('Halo $firstName, saatnya tampil percaya diri!',
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            const Text(
                'Pilih aktivitas di bawah atau geser foto produk untuk detail.',
                style: TextStyle(color: Colors.black54)),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _occasions.map((e) {
                final selected = _selectedOccasion == e;
                return ChoiceChip(
                  label: Text(e),
                  selected: selected,
                  selectedColor: ink,
                  backgroundColor: Colors.white,
                  checkmarkColor: Colors.white,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : ink,
                    fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                  ),
                  onSelected: (_) => setState(() => _selectedOccasion = e),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  bottom: BorderSide(color: Color(0xFFEE4D2D), width: 3),
                ),
              ),
              child: Text(
                _selectedOccasion == 'Semua'
                    ? 'REKOMENDASI'
                    : 'REKOMENDASI • ${_selectedOccasion.toUpperCase()}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFEE4D2D),
                  letterSpacing: 0.6,
                ),
              ),
            ),
            const SizedBox(height: 10),
            if (filteredProducts.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18)),
                child: Column(
                  children: [
                    const Icon(Icons.search_off,
                        size: 36, color: Colors.black38),
                    const SizedBox(height: 8),
                    Text(
                        'Belum ada outfit untuk kategori "$_selectedOccasion".'),
                  ],
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: filteredProducts.length,
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 210,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.58,
                ),
                itemBuilder: (context, idx) {
                  final prod = filteredProducts[idx];
                  return _ShopeeProductCard(
                    product: prod,
                    onBuy: prod.stock > 0
                        ? () => showCheckoutDialog(context, prod)
                        : null,
                  );
                },
              ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                  color: sage, borderRadius: BorderRadius.circular(20)),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Bingung mau pakai apa?',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16)),
                        SizedBox(height: 5),
                        Text(
                            'Ngobrol dengan AI Stylist (API .env) untuk menemukan outfit terbaikmu.',
                            style: TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const ChatPage())),
                    style: FilledButton.styleFrom(backgroundColor: ink),
                    child: const Text('Tanya AI'),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _LiveWeatherBanner extends StatefulWidget {
  const _LiveWeatherBanner();

  @override
  State<_LiveWeatherBanner> createState() => _LiveWeatherBannerState();
}

class _LiveWeatherBannerState extends State<_LiveWeatherBanner> {
  String _city = 'Mendeteksi lokasi...';
  String _temp = '--';
  String _tip = 'Memuat cuaca & rekomendasi outfit...';
  IconData _icon = Icons.wb_sunny_outlined;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchWeather();
  }

  Future<void> _fetchWeather() async {
    setState(() => _loading = true);
    try {
      final locRes = await http
          .get(Uri.parse('https://ipapi.co/json/'))
          .timeout(const Duration(seconds: 6));
      if (locRes.statusCode == 200) {
        final loc = jsonDecode(locRes.body) as Map<String, dynamic>;
        final city = (loc['city'] as String?) ?? 'Lokasi Anda';
        final lat = loc['latitude'];
        final lon = loc['longitude'];

        if (lat != null && lon != null) {
          final wRes = await http
              .get(Uri.parse(
                  'https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon&current_weather=true'))
              .timeout(const Duration(seconds: 6));
          if (wRes.statusCode == 200) {
            final wData = jsonDecode(wRes.body) as Map<String, dynamic>;
            final current = wData['current_weather'] as Map<String, dynamic>;
            final tempVal = (current['temperature'] as num).round();
            final code = (current['weathercode'] as num).toInt();

            if (!mounted) return;
            setState(() {
              _city = city;
              _temp = '$tempVal°C';
              _icon = _iconForCode(code);
              _tip = _tipForWeather(code, tempVal);
              _loading = false;
            });
            return;
          }
        }
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _city = 'Tegal';
      _temp = '29°C';
      _icon = Icons.wb_sunny_outlined;
      _tip = 'Cerah berawan. Pilih outfit yang ringan dan nyaman.';
      _loading = false;
    });
  }

  IconData _iconForCode(int code) {
    if (code >= 51) return Icons.umbrella_outlined;
    if (code >= 2) return Icons.cloud_outlined;
    return Icons.wb_sunny_outlined;
  }

  String _tipForWeather(int code, int temp) {
    if (code >= 51) {
      return 'Potensi hujan. Siapkan jaket anti-air atau outer hangat.';
    }
    if (temp >= 30) {
      return 'Cuaca cukup panas. Pilih bahan katun yang adem & ringan.';
    }
    if (temp <= 22) {
      return 'Udara sejuk. Cocok pakai sweater atau layering ringan.';
    }
    return 'Cerah berawan. Pilih outfit yang ringan dan nyaman.';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: peach,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Icon(_icon, color: orange, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$_city • $_temp',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                Text(
                  _tip,
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _loading ? null : _fetchWeather,
            tooltip: 'Perbarui lokasi & cuaca',
            icon: _loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh, color: orange, size: 20),
          ),
        ],
      ),
    );
  }
}

class _ShopeeProductCard extends StatelessWidget {
  final ProductItem product;
  final VoidCallback? onBuy;
  const _ShopeeProductCard({required this.product, this.onBuy});

  @override
  Widget build(BuildContext context) {
    final imgUrl = product.primaryImage;
    return InkWell(
      onTap: onBuy,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: const Color(0xFFEAEAEA)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 4,
              offset: Offset(0, 1),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  imgUrl.isNotEmpty
                      ? Image.network(
                          imgUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: peach,
                            child: const Icon(Icons.checkroom,
                                size: 40, color: orange),
                          ),
                        )
                      : Container(
                          color: peach,
                          child: const Icon(Icons.checkroom,
                              size: 40, color: orange),
                        ),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 2),
                      color: const Color(0xFFFEEEEA),
                      child: const Text(
                        '-20%',
                        style: TextStyle(
                          color: Color(0xFFEE4D2D),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 6,
                    left: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: const BoxDecoration(
                        color: Color(0xFFEE4D2D),
                        borderRadius:
                            BorderRadius.horizontal(right: Radius.circular(4)),
                      ),
                      child: Text(
                        product.occasion,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        height: 1.25,
                        color: Color(0xFF222222),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        border: Border.all(
                            color: const Color(0xFFEE4D2D), width: 0.7),
                        borderRadius: BorderRadius.circular(2),
                      ),
                      child: const Text(
                        'Garansi Harga Terbaik',
                        style: TextStyle(
                          fontSize: 9,
                          color: Color(0xFFEE4D2D),
                        ),
                      ),
                    ),
                    const Spacer(),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          'Rp${product.price.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFEE4D2D),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'Stok ${product.stock}',
                          style: const TextStyle(
                              fontSize: 10, color: Colors.black54),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    const Row(
                      children: [
                        Icon(Icons.location_on_outlined,
                            size: 11, color: Colors.black45),
                        SizedBox(width: 2),
                        Text(
                          'KOTA JAKARTA',
                          style: TextStyle(
                            fontSize: 9.5,
                            color: Colors.black45,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProductCard extends StatefulWidget {
  final ProductItem product;
  final VoidCallback? onBuy;
  const ProductCard({super.key, required this.product, this.onBuy});

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  int _photoIndex = 0;

  Widget _renderImage(String path, bool isLocal) {
    if (isLocal) {
      return Image.file(
        File(path),
        height: 220,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
            height: 220,
            color: peach,
            child: const Icon(Icons.checkroom, size: 60)),
      );
    }
    return Image.network(
      path,
      height: 220,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
          height: 220,
          color: peach,
          child: const Icon(Icons.checkroom, size: 60)),
    );
  }

  void _saveToWardrobe(BuildContext context, ProductItem p) {
    AppData.I.add(
      Clothing(
        p.title,
        p.category,
        p.occasion,
        imagePath: p.primaryImage,
        isLocalFile: p.isLocalFile,
      ),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text('"${p.title}" berhasil disimpan ke Lemari Virtual!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final photos = [p.primaryImage, p.secondaryImage];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: .04),
              blurRadius: 12,
              offset: const Offset(0, 4)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              SizedBox(
                height: 220,
                child: PageView.builder(
                  itemCount: photos.length,
                  onPageChanged: (idx) => setState(() => _photoIndex = idx),
                  itemBuilder: (_, idx) =>
                      _renderImage(photos[idx], p.isLocalFile),
                ),
              ),
              Positioned(
                left: 12,
                top: 12,
                child: Chip(
                  label: Text('${p.occasion} • Stok: ${p.stock}'),
                  backgroundColor: Colors.white,
                ),
              ),
              Positioned(
                right: 12,
                bottom: 12,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: ink.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(12)),
                  child: Text(
                    _photoIndex == 0 ? 'Foto 1/2 (Utama)' : 'Foto 2/2 (Detail)',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.title,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 17)),
                const SizedBox(height: 4),
                Text(p.subtitle,
                    style:
                        const TextStyle(color: Colors.black54, fontSize: 12)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text('Rp${p.price}',
                        style: const TextStyle(
                            color: orange, fontWeight: FontWeight.bold)),
                    const Spacer(),
                    const Icon(Icons.swipe, color: orange, size: 16),
                    const Text('  Geser foto',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: widget.onBuy,
                        icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                        label: Text(
                            p.stock > 0 ? 'Tambah ke Keranjang' : 'Stok Habis'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      tooltip: 'Simpan ke Lemari',
                      onPressed: () => _saveToWardrobe(context, p),
                      style: IconButton.styleFrom(
                          backgroundColor: peach, foregroundColor: orange),
                      icon: const Icon(Icons.checkroom),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedCategory = 'Semua';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppData.I,
      builder: (context, _) {
        final query = _searchCtrl.text.trim().toLowerCase();
        final filtered = AppData.I.products.where((p) {
          final matchCat = _selectedCategory == 'Semua' ||
              p.category.toLowerCase() == _selectedCategory.toLowerCase() ||
              p.occasion.toLowerCase() == _selectedCategory.toLowerCase();
          final matchSearch = query.isEmpty ||
              p.title.toLowerCase().contains(query) ||
              p.subtitle.toLowerCase().contains(query) ||
              p.category.toLowerCase().contains(query) ||
              p.occasion.toLowerCase().contains(query);
          return matchCat && matchSearch;
        }).toList();

        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text('Explore Fashion',
                style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            const Text('Cari inspirasi dan temukan gaya baru.',
                style: TextStyle(color: Colors.black54)),
            const SizedBox(height: 18),
            TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Cari outfit, warna, atau gaya...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Kategori Gaya',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                if (_selectedCategory != 'Semua')
                  TextButton(
                    onPressed: () =>
                        setState(() => _selectedCategory = 'Semua'),
                    child: const Text('Reset filter',
                        style: TextStyle(color: orange)),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.45,
              children: [
                CategoryTile(
                  'Casual',
                  Icons.weekend_outlined,
                  peach,
                  selected: _selectedCategory == 'Casual',
                  onTap: () => setState(() => _selectedCategory =
                      _selectedCategory == 'Casual' ? 'Semua' : 'Casual'),
                ),
                CategoryTile(
                  'Streetwear',
                  Icons.skateboarding,
                  sage,
                  selected: _selectedCategory == 'Streetwear',
                  onTap: () => setState(() => _selectedCategory =
                      _selectedCategory == 'Streetwear'
                          ? 'Semua'
                          : 'Streetwear'),
                ),
                CategoryTile(
                  'Formal',
                  Icons.business_center_outlined,
                  const Color(0xFFE8E2F4),
                  selected: _selectedCategory == 'Formal',
                  onTap: () => setState(() => _selectedCategory =
                      _selectedCategory == 'Formal' ? 'Semua' : 'Formal'),
                ),
                CategoryTile(
                  'Minimalist',
                  Icons.checkroom,
                  const Color(0xFFFFEFC9),
                  selected: _selectedCategory == 'Minimalist',
                  onTap: () => setState(() => _selectedCategory =
                      _selectedCategory == 'Minimalist'
                          ? 'Semua'
                          : 'Minimalist'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Hasil Explore (${filtered.length})',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            if (filtered.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18)),
                child: const Column(
                  children: [
                    Icon(Icons.search_off, size: 40, color: Colors.black38),
                    SizedBox(height: 8),
                    Text('Outfit yang kamu cari tidak ditemukan.'),
                  ],
                ),
              )
            else
              ...filtered.map(
                (prod) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: ProductCard(
                    product: prod,
                    onBuy: prod.stock > 0
                        ? () => showCheckoutDialog(context, prod)
                        : null,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class CategoryTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback? onTap;

  const CategoryTile(
    this.title,
    this.icon,
    this.color, {
    super.key,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(18),
            border: selected ? Border.all(color: ink, width: 2.5) : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 30, color: ink),
              const SizedBox(height: 8),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
              if (selected)
                const Text('Dipilih',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: orange)),
            ],
          ),
        ),
      );
}

class ChatPage extends StatefulWidget {
  const ChatPage({super.key, this.initialMessage = ''});

  final String initialMessage;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  late final TextEditingController controller;
  final scrollController = ScrollController();
  final ImagePicker _imagePicker = ImagePicker();
  String? _pendingImage;
  List<int>? _pendingImageBytes;
  String _pendingImageMimeType = 'image/jpeg';
  final messages = <Map<String, String>>[
    {
      'from': 'ai',
      'text':
          'Hai! Aku FitBot, asisten fashion kamu. Mau cari outfit untuk aktivitas apa hari ini?'
    },
  ];
  bool _isTyping = false;

  @override
  void initState() {
    super.initState();
    controller = TextEditingController(text: widget.initialMessage);
  }

  Future<void> _pickImage() async {
    try {
      final image = await _imagePicker.pickImage(
          source: ImageSource.gallery, imageQuality: 85);
      if (image != null && mounted) {
        final bytes = await image.readAsBytes();
        final extension = image.name.toLowerCase().split('.').last;
        setState(() {
          _pendingImage = image.path;
          _pendingImageBytes = bytes;
          _pendingImageMimeType = extension == 'png'
              ? 'image/png'
              : (extension == 'webp' ? 'image/webp' : 'image/jpeg');
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Tidak dapat membuka galeri: $e')),
        );
      }
    }
  }

  Future<void> send() async {
    final value = controller.text.trim();
    if ((value.isEmpty && _pendingImage == null) || _isTyping) return;
    final imageForRequest = _pendingImage;
    final imageBytesForRequest = _pendingImageBytes;
    final imageMimeTypeForRequest = _pendingImageMimeType;

    setState(() {
      messages.add({
        'from': 'me',
        'text':
            value.isEmpty ? 'Tolong analisis pakaian pada foto ini.' : value,
        if (imageForRequest != null) 'image': imageForRequest
      });
      controller.clear();
      _pendingImage = null;
      _pendingImageBytes = null;
      _isTyping = true;
    });

    final wardrobeList =
        AppData.I.clothes.map((c) => '${c.name} (${c.color})').toList();
    final catalogList =
        AppData.I.products.map((p) => '${p.title} - Rp${p.price}').toList();

    final aiResponse = await AiService.sendMessage(
        value.isEmpty
            ? 'Analisis foto pakaian ini dan berikan saran padu padan.'
            : value,
        wardrobeList,
        catalogList,
        imageBytes: imageBytesForRequest,
        imageMimeType: imageMimeTypeForRequest);

    if (mounted) {
      setState(() {
        messages.add({'from': 'ai', 'text': aiResponse});
        _isTyping = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scrollController.hasClients) {
          scrollController.animateTo(
            scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    controller.dispose();
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
                child: Row(
                  children: [
                    const CircleAvatar(
                        backgroundColor: peach,
                        child: Icon(Icons.auto_awesome, color: orange)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('FitBot Fashion AI',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 17)),
                          Text(
                            _isTyping
                                ? 'Sedang mengetik...'
                                : 'Asisten fashion FitMatch • Online',
                            style: const TextStyle(
                                color: Colors.green, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(height: 1, color: Colors.black12),
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (_, i) {
                    final m = messages[i];
                    final mine = m['from'] == 'me';
                    return Align(
                      alignment:
                          mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 300),
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: mine ? const Color(0xFFD9FDD3) : Colors.white,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(mine ? 14 : 2),
                            topRight: Radius.circular(mine ? 2 : 14),
                            bottomLeft: const Radius.circular(14),
                            bottomRight: const Radius.circular(14),
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x14000000),
                              blurRadius: 3,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (m['image'] != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: kIsWeb
                                      ? Image.network(m['image']!,
                                          width: 220,
                                          height: 180,
                                          fit: BoxFit.cover)
                                      : Image.file(File(m['image']!),
                                          width: 220,
                                          height: 180,
                                          fit: BoxFit.cover),
                                ),
                              ),
                            if (m['text']!.isNotEmpty)
                              MarkdownBody(
                                data: m['text']!,
                                shrinkWrap: true,
                                styleSheet: MarkdownStyleSheet(
                                  p: const TextStyle(
                                    color: Color(0xFF111B21),
                                    fontSize: 14,
                                    height: 1.5,
                                  ),
                                  strong: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF292522),
                                  ),
                                  em: const TextStyle(
                                    fontStyle: FontStyle.italic,
                                  ),
                                  listBullet: const TextStyle(
                                    color: Color(0xFFB7471D),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 3),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                const Text(
                                  '22:14',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Color(0xFF667781),
                                  ),
                                ),
                                if (mine) ...[
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.done_all,
                                    size: 14,
                                    color: Color(0xFF53BDEB),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (_isTyping)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: LinearProgressIndicator(color: orange),
                ),
              if (_pendingImage != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(children: [
                    const Icon(Icons.image, color: orange),
                    const SizedBox(width: 8),
                    const Expanded(child: Text('Foto siap dianalisis')),
                    IconButton(
                        onPressed: () => setState(() {
                              _pendingImage = null;
                              _pendingImageBytes = null;
                            }),
                        icon: const Icon(Icons.close)),
                  ]),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Row(
                  children: [
                    IconButton(
                        onPressed: _isTyping ? null : _pickImage,
                        icon: const Icon(Icons.add_photo_alternate_outlined,
                            color: orange),
                        tooltip: 'Kirim foto pakaian'),
                    Expanded(
                      child: TextField(
                        controller: controller,
                        onSubmitted: (_) => send(),
                        decoration: InputDecoration(
                          hintText: 'Tanya soal outfit kamu...',
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide.none),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: send,
                      icon: const Icon(Icons.send),
                      style: IconButton.styleFrom(backgroundColor: orange),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}
