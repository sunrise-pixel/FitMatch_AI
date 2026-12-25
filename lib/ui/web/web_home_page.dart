import 'package:flutter/material.dart';
import '../../data/services/app_data.dart';
import '../../main.dart';
import '../auth/login_screen.dart';
import '../auth/register_screen.dart';
import 'seller_login_page.dart';

class WebHomePage extends StatelessWidget {
  const WebHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header (Utility Bar + Search Bar + Trending Tags)
            Container(
              color: Colors.white,
              padding: const EdgeInsets.only(bottom: 14),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1180),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        _UtilityBar(
                          onSellerCentre: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const SellerLoginPage(),
                            ),
                          ),
                          onLogin: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const LoginScreen(),
                            ),
                          ),
                          onRegister: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const RegisterScreen(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        _MainHeader(
                          onSearchTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const LoginScreen(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const _TrendingTags(),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Body Content
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
                  child: Column(
                    children: [
                      const _QuickMenuStrip(),
                      const SizedBox(height: 22),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: peach.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.auto_awesome, size: 13, color: orange),
                            SizedBox(width: 6),
                            Text(
                              'FITMATCH PAYLATER SPESIAL GAJIAN',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                                color: orange,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const _HeroBannerCard(),
                      const SizedBox(height: 22),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const LoginScreen(),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: orange,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 28,
                            vertical: 16,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'AKTIVASI FITMATCH PAYLATER SEKARANG',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.4,
                              ),
                            ),
                            SizedBox(width: 8),
                            Icon(Icons.arrow_forward_rounded, size: 18),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Diawasi & terdaftar resmi. Syarat & ketentuan berlaku.',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 36),
                      const _RecommendedProductsSection(),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UtilityBar extends StatelessWidget {
  final VoidCallback onSellerCentre;
  final VoidCallback onLogin;
  final VoidCallback onRegister;

  const _UtilityBar({
    required this.onSellerCentre,
    required this.onLogin,
    required this.onRegister,
  });

  @override
  Widget build(BuildContext context) {
    const textStyle = TextStyle(fontSize: 11.5, color: Colors.black54);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 720;
          if (isCompact) {
            return Row(
              children: [
                InkWell(
                  onTap: onSellerCentre,
                  child: const Text('Seller Centre', style: textStyle),
                ),
                const _DividerDot(),
                InkWell(
                  onTap: onSellerCentre,
                  child: const Text('Mulai Berjualan', style: textStyle),
                ),
                const Spacer(),
                InkWell(
                  onTap: onRegister,
                  child: const Text(
                    'Daftar',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: ink,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                InkWell(
                  onTap: onLogin,
                  child: const Text(
                    'Masuk',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: orange,
                    ),
                  ),
                ),
              ],
            );
          }
          return Row(
            children: [
              InkWell(
                onTap: onSellerCentre,
                child: const Text('Seller Centre', style: textStyle),
              ),
              const _DividerDot(),
              InkWell(
                onTap: onSellerCentre,
                child: const Text('Mulai Berjualan', style: textStyle),
              ),
              const _DividerDot(),
              const Icon(Icons.smartphone_rounded,
                  size: 13, color: Colors.black45),
              const SizedBox(width: 4),
              const Text('Download App', style: textStyle),
              const Spacer(),
              const Icon(Icons.notifications_none_rounded,
                  size: 14, color: Colors.black54),
              const SizedBox(width: 3),
              const Text('Notifikasi', style: textStyle),
              const SizedBox(width: 14),
              const Icon(Icons.help_outline_rounded,
                  size: 14, color: Colors.black54),
              const SizedBox(width: 3),
              const Text('Bantuan', style: textStyle),
              const SizedBox(width: 14),
              const Icon(Icons.language_rounded,
                  size: 14, color: Colors.black54),
              const SizedBox(width: 3),
              const Text('Bahasa Indonesia', style: textStyle),
              const Icon(Icons.keyboard_arrow_down_rounded,
                  size: 14, color: Colors.black45),
              const _DividerDot(),
              InkWell(
                onTap: onRegister,
                child: const Text(
                  'Daftar',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              InkWell(
                onTap: onLogin,
                child: const Text(
                  'Masuk',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: orange,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DividerDot extends StatelessWidget {
  const _DividerDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10),
      width: 1,
      height: 12,
      color: Colors.black12,
    );
  }
}

class _MainHeader extends StatelessWidget {
  final VoidCallback onSearchTap;

  const _MainHeader({required this.onSearchTap});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 680;
        final gap = isCompact ? 12.0 : 32.0;
        return Row(
          children: [
            Container(
              width: isCompact ? 32 : 36,
              height: isCompact ? 32 : 36,
              decoration: const BoxDecoration(
                color: orange,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.auto_awesome,
                color: Colors.white,
                size: isCompact ? 17 : 20,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'FitMatch AI',
              style: TextStyle(
                fontSize: isCompact ? 16 : 20,
                fontWeight: FontWeight.w900,
                color: ink,
                letterSpacing: -0.3,
              ),
            ),
            SizedBox(width: gap),
            Expanded(
              child: Container(
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF6F2),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: Colors.black12),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 14),
                        child: TextField(
                          decoration: InputDecoration(
                            hintText: 'Cari outfit, gaya OOTD...',
                            hintStyle: TextStyle(
                              fontSize: 12.5,
                              color: Colors.black45,
                            ),
                            border: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(4),
                      child: InkWell(
                        onTap: onSearchTap,
                        borderRadius: BorderRadius.circular(99),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: const BoxDecoration(
                            color: orange,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.search_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(width: gap),
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.black12),
                  ),
                  child: const Icon(
                    Icons.shopping_bag_outlined,
                    color: ink,
                    size: 19,
                  ),
                ),
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: const BoxDecoration(
                      color: orange,
                      shape: BoxShape.circle,
                    ),
                    child: const Text(
                      '2',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _TrendingTags extends StatelessWidget {
  const _TrendingTags();

  @override
  Widget build(BuildContext context) {
    const tags = [
      'Dress Kasual',
      'Blazer Minimalis',
      'Hijab Pashmina',
      'Sepatu Loafers',
      'Celana Linen',
      'Tas Kulit',
    ];
    return Wrap(
      spacing: 16,
      runSpacing: 4,
      alignment: WrapAlignment.center,
      children: tags
          .map(
            (t) => Text(
              t,
              style: const TextStyle(
                fontSize: 11.5,
                color: Colors.black54,
                fontWeight: FontWeight.w500,
              ),
            ),
          )
          .toList(),
    );
  }
}

class _QuickMenuStrip extends StatelessWidget {
  const _QuickMenuStrip();

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.confirmation_number_outlined, 'Voucher FitMatch\nPay'),
      (Icons.percent_rounded, 'Cicilan Fashion 0%'),
      (Icons.style_outlined, 'Belanja Bds. Gaya'),
      (Icons.payments_outlined, 'Cicilan Ringan'),
      (Icons.checkroom_outlined, 'Koleksi Pilihan'),
      (Icons.workspace_premium_outlined, 'FitMatch+ Level'),
      (Icons.auto_awesome_outlined, 'AI Mix & Match'),
      (Icons.qr_code_2_rounded, 'Bayar QRIS'),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 740;
          final colCount = isCompact ? 4 : 8;
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: colCount,
              mainAxisSpacing: 14,
              crossAxisSpacing: 8,
              mainAxisExtent: 88,
            ),
            itemBuilder: (context, index) {
              final item = items[index];
              return Column(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: peach.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(item.$1, color: orange, size: 22),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.$2,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: ink,
                      height: 1.2,
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _HeroBannerCard extends StatelessWidget {
  const _HeroBannerCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 800;

          final leftContent = Padding(
            padding: EdgeInsets.fromLTRB(
              isCompact ? 22 : 36,
              isCompact ? 24 : 34,
              isCompact ? 22 : 28,
              isCompact ? 22 : 34,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: peach.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle, size: 7, color: orange),
                      SizedBox(width: 6),
                      Text(
                        'Promo Eksklusif Bulan Ini',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: ink,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'FitMatch PayLater — Cicilan 0% s.d. 3 Bulan untuk Semua Koleksi OOTD & Brand Lokal',
                  style: TextStyle(
                    fontSize: isCompact ? 22 : 28,
                    fontWeight: FontWeight.w900,
                    color: ink,
                    height: 1.22,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Wujudkan gaya OOTD impianmu hari ini dengan proses aktivasi instan, limit fleksibel, dan bebas biaya cicilan di seluruh kurasi brand lokal pilihan.',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: Colors.black54,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 20),
                if (isCompact)
                  const Column(
                    children: [
                      _FeatureBox(
                        icon: Icons.verified_outlined,
                        title: 'Cicilan 0% Semua Produk',
                        subtitle:
                            'Berlaku untuk tenor 1 hingga 3 bulan tanpa biaya admin tambahan.',
                        filledIconBg: true,
                      ),
                      SizedBox(height: 10),
                      _FeatureBox(
                        icon: Icons.checkroom_outlined,
                        title: 'Kebutuhan Gaya Harian',
                        subtitle:
                            'Dari outfit kerja minimalis hingga busana kasual akhir pekan.',
                        filledIconBg: false,
                      ),
                    ],
                  )
                else
                  const Row(
                    children: [
                      Expanded(
                        child: _FeatureBox(
                          icon: Icons.verified_outlined,
                          title: 'Cicilan 0% Semua Produk',
                          subtitle:
                              'Berlaku untuk tenor 1 hingga 3 bulan tanpa biaya admin tambahan.',
                          filledIconBg: true,
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: _FeatureBox(
                          icon: Icons.checkroom_outlined,
                          title: 'Kebutuhan Gaya Harian',
                          subtitle:
                              'Dari outfit kerja minimalis hingga busana kasual akhir pekan.',
                          filledIconBg: false,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          );

          final rightVisual = Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFFF3EFEA),
                  peach.withValues(alpha: 0.45),
                ],
              ),
            ),
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxWidth: 360),
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFC24E20), Color(0xFF8E3411)],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: orange.withValues(alpha: 0.3),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.auto_awesome,
                                color: Colors.white, size: 16),
                            SizedBox(width: 6),
                            Text(
                              'FitMatch PayLater',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: const Text(
                            '0% Cicilan',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'Limit Tersedia Hingga',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 11.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Rp15.000.000',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Tenor 1 • 3 • 6 Bulan',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Row(
                          children: [
                            Icon(Icons.bolt_rounded,
                                color: Colors.amberAccent, size: 14),
                            SizedBox(width: 2),
                            Text(
                              'Aktivasi 2 Menit',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );

          if (isCompact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [leftContent, rightVisual],
            );
          }

          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: 55, child: leftContent),
                Expanded(flex: 45, child: rightVisual),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _FeatureBox extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool filledIconBg;

  const _FeatureBox({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.filledIconBg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF6F2),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: filledIconBg ? orange : peach,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 18,
              color: filledIconBg ? Colors.white : orange,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: Colors.black54,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RecommendedProductsSection extends StatelessWidget {
  const _RecommendedProductsSection();

  String _formatRupiah(int value) {
    final s = value.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return 'Rp$buf';
  }

  @override
  Widget build(BuildContext context) {
    final loaded = AppData.I.products.take(8).toList();
    final items = loaded.isNotEmpty
        ? loaded
            .map((p) => (
                  title: p.title,
                  category: p.category,
                  price: p.price,
                  stock: p.stock,
                  imageUrl: p.primaryImage,
                ))
            .toList()
        : const [
            (
              title: 'Blazer Minimalis Linen',
              category: 'Outerwear',
              price: 349000,
              stock: 24,
              imageUrl: '',
            ),
            (
              title: 'Dress Kasual Sage',
              category: 'Dress',
              price: 279000,
              stock: 18,
              imageUrl: '',
            ),
            (
              title: 'Celana Linen Wide-Leg',
              category: 'Bawahan',
              price: 229000,
              stock: 32,
              imageUrl: '',
            ),
            (
              title: 'Hijab Pashmina Silk',
              category: 'Aksesoris',
              price: 89000,
              stock: 50,
              imageUrl: '',
            ),
            (
              title: 'Sepatu Loafers Kulit',
              category: 'Sepatu',
              price: 459000,
              stock: 12,
              imageUrl: '',
            ),
            (
              title: 'Tas Kulit Crossbody',
              category: 'Tas',
              price: 319000,
              stock: 15,
              imageUrl: '',
            ),
          ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 22,
              decoration: BoxDecoration(
                color: orange,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Produk Paling Direkomendasikan',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: ink,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: peach.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(99),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.auto_awesome, size: 12, color: orange),
                  SizedBox(width: 4),
                  Text(
                    'Pilihan AI',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: orange,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final crossAxisCount = constraints.maxWidth >= 960
                ? 4
                : constraints.maxWidth >= 660
                    ? 3
                    : 2;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: 0.74,
              ),
              itemBuilder: (context, index) {
                final item = items[index];
                return Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  elevation: 0,
                  child: InkWell(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.black.withValues(alpha: 0.06),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Container(
                              width: double.infinity,
                              color: const Color(0xFFF6EFE8),
                              child: item.imageUrl.isNotEmpty
                                  ? Image.network(
                                      item.imageUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => const Icon(
                                        Icons.checkroom_rounded,
                                        size: 40,
                                        color: orange,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.checkroom_rounded,
                                      size: 40,
                                      color: orange,
                                    ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(11),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: peach.withValues(alpha: 0.6),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    item.category,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      color: orange,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  item.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: ink,
                                    height: 1.25,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        _formatRupiah(item.price),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w900,
                                          color: orange,
                                        ),
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.inventory_2_outlined,
                                          size: 12,
                                          color: Colors.black45,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          '${item.stock}',
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            color: Colors.black54,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}
