import 'package:flutter/material.dart';

const _bg = Color(0xFFF8F7FB);
const _ink = Color(0xFF111827);
const _muted = Color(0xFF8A8798);
const _brand = Color(0xFF4B1FBF);

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
          children: const [
            _Header(),
            SizedBox(height: 18),
            _NotificationCard(
              icon: Icons.check_circle_outline,
              iconColor: Color(0xFF16A34A),
              iconBg: Color(0xFFEAFBF4),
              title: 'Appointment confirmed',
              message:
                  'Dr. Prashant Mehta · Tue 10 Jun, 10:30 AM at Breach Candy.',
              time: '2h ago',
              unread: true,
            ),
            SizedBox(height: 14),
            _NotificationCard(
              icon: Icons.warning_amber_rounded,
              iconColor: Color(0xFFF59E0B),
              iconBg: Color(0xFFFFF3D8),
              title: 'Wearable alert',
              message: 'Elevated heart rate (118 bpm) detected at 9:15 AM.',
              time: '5h ago',
              unread: true,
            ),
            SizedBox(height: 14),
            _NotificationRow(
              icon: Icons.explore_outlined,
              title: 'Booking update',
              message:
                  'Your Soukya retreat request is being arranged by Amit.',
              time: 'Yesterday',
            ),
            SizedBox(height: 20),
            _NotificationRow(
              icon: Icons.description_outlined,
              title: 'New document',
              message: "ECG Report added to Rajesh's records via ABDM.",
              time: 'Yesterday',
            ),
            SizedBox(height: 20),
            _NotificationRow(
              icon: Icons.group_outlined,
              title: 'Invitation accepted',
              message: 'Aarav Sharma joined your family plan.',
              time: '2 days ago',
            ),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () {},
            style: TextButton.styleFrom(
              foregroundColor: _brand,
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Mark all read',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900),
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Notifications',
          style: TextStyle(
            color: _ink,
            fontSize: 28,
            fontWeight: FontWeight.w900,
            height: 1,
          ),
        ),
      ],
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String message;
  final String time;
  final bool unread;

  const _NotificationCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.message,
    required this.time,
    this.unread = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEDEDF2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IconBadge(icon: icon, iconColor: iconColor, iconBg: iconBg),
          const SizedBox(width: 13),
          Expanded(
            child: _NotificationText(
              title: title,
              message: message,
              time: time,
              unread: unread,
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String time;

  const _NotificationRow({
    required this.icon,
    required this.title,
    required this.message,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IconBadge(
            icon: icon,
            iconColor: _brand,
            iconBg: const Color(0xFFF0EAFF),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: _NotificationText(
              title: title,
              message: message,
              time: time,
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationText extends StatelessWidget {
  final String title;
  final String message;
  final String time;
  final bool unread;

  const _NotificationText({
    required this.title,
    required this.message,
    required this.time,
    this.unread = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                message,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              time,
              style: const TextStyle(
                color: _muted,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (unread) ...[
              const SizedBox(height: 4),
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: _brand,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _IconBadge extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;

  const _IconBadge({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: iconBg,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, color: iconColor, size: 18),
    );
  }
}
