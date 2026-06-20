import 'package:flutter/material.dart';
import '../core/services/wearables_service.dart';
import 'care_plan_screen.dart';
import 'doctors_screen.dart';
import 'wearables_screen.dart';

const _brand = Color(0xFF4B1FBF);
const _brandLight = Color(0xFFEDE9FF);
const _arcColor = Color(0xFF5A2FCC);

class DashboardScreen extends StatefulWidget {
  final String userName;
  const DashboardScreen({super.key, this.userName = 'Rajesh'});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<Map<String, dynamic>> _latestVitals = const [];

  @override
  void initState() {
    super.initState();
    _loadVitals();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _maybePromptWearables(),
    );
  }

  Future<void> _loadVitals() async {
    if (await WearablesService.instance.isConnected()) {
      await WearablesService.instance.syncDelta();
    }
    final latest = await WearablesService.instance.latestReadings();
    final latestSpo2 = await WearablesService.instance.latestReadingForMetric(
      'spo2',
    );
    if (!mounted) return;
    setState(() => _latestVitals = _replaceMetric(latest, latestSpo2));
  }

  List<Map<String, dynamic>> _replaceMetric(
    List<Map<String, dynamic>> readings,
    Map<String, dynamic>? replacement,
  ) {
    if (replacement == null) return readings;
    final metric = replacement['metric']?.toString();
    if (metric == null || metric.isEmpty) return readings;
    final merged = readings
        .where((reading) => reading['metric']?.toString() != metric)
        .map((reading) => Map<String, dynamic>.from(reading))
        .toList();
    merged.add(replacement);
    return merged;
  }

  Future<void> _maybePromptWearables() async {
    final shouldPrompt = await WearablesService.instance
        .shouldShowFirstLoginPrompt();
    if (!mounted || !shouldPrompt) return;
    final connect = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Connect your wearable'),
        content: const Text(
          'Allow Health Connect or Apple Health access so your care team can monitor vitals and alerts.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Later'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Connect'),
          ),
        ],
      ),
    );
    if (connect == true) {
      await WearablesService.instance.requestPermissionsAndInitialSync();
      await _loadVitals();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F4FA),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Header(userName: widget.userName),
                    const SizedBox(height: 20),
                    _CareManagerCard(),
                    const SizedBox(height: 20),
                    _QuickActions(),
                    const SizedBox(height: 24),
                    const Text(
                      'Next appointment',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1A1A2E),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _AppointmentCard(),
                    const SizedBox(height: 24),
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => _openWearables(context),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: const [
                            Expanded(
                              child: Text(
                                'Health snapshot',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF1A1A2E),
                                ),
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              color: _brand,
                              size: 16,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () => _openWearables(context),
                      child: _HealthSnapshot(readings: _latestVitals),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
            _BottomNav(),
          ],
        ),
      ),
    );
  }

  Future<void> _openWearables(BuildContext context) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const WearablesScreen()),
    );
    await _loadVitals();
  }
}

class _Header extends StatelessWidget {
  final String userName;
  const _Header({required this.userName});

  String get _initials {
    final parts = userName.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return userName.isNotEmpty ? userName[0].toUpperCase() : 'U';
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Good morning,',
                style: TextStyle(fontSize: 14, color: Color(0xFF6B7280)),
              ),
              Text(
                userName,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1A1A2E),
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
        Stack(
          children: [
            IconButton(
              icon: const Icon(
                Icons.notifications_outlined,
                color: Color(0xFF1A1A2E),
                size: 26,
              ),
              onPressed: () {},
            ),
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(width: 4),
        CircleAvatar(
          radius: 20,
          backgroundColor: _brandLight,
          child: Text(
            _initials,
            style: const TextStyle(
              color: _brand,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }
}

class _CareManagerCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _brand,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        children: [
          // Decorative arc
          Positioned(
            top: -30,
            right: -30,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _arcColor, width: 1.5),
              ),
            ),
          ),
          Positioned(
            top: 20,
            right: -60,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _arcColor, width: 1.5),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'YOUR CARE MANAGER',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: const Color(0xFFE8D5F5),
                    child: const Text(
                      'AP',
                      style: TextStyle(
                        color: _brand,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Amit Patel',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 20,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Dedicated · Beyond Black',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _CareButton(
                      icon: Icons.phone_outlined,
                      label: 'Call',
                      onTap: () {},
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _CareButton(
                      icon: Icons.chat_bubble_outline,
                      label: 'Message',
                      onTap: () {},
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CareButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _CareButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final actions = [
      (Icons.calendar_today_outlined, 'Request\nappointment'),
      (Icons.explore_outlined, 'Book a\nservice'),
      (Icons.description_outlined, 'Upload\nrecord'),
      (Icons.assignment_outlined, 'Care\nplan'),
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: actions.asMap().entries.map((entry) {
        final action = entry.value;
        return _QuickActionItem(
          icon: action.$1,
          label: action.$2,
          onTap: entry.key == 3
              ? () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CarePlanScreen()),
                )
              : null,
        );
      }).toList(),
    );
  }
}

class _QuickActionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const _QuickActionItem({required this.icon, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 78,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: _brandLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: _brand, size: 20),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: Color(0xFF1A1A2E),
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Date badge
                Container(
                  width: 56,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: _brandLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Column(
                    children: [
                      Text(
                        'JUN',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _brand,
                        ),
                      ),
                      Text(
                        '10',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: _brand,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Expanded(
                            child: Text(
                              'Dr. Prashant Mehta',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1A1A2E),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCFCE7),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(
                                  Icons.circle,
                                  size: 7,
                                  color: Color(0xFF16A34A),
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Confirmed',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF16A34A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'Cardiology · Breach Candy Hospital',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: const [
                          Icon(
                            Icons.access_time_outlined,
                            size: 14,
                            color: Color(0xFF9CA3AF),
                          ),
                          SizedBox(width: 4),
                          Text(
                            '10:30 AM',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                          SizedBox(width: 12),
                          Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: Color(0xFF9CA3AF),
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Mumbai',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(height: 1, color: const Color(0xFFF3F4F6)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '2 documents shared with doctor',
                  style: TextStyle(fontSize: 13, color: Color(0xFF9CA3AF)),
                ),
                Row(
                  children: const [
                    Text(
                      'Details',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _brand,
                      ),
                    ),
                    SizedBox(width: 2),
                    Icon(Icons.chevron_right, size: 16, color: _brand),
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

class _HealthSnapshot extends StatelessWidget {
  const _HealthSnapshot({required this.readings});

  final List<Map<String, dynamic>> readings;

  @override
  Widget build(BuildContext context) {
    final byMetric = {for (final r in readings) r['metric']?.toString(): r};
    final heartRate = _value(byMetric['heart_rate']);
    final spo2Reading = byMetric['spo2'];
    final spo2 = _value(spo2Reading);
    final spo2Stale = _isStale(spo2Reading);
    final glucose = _value(byMetric['glucose']);
    return Row(
      children: [
        Expanded(
          child: _SnapshotCard(
            icon: Icons.favorite_outline,
            iconColor: const Color(0xFF4B1FBF),
            value: heartRate,
            unit: 'bpm',
            label: 'Heart rate',
            dotColor: const Color(0xFF4ADE80),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SnapshotCard(
            icon: Icons.water_drop_outlined,
            iconColor: const Color(0xFF4B1FBF),
            value: spo2,
            unit: '%',
            label: 'SpO2',
            caption: spo2Stale ? 'Not updated' : null,
            dotColor: spo2 == '--'
                ? const Color(0xFF9CA3AF)
                : spo2Stale
                ? const Color(0xFFF59E0B)
                : const Color(0xFF4ADE80),
            unitSubscript: true,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SnapshotCard(
            icon: Icons.opacity_outlined,
            iconColor: const Color(0xFF4B1FBF),
            value: glucose,
            unit: 'mg/dL',
            label: 'Glucose',
            dotColor: const Color(0xFFF59E0B),
          ),
        ),
      ],
    );
  }

  String _value(Map<String, dynamic>? reading) {
    final raw = reading?['value'];
    if (raw is num) return raw.toStringAsFixed(0);
    return '--';
  }

  bool _isStale(Map<String, dynamic>? reading) {
    final recordedAt = DateTime.tryParse(
      reading?['recorded_at']?.toString() ?? '',
    );
    if (recordedAt == null) return false;
    return DateTime.now().toUtc().difference(recordedAt.toUtc()) >
        const Duration(hours: 24);
  }
}

class _SnapshotCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final String unit;
  final String label;
  final String? caption;
  final Color dotColor;
  final bool unitSubscript;

  const _SnapshotCard({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.unit,
    required this.label,
    this.caption,
    required this.dotColor,
    this.unitSubscript = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: iconColor, size: 20),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          RichText(
            text: TextSpan(
              text: value,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1A1A2E),
              ),
              children: [
                TextSpan(
                  text: value == '--' ? '' : ' $unit',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF9CA3AF),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
          ),
          if (caption != null) ...[
            const SizedBox(height: 2),
            Text(
              caption!,
              style: const TextStyle(fontSize: 11, color: Color(0xFFF59E0B)),
            ),
          ],
        ],
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.home_outlined, 'Home', true),
      (Icons.bookmark_outlined, 'Doctors', false),
      (Icons.calendar_today_outlined, 'Schedule', false),
      (Icons.person_outline, 'Profile', false),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFF3F4F6), width: 1)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: items.asMap().entries.map((entry) {
          final i = entry.key;
          final item = entry.value;
          return GestureDetector(
            onTap: () {
              if (i == 1) {
                // Doctors
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const DoctorsScreen()),
                );
              }
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  item.$1,
                  color: item.$3 ? _brand : const Color(0xFF9CA3AF),
                  size: 24,
                ),
                const SizedBox(height: 4),
                Text(
                  item.$2,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: item.$3 ? FontWeight.w700 : FontWeight.w400,
                    color: item.$3 ? _brand : const Color(0xFF9CA3AF),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
