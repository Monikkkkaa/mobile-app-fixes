import 'package:flutter/material.dart';

import '../core/services/auth_service.dart';
import 'app_bottom_nav.dart';
import 'apps_screen.dart';
import 'dashboard_screen.dart';
import 'doctors_screen.dart';
import 'notification_screen.dart';
import 'profile_screen.dart';

const _brand = Color(0xFF5B2EC6);
const _ink = Color(0xFF11111A);
const _muted = Color(0xFF8B8798);
const _bg = Color(0xFFF8F7FB);
const _line = Color(0xFFE9E6F1);

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  void _open(BuildContext context, Widget screen, {bool replace = false}) {
    final route = MaterialPageRoute(builder: (_) => screen);
    if (replace) {
      Navigator.pushReplacement(context, route);
    } else {
      Navigator.push(context, route);
    }
  }

  void _showPlaceholder(BuildContext context, String title, IconData icon) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _MenuPlaceholderScreen(title: title, icon: icon),
      ),
    );
  }

  void _onNavTap(BuildContext context, int index) {
    if (index == appNavHome) {
      _open(context, const DashboardScreen(), replace: true);
    } else if (index == appNavAppointments) {
      _open(context, const DoctorsScreen(initialTab: 2), replace: true);
    } else if (index == appNavServices) {
      _open(context, const AppsScreen(), replace: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = AuthService.instance.userName;
    final initials = _initials(name);

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
                children: [
                  _MenuHeader(initials: initials),
                  const SizedBox(height: 16),
                  const _AskSageBanner(),
                  const SizedBox(height: 12),
                  const _UpcomingCard(),
                  const SizedBox(height: 12),
                  const _VitalsRow(),
                  const SizedBox(height: 12),
                  const _PrioritiesCard(),
                  const SizedBox(height: 12),
                  const _GoalsCard(),
                  const SizedBox(height: 12),
                  const _MedicationCard(),
                  const SizedBox(height: 24),
                  const _SectionLabel('Everything else'),
                  const SizedBox(height: 10),
                  _MenuGrid(
                    items: [
                      _MenuTileData(
                        icon: Icons.science_outlined,
                        iconColor: const Color(0xFF188EA2),
                        iconBg: const Color(0xFFE6F5F7),
                        title: 'Lab results',
                        subtitle: 'HbA1c 8.2% · 01 Jun',
                        onTap: () => _showPlaceholder(
                          context,
                          'Lab results',
                          Icons.science_outlined,
                        ),
                      ),
                      _MenuTileData(
                        icon: Icons.description_outlined,
                        iconColor: const Color(0xFF777988),
                        iconBg: const Color(0xFFF0F0F3),
                        title: 'Health records',
                        subtitle: 'ABHA linked',
                        onTap: () => _showPlaceholder(
                          context,
                          'Health records',
                          Icons.description_outlined,
                        ),
                      ),
                      _MenuTileData(
                        icon: Icons.explore_outlined,
                        iconColor: const Color(0xFFA343A8),
                        iconBg: const Color(0xFFF5EAF7),
                        title: 'Book a service',
                        subtitle: 'Home visits, diagnostics, more',
                        onTap: () => _open(context, const AppsScreen()),
                      ),
                      _MenuTileData(
                        icon: Icons.medical_services_outlined,
                        iconColor: const Color(0xFF229A6F),
                        iconBg: const Color(0xFFE8F7F1),
                        title: 'My care team',
                        subtitle: 'Amit Patel · care manager',
                        onTap: () =>
                            _open(context, const DoctorsScreen(initialTab: 1)),
                      ),
                      _MenuTileData(
                        icon: Icons.group_outlined,
                        iconColor: const Color(0xFFC07B18),
                        iconBg: const Color(0xFFF7F0E7),
                        title: 'Family',
                        subtitle: '4 members',
                        onTap: () => _showPlaceholder(
                          context,
                          'Family',
                          Icons.group_outlined,
                        ),
                      ),
                      _MenuTileData(
                        icon: Icons.notifications_none_outlined,
                        iconColor: const Color(0xFFC58017),
                        iconBg: const Color(0xFFFFF3DF),
                        title: 'Notifications',
                        subtitle: 'Reminders & alerts',
                        badge: '4',
                        onTap: () =>
                            _open(context, const NotificationScreen()),
                      ),
                      _MenuTileData(
                        icon: Icons.star_border_rounded,
                        iconColor: _brand,
                        iconBg: const Color(0xFFF0EAFB),
                        title: 'Membership',
                        subtitle: 'Beyond Black',
                        onTap: () => _showPlaceholder(
                          context,
                          'Membership',
                          Icons.star_border_rounded,
                        ),
                      ),
                      _MenuTileData(
                        icon: Icons.settings_outlined,
                        iconColor: const Color(0xFF777988),
                        iconBg: const Color(0xFFF0F0F3),
                        title: 'Settings',
                        subtitle: 'Privacy, language, devices',
                        onTap: () => _open(
                          context,
                          const Scaffold(
                            backgroundColor: Color(0xFFF8F8FB),
                            body: SafeArea(child: ProfileScreen()),
                          ),
                        ),
                      ),
                      _MenuTileData(
                        icon: Icons.chat_bubble_outline_rounded,
                        iconColor: const Color(0xFF777988),
                        iconBg: const Color(0xFFF0F0F3),
                        title: 'Help & support',
                        subtitle: '24/7 concierge',
                        onTap: () => _showPlaceholder(
                          context,
                          'Help & support',
                          Icons.chat_bubble_outline_rounded,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            AppBottomNav(
              selectedIndex: appNavMore,
              activeColor: _brand,
              inactiveColor: const Color(0xFFA4A0B2),
              borderColor: _line,
              onTap: (index) => _onNavTap(context, index),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuHeader extends StatelessWidget {
  final String initials;

  const _MenuHeader({required this.initials});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Good morning',
                style: TextStyle(
                  color: Color(0xFFA5A1AE),
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Menu',
                style: TextStyle(
                  color: _ink,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
            ],
          ),
        ),
        _CircleIconButton(icon: Icons.search, onTap: () {}),
        const SizedBox(width: 10),
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFF4F2FA),
                shape: BoxShape.circle,
                border: Border.all(color: _line),
              ),
              child: Text(
                initials,
                style: const TextStyle(
                  color: _brand,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            Positioned(
              right: 1,
              bottom: 1,
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: _ink,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AskSageBanner extends StatelessWidget {
  const _AskSageBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 74,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: _brand,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(Icons.auto_awesome, color: Colors.white),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Flexible(
                      child: Text(
                        'Ask Sage',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.24),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'COMING SOON',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                const Text(
                  'Your 24/7 health concierge',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Color(0xFFE7DDFE),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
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

class _UpcomingCard extends StatelessWidget {
  const _UpcomingCard();

  @override
  Widget build(BuildContext context) {
    return _Panel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 13, 16, 10),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Upcoming',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {},
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    foregroundColor: _brand,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'See all',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _line),
          const _UpcomingRow(
            icon: Icons.videocam_outlined,
            iconColor: Color(0xFF4F73C8),
            iconBg: Color(0xFFEAF0FF),
            label: 'Appointment',
            title: 'Dr. Mehta · Cardiology',
            subtitle: 'Thu, 26 Jun · 11:00',
            action: 'Join',
          ),
          const Divider(height: 1, color: _line),
          const _UpcomingRow(
            icon: Icons.home_outlined,
            iconColor: Color(0xFF269B70),
            iconBg: Color(0xFFE9F8F0),
            label: 'Home visit',
            title: 'Phlebotomy · blood draw',
            subtitle: 'Sat, 28 Jun · 09:30',
            action: 'Details',
          ),
        ],
      ),
    );
  }
}

class _UpcomingRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String label;
  final String title;
  final String subtitle;
  final String action;

  const _UpcomingRow({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.title,
    required this.subtitle,
    required this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          _SoftIcon(icon: icon, iconColor: iconColor, iconBg: iconBg),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: const TextStyle(
                    color: Color(0xFFA7A3B0),
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF7EAFE),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              action,
              style: const TextStyle(
                color: _brand,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VitalsRow extends StatelessWidget {
  const _VitalsRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: const [
        Expanded(
          child: _VitalCard(
            icon: Icons.monitor_heart_outlined,
            iconColor: Color(0xFF20965F),
            value: '6,240',
            label: 'Steps',
          ),
        ),
        SizedBox(width: 8),
        Expanded(
          child: _VitalCard(
            icon: Icons.favorite_border,
            iconColor: Color(0xFFD03C3C),
            value: '72',
            label: 'bpm',
            sublabel: 'Heart rate',
          ),
        ),
        SizedBox(width: 8),
        Expanded(
          child: _VitalCard(
            icon: Icons.dark_mode_outlined,
            iconColor: Color(0xFF3C58B8),
            value: '7h 20m',
            label: 'Sleep',
          ),
        ),
        SizedBox(width: 8),
        Expanded(child: _CustomizeCard()),
      ],
    );
  }
}

class _VitalCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;
  final String? sublabel;

  const _VitalCard({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
    this.sublabel,
  });

  @override
  Widget build(BuildContext context) {
    return _Panel(
      height: 95,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 19),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: const TextStyle(
                color: _ink,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sublabel ?? label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _muted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomizeCard extends StatelessWidget {
  const _CustomizeCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 95,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.52),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _line, style: BorderStyle.solid),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add, color: Color(0xFFA7A3B0), size: 24),
          SizedBox(height: 11),
          Text(
            'Customize',
            style: TextStyle(
              color: _muted,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _PrioritiesCard extends StatelessWidget {
  const _PrioritiesCard();

  @override
  Widget build(BuildContext context) {
    return const _Panel(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        children: [
          Row(
            children: [
              _SoftIcon(
                icon: Icons.track_changes,
                iconColor: _brand,
                iconBg: Color(0xFFF0EAFB),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  "Today's priorities",
                  style: TextStyle(
                    color: _ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              _ProgressRing(text: '62%'),
              SizedBox(width: 8),
              Text(
                'Plan',
                style: TextStyle(
                  color: _brand,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          SizedBox(height: 14),
          _ProgressLine(
            label: 'Activity',
            value: '6,200 / 8,000 steps',
            progress: .78,
            color: Color(0xFF20965F),
          ),
          SizedBox(height: 10),
          _ProgressLine(
            label: 'Blood sugar logs',
            value: '1 of 2 logged today',
            progress: .50,
            color: Color(0xFF2E73E6),
          ),
          SizedBox(height: 10),
          _ProgressLine(
            label: 'Medication',
            value: '1 of 2 taken',
            progress: .50,
            color: _brand,
          ),
        ],
      ),
    );
  }
}

class _GoalsCard extends StatelessWidget {
  const _GoalsCard();

  @override
  Widget build(BuildContext context) {
    return _Panel(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
      child: Column(
        children: [
          Row(
            children: [
              const _SoftIcon(
                icon: Icons.flag_outlined,
                iconColor: Color(0xFFAF7418),
                iconBg: Color(0xFFF7F0E7),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Long-term goals',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              TextButton(
                onPressed: () {},
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact,
                  foregroundColor: _brand,
                ),
                child: const Text(
                  'View',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const _ProgressLine(
            label: 'Lower HbA1c to 6.5%',
            value: '8.2% now · target Dec',
            progress: .34,
            color: Color(0xFFC93636),
          ),
          const SizedBox(height: 11),
          const _ProgressLine(
            label: 'Reach 75 kg',
            value: '79 → 75 kg',
            progress: .62,
            color: Color(0xFFA56610),
          ),
        ],
      ),
    );
  }
}

class _MedicationCard extends StatelessWidget {
  const _MedicationCard();

  @override
  Widget build(BuildContext context) {
    return _Panel(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
      child: Column(
        children: [
          Row(
            children: [
              const _SoftIcon(
                icon: Icons.attach_file,
                iconColor: Color(0xFF2F73E7),
                iconBg: Color(0xFFEAF1FF),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Medications',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1D9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  '2 due',
                  style: TextStyle(
                    color: Color(0xFFB26D10),
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'All',
                style: TextStyle(
                  color: _brand,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          const _MedicationRow(
            dotColor: Color(0xFFC17A12),
            title: 'Metformin',
            subtitle: '500 mg · after breakfast',
            time: '08:00',
            timeColor: Color(0xFFC17A12),
          ),
          const Divider(height: 22, color: _line),
          const _MedicationRow(
            dotColor: Color(0xFFD4D0DB),
            title: 'Atorvastatin',
            subtitle: '10 mg · after dinner',
            time: '21:00',
            timeColor: _muted,
          ),
        ],
      ),
    );
  }
}

class _MedicationRow extends StatelessWidget {
  final Color dotColor;
  final String title;
  final String subtitle;
  final String time;
  final Color timeColor;

  const _MedicationRow({
    required this.dotColor,
    required this.title,
    required this.subtitle,
    required this.time,
    required this.timeColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Text(
          time,
          style: TextStyle(
            color: timeColor,
            fontSize: 13,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _MenuGrid extends StatelessWidget {
  final List<_MenuTileData> items;

  const _MenuGrid({required this.items});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.55,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) => _MenuTile(data: items[index]),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final _MenuTileData data;

  const _MenuTile({required this.data});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: data.onTap,
      behavior: HitTestBehavior.opaque,
      child: _Panel(
        padding: const EdgeInsets.all(14),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SoftIcon(
                  icon: data.icon,
                  iconColor: data.iconColor,
                  iconBg: data.iconBg,
                ),
                const Spacer(),
                Text(
                  data.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  data.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    height: 1.12,
                  ),
                ),
              ],
            ),
            if (data.badge != null)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE1DE),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    data.badge!,
                    style: const TextStyle(
                      color: Color(0xFFE6554E),
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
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

class _MenuTileData {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final String? badge;
  final VoidCallback onTap;

  const _MenuTileData({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
  });
}

class _Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double? height;

  const _Panel({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF25213B).withValues(alpha: 0.06),
            blurRadius: 11,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _SoftIcon extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;

  const _SoftIcon({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: iconBg,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, color: iconColor, size: 20),
    );
  }
}

class _ProgressLine extends StatelessWidget {
  final String label;
  final String value;
  final double progress;
  final Color color;

  const _ProgressLine({
    required this.label,
    required this.value,
    required this.progress,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              value,
              style: const TextStyle(
                color: _muted,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            minHeight: 5,
            value: progress,
            backgroundColor: const Color(0xFFF0EDF4),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _ProgressRing extends StatelessWidget {
  final String text;

  const _ProgressRing({required this.text});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: .62,
            strokeWidth: 5,
            backgroundColor: const Color(0xFFECE8F4),
            valueColor: const AlwaysStoppedAnimation<Color>(_brand),
          ),
          Text(
            text,
            style: const TextStyle(
              color: _brand,
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        color: Color(0xFFA5A1AE),
        fontSize: 12,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      icon: Icon(icon, color: const Color(0xFF646071), size: 21),
      style: IconButton.styleFrom(
        fixedSize: const Size(44, 44),
        backgroundColor: Colors.white,
        shape: const CircleBorder(),
        side: const BorderSide(color: _line),
        elevation: 2,
        shadowColor: Colors.black.withValues(alpha: 0.15),
      ),
      tooltip: 'Search',
    );
  }
}

class _MenuPlaceholderScreen extends StatelessWidget {
  final String title;
  final IconData icon;

  const _MenuPlaceholderScreen({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        foregroundColor: _ink,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: Center(
        child: _Panel(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SoftIcon(icon: icon, iconColor: _brand, iconBg: const Color(0xFFF0EAFB)),
              const SizedBox(height: 14),
              Text(
                title,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Coming soon',
                style: TextStyle(
                  color: _muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'RS';
  if (parts.length == 1) {
    return parts.first.substring(0, 1).toUpperCase();
  }
  return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
      .toUpperCase();
}
