import 'package:flutter/material.dart';

const _brand = Color(0xFF8B5CF6);
const _bg = Color(0xFFF8F7FB);
const _ink = Color(0xFF19172A);
const _muted = Color(0xFF9CA3AF);
const _green = Color(0xFF16A34A);

class WearableScreen extends StatelessWidget {
  const WearableScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 22),
          children: const [
            _Header(),
            SizedBox(height: 8),
            _SyncBanner(),
            SizedBox(height: 14),
            _HeartRateCard(),
            SizedBox(height: 14),
            _VitalsGrid(),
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
    return Row(
      children: [
        IconButton(
          onPressed: () => Navigator.maybePop(context),
          icon: const Icon(Icons.chevron_left, color: _ink, size: 26),
          visualDensity: VisualDensity.compact,
        ),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Vitals',
                style: TextStyle(
                  color: _ink,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Apple Watch · synced 4 min ago',
                style: TextStyle(
                  color: _muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () {},
          icon: const Icon(Icons.watch_outlined, color: _brand, size: 21),
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }
}

class _SyncBanner extends StatelessWidget {
  const _SyncBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 9,
      margin: const EdgeInsets.only(left: 42),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4D8),
        borderRadius: BorderRadius.circular(99),
      ),
    );
  }
}

class _HeartRateCard extends StatelessWidget {
  const _HeartRateCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.favorite_border, color: Color(0xFFEF4444), size: 15),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Heart rate',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              _StatusPill(label: 'Normal', color: _green),
            ],
          ),
          const SizedBox(height: 8),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '72',
                style: TextStyle(
                  color: _ink,
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  height: 0.95,
                ),
              ),
              SizedBox(width: 7),
              Padding(
                padding: EdgeInsets.only(bottom: 3),
                child: Text(
                  'bpm now',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const SizedBox(height: 82, child: _BarChart()),
          const SizedBox(height: 6),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('12a', style: _AxisStyle()),
              Text('6a', style: _AxisStyle()),
              Text('12p', style: _AxisStyle()),
              Text('6p', style: _AxisStyle()),
            ],
          ),
        ],
      ),
    );
  }
}

class _BarChart extends StatelessWidget {
  const _BarChart();

  @override
  Widget build(BuildContext context) {
    const values = [42, 45, 44, 47, 51, 58, 68, 86, 63, 55, 52, 51, 53];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final value in values) ...[
          Expanded(
            child: FractionallySizedBox(
              heightFactor: value / 100,
              alignment: Alignment.bottomCenter,
              child: Container(
                decoration: BoxDecoration(
                  color: _brand.withOpacity(0.72),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
          if (value != values.last) const SizedBox(width: 6),
        ],
      ],
    );
  }
}

class _VitalsGrid extends StatelessWidget {
  const _VitalsGrid();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _VitalCard(
                icon: Icons.water_drop_outlined,
                dotColor: _green,
                value: '98',
                unit: '%',
                title: 'SpO2',
                subtitle: 'Normal range',
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _VitalCard(
                icon: Icons.opacity_outlined,
                dotColor: Color(0xFFD18B00),
                value: '132',
                unit: 'mg/dL',
                title: 'Glucose',
                subtitle: 'Slightly high',
              ),
            ),
          ],
        ),
        SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _VitalCard(
                icon: Icons.monitor_heart_outlined,
                dotColor: _green,
                value: '128/84',
                unit: '',
                title: 'Blood pressure',
                subtitle: 'Last: 8:00 AM',
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _VitalCard(
                icon: Icons.thermostat_outlined,
                dotColor: _green,
                value: '98.4',
                unit: 'F',
                title: 'Temp',
                subtitle: 'Normal',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _VitalCard extends StatelessWidget {
  final IconData icon;
  final Color dotColor;
  final String value;
  final String unit;
  final String title;
  final String subtitle;

  const _VitalCard({
    required this.icon,
    required this.dotColor,
    required this.value,
    required this.unit,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 118,
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: _brand, size: 16),
              const Spacer(),
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
              ),
            ],
          ),
          const Spacer(),
          RichText(
            text: TextSpan(
              text: value,
              style: const TextStyle(
                color: _ink,
                fontSize: 24,
                fontWeight: FontWeight.w900,
                height: 1,
              ),
              children: [
                if (unit.isNotEmpty)
                  TextSpan(
                    text: ' $unit',
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 3),
          Text(
            title,
            style: const TextStyle(
              color: _ink,
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            subtitle,
            style: const TextStyle(
              color: _muted,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 9,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

BoxDecoration _cardDecoration() {
  return BoxDecoration(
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
  );
}

class _AxisStyle extends TextStyle {
  const _AxisStyle()
      : super(
          color: _muted,
          fontSize: 9,
          fontWeight: FontWeight.w700,
        );
}
