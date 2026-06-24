import 'package:flutter/material.dart';

import 'care_plan_screen.dart';
import 'dashboard_screen.dart';
import 'doctors_screen.dart';
import 'profile_screen.dart';
import 'service_detail_screen.dart';
import 'wearable_screen.dart';

const _brand = Color(0xFF4B1FBF);
const _bg = Color(0xFFFAF9FE);
const _ink = Color(0xFF11111A);
const _muted = Color(0xFF828092);
const _line = Color(0xFFE9E6F1);

class AppsScreen extends StatefulWidget {
  const AppsScreen({super.key});

  @override
  State<AppsScreen> createState() => _AppsScreenState();
}

class _AppsScreenState extends State<AppsScreen> {
  int _categoryIndex = 0;

  static const _categories = [
    'All',
    'Labs',
    'Preventive',
    'Wellness',
    'Home Care',
  ];

  final _services = const [
    _Service(
      title: 'HbA1c Blood Test',
      subtitle: 'The gold standard for blood-sugar tracking',
      category: 'Labs',
      badge: 'Arranged for you',
      heroLabel: 'lab - blood sample',
      icon: Icons.science_outlined,
      color: Color(0xFF3E5FB8),
      tint: Color(0xFFE7EDFF),
      featured: true,
    ),
    _Service(
      title: 'Executive Full-Body Screening',
      subtitle: '70+ parameters - cardiac, metabolic, liver, kidney',
      category: 'Preventive',
      badge: 'Included in your plan',
      heroLabel: 'preventive - full body',
      icon: Icons.health_and_safety_outlined,
      color: Color(0xFF168C78),
      tint: Color(0xFFE4F4F1),
      recommended: true,
    ),
    _Service(
      title: 'Wearables',
      subtitle: 'Apple Watch - vitals synced',
      category: 'Wellness',
      badge: 'Connected care',
      heroLabel: 'wearable - vitals',
      icon: Icons.watch_outlined,
      color: Color(0xFF7C3AED),
      tint: Color(0xFFF0EAFF),
    ),
    _Service(
      title: 'Home Health Care',
      subtitle: 'Nursing - physio - home ICU support',
      category: 'Home Care',
      badge: 'Concierge arranged',
      heroLabel: 'home care - nursing',
      icon: Icons.home_outlined,
      color: Color(0xFF4B1FBF),
      tint: Color(0xFFF0EAFF),
    ),
  ];

  List<_Service> get _visibleServices {
    final selected = _categories[_categoryIndex];
    if (selected == 'All') return _services;
    return _services.where((service) => service.category == selected).toList();
  }

  void _openService(_Service service) {
    if (service.title == 'Wearables') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const WearableScreen()),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ServiceDetailScreen(
          title: service.title,
          subtitle: service.subtitle,
          category: service.category,
          badge: service.badge,
          heroLabel: service.heroLabel,
          icon: service.icon,
          color: service.color,
          tint: service.tint,
        ),
      ),
    );
  }

  void _onNavTap(int index) {
    if (index == 0) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
      );
      return;
    }
    if (index == 1) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const CarePlanScreen()),
      );
      return;
    }
    if (index == 2) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const DoctorsScreen(initialTab: 2)),
      );
      return;
    }
    if (index == 4) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const Scaffold(
            backgroundColor: Color(0xFFF8F8FB),
            appBar: _ProfileAppBar(),
            body: SafeArea(child: ProfileScreen()),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final featured = _services.where((service) => service.featured || service.recommended).toList();

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 22, 0, 24),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate.fixed([
                        const _Header(),
                        const SizedBox(height: 26),
                        _CategoryBar(
                          categories: _categories,
                          selectedIndex: _categoryIndex,
                          onSelected: (index) => setState(() => _categoryIndex = index),
                        ),
                        const SizedBox(height: 28),
                        const _SectionTitle('Featured & recommended'),
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 275,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.only(right: 20),
                            itemCount: featured.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 14),
                            itemBuilder: (context, index) {
                              final service = featured[index];
                              return _FeaturedCard(
                                service: service,
                                onTap: () => _openService(service),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 28),
                        const Padding(
                          padding: EdgeInsets.only(right: 20),
                          child: _SectionTitle('All services'),
                        ),
                        const SizedBox(height: 14),
                      ]),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          if (index.isOdd) return const SizedBox(height: 12);
                          final service = _visibleServices[index ~/ 2];
                          return _ServiceTile(
                            service: service,
                            onTap: () => _openService(service),
                          );
                        },
                        childCount: _visibleServices.isEmpty
                            ? 0
                            : _visibleServices.length * 2 - 1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _BottomNav(onTap: _onNavTap),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Services',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 38,
                    fontWeight: FontWeight.w900,
                    height: 1,
                  ),
                ),
                SizedBox(height: 12),
                Text(
                  'Curated, concierge-arranged care',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.search, color: Color(0xFF5F5B6E), size: 30),
            tooltip: 'Search',
          ),
        ],
      ),
    );
  }
}

class _CategoryBar extends StatelessWidget {
  final List<String> categories;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _CategoryBar({
    required this.categories,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(right: 20),
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final selected = selectedIndex == index;
          return GestureDetector(
            onTap: () => onSelected(index),
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              constraints: const BoxConstraints(minWidth: 68),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: selected ? _ink : Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: selected ? _ink : _line, width: 1.2),
              ),
              child: Text(
                categories[index],
                maxLines: 2,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: selected ? Colors.white : _muted,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: Color(0xFF5F5B6E),
        fontSize: 20,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  final _Service service;
  final VoidCallback onTap;

  const _FeaturedCard({required this.service, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 260,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _line),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2E244D).withOpacity(0.08),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 122,
              width: double.infinity,
              child: CustomPaint(
                painter: _PatternPainter(),
                child: Stack(
                  children: [
                    Positioned(
                      top: 16,
                      left: 14,
                      child: _TopLabel(
                        text: service.featured ? 'Featured' : 'Recommended',
                        color: service.featured ? _brand : const Color(0xFF15915D),
                      ),
                    ),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          service.heroLabel,
                          style: const TextStyle(
                            color: _brand,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CategoryBadge(service: service),
                    const SizedBox(height: 14),
                    Text(
                      service.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      service.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        height: 1.35,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        _StatusPill(text: service.badge),
                        const Spacer(),
                        const Icon(Icons.arrow_forward, color: _brand, size: 28),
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

class _ServiceTile extends StatelessWidget {
  final _Service service;
  final VoidCallback onTap;

  const _ServiceTile({required this.service, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        constraints: const BoxConstraints(minHeight: 112),
        padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: _line),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2E244D).withOpacity(0.05),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: service.tint,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(service.icon, color: service.color, size: 30),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    service.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    service.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _StatusPill(text: service.badge),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, color: Color(0xFFC7C3D2), size: 30),
          ],
        ),
      ),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  final _Service service;

  const _CategoryBadge({required this.service});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: service.tint,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(service.icon, color: service.color, size: 16),
          const SizedBox(width: 6),
          Text(
            service.category,
            style: TextStyle(
              color: service.color,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String text;

  const _StatusPill({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 180),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F1FA),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.auto_awesome_outlined,
            color: Color(0xFF6F6B7B),
            size: 15,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF625D70),
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopLabel extends StatelessWidget {
  final String text;
  final Color color;

  const _TopLabel({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 15,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  final ValueChanged<int> onTap;

  const _BottomNav({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.home_outlined, 'Home'),
      (Icons.adjust_outlined, 'Care\nPlan'),
      (Icons.calendar_today_outlined, 'Appts'),
      (Icons.medication_outlined, 'Meds'),
      (Icons.person_outline, 'You'),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: _line)),
      ),
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(items.length, (index) {
          final selected = index == 2;
          return GestureDetector(
            onTap: () => onTap(index),
            behavior: HitTestBehavior.opaque,
            child: SizedBox(
              width: 62,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    items[index].$1,
                    color: selected ? _brand : const Color(0xFFA4A0B2),
                    size: 29,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    items[index].$2,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: selected ? _brand : const Color(0xFFA4A0B2),
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                      height: 1.05,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _ProfileAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _ProfileAppBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      foregroundColor: _ink,
    );
  }
}

class _PatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFF0E7FF),
    );

    final paint = Paint()
      ..color = const Color(0xFFE5D8FA)
      ..strokeWidth = 16;

    for (double x = -size.height; x < size.width + size.height; x += 34) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Service {
  final String title;
  final String subtitle;
  final String category;
  final String badge;
  final String heroLabel;
  final IconData icon;
  final Color color;
  final Color tint;
  final bool featured;
  final bool recommended;

  const _Service({
    required this.title,
    required this.subtitle,
    required this.category,
    required this.badge,
    required this.heroLabel,
    required this.icon,
    required this.color,
    required this.tint,
    this.featured = false,
    this.recommended = false,
  });
}
