import 'dart:ui';
import 'package:flutter/material.dart';
import 'welcome_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const _titles = [
    'Semua pakaianmu,\ndalam sekejap',
    'Sinkronkan belanjaan online\nkamu dalam hitungan detik',
    'Temui Penata Gaya AI\npribadimu',
    'Foto bajumu saat dipakai, AI\nubah jadi rapi',
  ];

  void _goToWelcome() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
    );
  }

  void _nextPage() {
    if (_currentPage < _titles.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    } else {
      _goToWelcome();
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              children: [
                Expanded(
                  flex: 62,
                  child: Stack(
                    children: [
                      ScrollConfiguration(
                        behavior: ScrollConfiguration.of(context).copyWith(
                          dragDevices: {
                            PointerDeviceKind.touch,
                            PointerDeviceKind.mouse,
                            PointerDeviceKind.trackpad,
                          },
                        ),
                        child: PageView(
                          controller: _pageController,
                          onPageChanged: (idx) =>
                              setState(() => _currentPage = idx),
                          children: const [
                            _SlideWardrobePreview(),
                            _SlideSyncShopping(),
                            _SlideAiStylistChat(),
                            _SlideAiCleanPhoto(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 38,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: Text(
                            _titles[_currentPage],
                            key: ValueKey(_currentPage),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 23,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF141414),
                              height: 1.25,
                            ),
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(_titles.length, (idx) {
                            final active = idx == _currentPage;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              width: active ? 10 : 7,
                              height: active ? 10 : 7,
                              decoration: BoxDecoration(
                                color: active
                                    ? const Color(0xFF141414)
                                    : const Color(0xFFC5C9D3),
                                shape: BoxShape.circle,
                              ),
                            );
                          }),
                        ),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _nextPage,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF141414),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              'Lanjut',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SlideBackground extends StatelessWidget {
  final Widget child;
  const _SlideBackground({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF2F5FF), Color(0xFFD7E4FF)],
        ),
      ),
      child: child,
    );
  }
}

class _SlideWardrobePreview extends StatelessWidget {
  const _SlideWardrobePreview();

  @override
  Widget build(BuildContext context) {
    return _SlideBackground(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 36, 28, 0),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            boxShadow: [
              BoxShadow(
                color: Color(0x18000000),
                blurRadius: 20,
                offset: Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Text(
                    'Lemari',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF141414),
                    ),
                  ),
                  Icon(Icons.keyboard_arrow_down, size: 18),
                  Spacer(),
                  Icon(Icons.calendar_today_outlined, size: 18),
                  SizedBox(width: 12),
                  Icon(Icons.notifications_none_outlined, size: 20),
                  SizedBox(width: 10),
                  CircleAvatar(
                    radius: 13,
                    backgroundColor: Color(0xFFFFE0D2),
                    child: Icon(
                      Icons.person,
                      size: 16,
                      color: Color(0xFF8C4A27),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F6FF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.checkroom,
                            size: 15, color: Color(0xFF4C7BFF)),
                        SizedBox(width: 6),
                        Text(
                          '50/50',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF4C7BFF),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Sudah punya 50 pakaian di lemari?\nKamu luar biasa!',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1D2433),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _MiniActionIcon(icon: Icons.show_chart, label: 'Statistik'),
                  _MiniActionIcon(
                      icon: Icons.favorite_border, label: 'Favorit'),
                  _MiniActionIcon(icon: Icons.auto_fix_high, label: 'Rapikan'),
                  _MiniActionIcon(icon: Icons.ios_share, label: 'Berbagi'),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F6FA),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: GridView.count(
                                crossAxisCount: 2,
                                mainAxisSpacing: 6,
                                crossAxisSpacing: 6,
                                physics: const NeverScrollableScrollPhysics(),
                                children: const [
                                  _MiniClothBox(
                                    color: Color(0xFFE5E7EB),
                                    icon: Icons.add,
                                    iconColor: Colors.black54,
                                  ),
                                  _MiniClothBox(
                                    color: Color(0xFFDBEAFE),
                                    icon: Icons.checkroom,
                                    iconColor: Color(0xFF2563EB),
                                  ),
                                  _MiniClothBox(
                                    color: Color(0xFFD1FAE5),
                                    icon: Icons.dry_cleaning,
                                    iconColor: Color(0xFF059669),
                                  ),
                                  _MiniClothBox(
                                    color: Color(0xFF374151),
                                    text: '48+',
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Semua Pakaian',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Text(
                              '50 barang',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0ECFF),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.all(10),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Center(
                                child: Icon(
                                  Icons.landscape_rounded,
                                  size: 48,
                                  color: Color(0xFF4C7BFF),
                                ),
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Koleksi Musim...',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '28 item',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniActionIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  const _MiniActionIcon({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: const Color(0xFFF3F4F6),
          child: Icon(icon, size: 17, color: const Color(0xFF1F2937)),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: Color(0xFF4B5563)),
        ),
      ],
    );
  }
}

class _MiniClothBox extends StatelessWidget {
  final Color color;
  final IconData? icon;
  final Color? iconColor;
  final String? text;

  const _MiniClothBox({
    required this.color,
    this.icon,
    this.iconColor,
    this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Center(
        child: text != null
            ? Text(
                text!,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              )
            : Icon(icon, size: 18, color: iconColor),
      ),
    );
  }
}

class _SlideSyncShopping extends StatelessWidget {
  const _SlideSyncShopping();

  @override
  Widget build(BuildContext context) {
    final icons = [
      Icons.credit_card_outlined,
      Icons.checkroom,
      Icons.shopping_bag_outlined,
      Icons.local_mall_outlined,
      Icons.dry_cleaning,
      Icons.shopping_cart_outlined,
      Icons.inventory_2_outlined,
      Icons.style_outlined,
    ];

    return _SlideBackground(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 28),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Wrap(
              spacing: 14,
              runSpacing: 14,
              alignment: WrapAlignment.center,
              children: icons
                  .map(
                    (ic) => Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        ic,
                        size: 30,
                        color: const Color(0xFF6B93FF),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 22),
          Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF8B80F9), Color(0xFF6359E8)],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x306359E8),
                  blurRadius: 20,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: const Stack(
              alignment: Alignment.center,
              children: [
                Icon(Icons.door_sliding_outlined,
                    size: 58, color: Colors.white),
                Positioned(
                  bottom: 12,
                  right: 12,
                  child: CircleAvatar(
                    radius: 12,
                    backgroundColor: Color(0xFFFFC107),
                    child: Icon(Icons.bolt, size: 15, color: Colors.white),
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

class _SlideAiStylistChat extends StatelessWidget {
  const _SlideAiStylistChat();

  @override
  Widget build(BuildContext context) {
    return _SlideBackground(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 36, 28, 0),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            boxShadow: [
              BoxShadow(
                color: Color(0x18000000),
                blurRadius: 20,
                offset: Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
          child: Column(
            children: [
              const Row(
                children: [
                  Icon(Icons.chevron_left, size: 22),
                  Spacer(),
                  Icon(Icons.chat_bubble, size: 16, color: Color(0xFF4C7BFF)),
                  SizedBox(width: 6),
                  Text(
                    'Chat gaya',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  Spacer(),
                  Icon(Icons.menu, size: 20),
                ],
              ),
              const SizedBox(height: 18),
              const Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _ChatClothCard(
                    color: Color(0xFFF3F4F6),
                    icon: Icons.checkroom,
                    iconColor: Color(0xFF1F2937),
                  ),
                  SizedBox(width: 8),
                  _ChatClothCard(
                    color: Color(0xFFE0ECFF),
                    icon: Icons.dry_cleaning,
                    iconColor: Color(0xFF2563EB),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFAEB4C0),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Text(
                    'Apakah item ini cocok untuk saya?',
                    style: TextStyle(color: Colors.white, fontSize: 12.5),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: 240,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF3E7BFA), Color(0xFF6B93FF)],
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '90% cocok sempurna!',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Warna dan ukurannya sangat cocok untukmu',
                        style: TextStyle(color: Colors.white, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerRight,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFAEB4C0),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Text(
                    'Terima kasih!',
                    style: TextStyle(color: Colors.white, fontSize: 12.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatClothCard extends StatelessWidget {
  final Color color;
  final IconData icon;
  final Color iconColor;
  const _ChatClothCard({
    required this.color,
    required this.icon,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 68,
      height: 76,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Icon(icon, size: 34, color: iconColor),
    );
  }
}

class _SlideAiCleanPhoto extends StatelessWidget {
  const _SlideAiCleanPhoto();

  @override
  Widget build(BuildContext context) {
    return _SlideBackground(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 112,
                height: 154,
                decoration: BoxDecoration(
                  color: const Color(0xFFD6DCE8),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x18000000),
                      blurRadius: 14,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.person_outline,
                        size: 56, color: Color(0xFF4B5563)),
                    SizedBox(height: 8),
                    Text(
                      'Foto Dipakai',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF4B5563),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 156,
                    height: 200,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x20000000),
                          blurRadius: 20,
                          offset: Offset(0, 10),
                        ),
                      ],
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.checkroom_rounded,
                            size: 86, color: Color(0xFFD6CFC2)),
                        SizedBox(height: 10),
                        Text(
                          'Katalog Rapi',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1F2937),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: -12,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x18000000),
                              blurRadius: 8,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'AI',
                              style: TextStyle(
                                color: Color(0xFF3E7BFA),
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                            SizedBox(width: 4),
                            Icon(Icons.auto_fix_high,
                                size: 14, color: Color(0xFF3E7BFA)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
