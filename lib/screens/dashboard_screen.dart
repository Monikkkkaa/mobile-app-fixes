import 'package:flutter/material.dart';

const _brand = Color(0xFF3D2DB5);
const _brandLight = Color(0xFFEDE9FF);

class DashboardScreen extends StatelessWidget {
  final String userName;
  const DashboardScreen({super.key, this.userName = 'Ananya'});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8FC),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Header(userName: userName),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(child: _ConsultCard()),
                  const SizedBox(width: 12),
                  _AIHealthScore(),
                ],
              ),
              const SizedBox(height: 24),
              _HealthAtAGlance(),
              const SizedBox(height: 20),
              _TrendInsight(),
              const SizedBox(height: 24),
              _HealthHub(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String userName;
  const _Header({required this.userName});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: _brandLight,
          child: Text(
            userName[0].toUpperCase(),
            style: const TextStyle(color: _brand, fontWeight: FontWeight.bold, fontSize: 18),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Good morning, $userName',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E)),
                  ),
                  const SizedBox(width: 4),
                  const Text('🌿', style: TextStyle(fontSize: 14)),
                ],
              ),
              const Text(
                "Let's keep building a healthier you.",
                style: TextStyle(fontSize: 12, color: Color(0xFF9CA3AF)),
              ),
            ],
          ),
        ),
        IconButton(
          icon: const Icon(Icons.notifications_outlined, color: Color(0xFF1A1A2E)),
          onPressed: () {},
        ),
        IconButton(
          icon: const Icon(Icons.crop_free, color: Color(0xFF1A1A2E)),
          onPressed: () {},
        ),
      ],
    );
  }
}

class _ConsultCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3D2DB5), Color(0xFF5B4DD6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Talk to a Doctor',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 4),
          const Text(
            'Book a video consultation\nin minutes.',
            style: TextStyle(color: Colors.white70, fontSize: 11),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () {},
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.white),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Consult Now →', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                width: 7, height: 7,
                decoration: const BoxDecoration(color: Color(0xFF4ADE80), shape: BoxShape.circle),
              ),
              const SizedBox(width: 5),
              const Text('Doctors online', style: TextStyle(color: Colors.white70, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }
}

class _AIHealthScore extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('AI Health Score', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1A1A2E))),
              const Icon(Icons.info_outline, size: 14, color: Color(0xFF9CA3AF)),
            ],
          ),
          const SizedBox(height: 10),
          Center(
            child: SizedBox(
              width: 80, height: 80,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CircularProgressIndicator(
                    value: 0.85,
                    strokeWidth: 7,
                    backgroundColor: const Color(0xFFE5E7EB),
                    valueColor: const AlwaysStoppedAnimation<Color>(_brand),
                    strokeCap: StrokeCap.round,
                  ),
                  const Text('85', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E))),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Center(child: Text('Great', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1A1A2E)))),
          const Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.arrow_upward, size: 11, color: Color(0xFF4ADE80)),
                Text('12', style: TextStyle(fontSize: 11, color: Color(0xFF4ADE80), fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            "You're doing great! Keep consistent for even better results.",
            style: TextStyle(fontSize: 10, color: Color(0xFF6B7280)),
          ),
          const SizedBox(height: 6),
          const Text('See Full Insights →', style: TextStyle(fontSize: 11, color: _brand, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _HealthAtAGlance extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Health at a Glance', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E))),
            Text('Edit', style: TextStyle(fontSize: 14, color: _brand, fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: const [
              _MetricCard(icon: Icons.favorite_outline, label: 'Heart Rate', value: '72', unit: 'bpm', status: 'Normal', statusColor: Color(0xFF4ADE80), iconColor: Color(0xFFEF4444)),
              SizedBox(width: 10),
              _MetricCard(icon: Icons.directions_walk, label: 'Steps', value: '7,842', unit: '/10k', status: '78%', statusColor: Color(0xFF3D2DB5), iconColor: Color(0xFF3D2DB5), showBar: true),
              SizedBox(width: 10),
              _MetricCard(icon: Icons.nightlight_outlined, label: 'Sleep', value: '7h', unit: '15m', status: 'Good', statusColor: Color(0xFF4ADE80), iconColor: Color(0xFF6366F1)),
              SizedBox(width: 10),
              _MetricCard(icon: Icons.local_fire_department_outlined, label: 'Calories', value: '412', unit: 'kcal', status: 'To Go', statusColor: Color(0xFFF97316), iconColor: Color(0xFFF97316)),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final String status;
  final Color statusColor;
  final Color iconColor;
  final bool showBar;

  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.status,
    required this.statusColor,
    required this.iconColor,
    this.showBar = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 110,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 18),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFF9CA3AF))),
          const SizedBox(height: 2),
          RichText(
            text: TextSpan(
              text: value,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E)),
              children: [
                TextSpan(text: unit, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w400, color: Color(0xFF9CA3AF))),
              ],
            ),
          ),
          if (showBar) ...[
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: 0.78,
                minHeight: 4,
                backgroundColor: const Color(0xFFE5E7EB),
                valueColor: const AlwaysStoppedAnimation<Color>(_brand),
              ),
            ),
          ],
          const SizedBox(height: 4),
          Row(
            children: [
              Container(
                width: 6, height: 6,
                decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
              ),
              const SizedBox(width: 4),
              Text(status, style: TextStyle(fontSize: 10, color: statusColor, fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrendInsight extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(color: _brandLight, borderRadius: BorderRadius.circular(8)),
                      child: const Icon(Icons.trending_up, color: _brand, size: 16),
                    ),
                    const SizedBox(width: 8),
                    const Text('Trend Insight', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E))),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'Your average resting heart rate improved by 5 bpm this month.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF6B7280), height: 1.4),
                ),
                const SizedBox(height: 10),
                const Text('View Trends →', style: TextStyle(fontSize: 12, color: _brand, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _MiniLineChart(),
        ],
      ),
    );
  }
}

class _MiniLineChart extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      height: 80,
      child: CustomPaint(painter: _LineChartPainter()),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final points = [
      Offset(0, size.height * 0.8),
      Offset(size.width * 0.2, size.height * 0.65),
      Offset(size.width * 0.4, size.height * 0.55),
      Offset(size.width * 0.6, size.height * 0.4),
      Offset(size.width * 0.8, size.height * 0.25),
      Offset(size.width, size.height * 0.1),
    ];

    final linePaint = Paint()
      ..color = _brand
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()..moveTo(points[0].dx, points[0].dy);
    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    canvas.drawPath(path, linePaint);

    final dotPaint = Paint()..color = Colors.white..style = PaintingStyle.fill;
    final dotBorder = Paint()..color = _brand..style = PaintingStyle.stroke..strokeWidth = 1.5;
    for (final p in points) {
      canvas.drawCircle(p, 3, dotPaint);
      canvas.drawCircle(p, 3, dotBorder);
    }

    // End badge
    final badgePaint = Paint()..color = _brand;
    canvas.drawCircle(points.last, 10, badgePaint);
    final tp = TextPainter(
      text: const TextSpan(text: '72', style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(points.last.dx - tp.width / 2, points.last.dy - tp.height / 2));

    // X labels
    final labels = ['Mar', 'Apr', 'May', 'Jun', 'Jul'];
    for (int i = 0; i < labels.length; i++) {
      final lp = TextPainter(
        text: TextSpan(text: labels[i], style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 8)),
        textDirection: TextDirection.ltr,
      )..layout();
      lp.paint(canvas, Offset(i * size.width / 4 - lp.width / 2, size.height - lp.height));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HealthHub extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.folder_outlined, 'My Records'),
      (Icons.cloud_upload_outlined, 'Sync Data'),
      (Icons.auto_awesome_outlined, 'AI Predict'),
      (Icons.favorite_border, 'Care Plan'),
      (Icons.medication_outlined, 'Medications'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Your Health Hub', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E))),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: items.map((item) => _HubItem(icon: item.$1, label: item.$2)).toList(),
        ),
      ],
    );
  }
}

class _HubItem extends StatelessWidget {
  final IconData icon;
  final String label;
  const _HubItem({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 52, height: 52,
          decoration: BoxDecoration(color: _brandLight, borderRadius: BorderRadius.circular(14)),
          child: Icon(icon, color: _brand, size: 22),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFF6B7280), fontWeight: FontWeight.w500), textAlign: TextAlign.center),
      ],
    );
  }
}
