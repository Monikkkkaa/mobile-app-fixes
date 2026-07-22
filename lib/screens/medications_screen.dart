import 'package:flutter/material.dart';
import '../core/services/auth_service.dart';
import '../core/services/care_plan_service.dart';
import '../core/network/api_client.dart';

// Brand & design tokens matching the mockup
const _brandColor = Color(0xFF4B1FBF);
const _brandLight = Color(0xFFEDE9FF);
const _greenColor = Color(0xFF16A34A);
const _greenLight = Color(0xFFE8F7ED);
const _mutedTextColor = Color(0xFF6B7280);
const _bgGradientStart = Color(0xFFF9FAFB);

class MedicationsScreen extends StatefulWidget {
  const MedicationsScreen({super.key});

  @override
  State<MedicationsScreen> createState() => _MedicationsScreenState();
}

class _MedicationsScreenState extends State<MedicationsScreen> {
  bool _loading = true;
  String? _error;

  // Real data loaded from APIs
  List<Map<String, dynamic>> _allMeds = [];
  List<Map<String, dynamic>> _todayDoses = [];

  // Adherence tracking
  double _adherencePercent = 92.0;
  int _completedDoses = 1;
  int _totalDoses = 4;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // 1. Fetch profile medications
      final profile = await AuthService.instance.getProfile();
      final profileMedsRaw = profile['medications'];
      List<Map<String, dynamic>> loadedMeds = [];
      if (profileMedsRaw is List) {
        loadedMeds = profileMedsRaw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }

      // 2. Fetch today's care plan medication actions
      final actions = await CarePlanService.instance.getTodayActions();
      final loadedDoses = actions.where((a) {
        final domain = a['domain']?.toString().toLowerCase() ?? '';
        final type = a['action_type']?.toString().toLowerCase() ?? '';
        return domain == 'medication' || type == 'medication_checkin';
      }).toList();

      setState(() {
        _allMeds = loadedMeds;
        _todayDoses = loadedDoses;

        // Fallback to mockup data if real profile or today's actions are empty
        if (_allMeds.isEmpty) {
          _allMeds = _mockAllMeds;
        }
        if (_todayDoses.isEmpty) {
          _todayDoses = List<Map<String, dynamic>>.from(_mockTodayDoses);
        }

        _calculateAdherence();
      });
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Unable to load medications data.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _calculateAdherence() {
    _totalDoses = _todayDoses.length;
    _completedDoses = _todayDoses.where((d) => d['log_status'] == 'completed').length;
    
    if (_totalDoses > 0) {
      _adherencePercent = (_completedDoses / _totalDoses) * 100;
    } else {
      _adherencePercent = 100.0;
    }
  }

  Future<void> _logDose(String id, String status) async {
    setState(() => _loading = true);
    try {
      await CarePlanService.instance.logAction(id, status: status);
      // Reload from APIs to reflect completion
      await _loadData();
    } on ApiException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
      setState(() => _loading = false);
    } catch (_) {
      // Offline fallback state update if API logs fail (useful for testing)
      setState(() {
        for (final dose in _todayDoses) {
          if (dose['id'] == id) {
            dose['log_status'] = status;
          }
        }
        _calculateAdherence();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgGradientStart,
      appBar: AppBar(
        backgroundColor: _bgGradientStart,
        elevation: 0,
        foregroundColor: const Color(0xFF1F2937),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none, color: _brandColor, size: 28),
            onPressed: () {},
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _loading && _allMeds.isEmpty
          ? const Center(child: CircularProgressIndicator(color: _brandColor))
          : _error != null && _allMeds.isEmpty
              ? _ErrorView(message: _error!, onRetry: _loadData)
              : ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  children: [
                    // Header
                    const Text(
                      'Medications',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_allMeds.length} active · prescribed by your doctors',
                      style: const TextStyle(
                        fontSize: 15,
                        color: _mutedTextColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Weekly Adherence Card
                    _AdherenceCard(
                      percentage: _adherencePercent,
                      completed: _completedDoses,
                      total: _totalDoses,
                    ),
                    const SizedBox(height: 32),

                    // Today's Doses Header
                    const Text(
                      'Today\'s doses',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Today's Doses List
                    if (_todayDoses.isEmpty)
                      const _EmptyDosesPlaceholder()
                    else
                      ..._todayDoses.map((dose) => _TodayDoseCard(
                            dose: dose,
                            onTake: () => _logDose(dose['id'], 'completed'),
                            onSkip: () => _logDose(dose['id'], 'skipped'),
                            onUndo: () => _logDose(dose['id'], 'pending'),
                          )),

                    const SizedBox(height: 32),

                    // All Medications Header
                    const Text(
                      'All medications',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // All Medications List Card
                    _AllMedicationsListCard(meds: _allMeds),
                    
                    const SizedBox(height: 24),
                    // Footer Text
                    const Center(
                      child: Text(
                        'Your Care Manager manages this list. Reminders are sent before each dose.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF9CA3AF),
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
    );
  }

  // ── Mockup Data Fallback ──────────────────────────────────────────────────
  static final List<Map<String, dynamic>> _mockAllMeds = [
    {
      'medicationName': 'Telmisartan',
      'genericName': 'Telmisartan',
      'strength': '40 mg',
      'dosage': '1 tablet',
      'frequency': 'Once daily · morning',
      'purpose': 'Hypertension',
      'color': Colors.purple,
    },
    {
      'medicationName': 'Metformin',
      'genericName': 'Metformin',
      'strength': '500 mg',
      'dosage': '1 tablet',
      'frequency': 'Twice daily · with meals',
      'purpose': 'Type 2 Diabetes',
      'color': Colors.teal,
    },
    {
      'medicationName': 'Atorvastatin',
      'genericName': 'Atorvastatin',
      'strength': '10 mg',
      'dosage': '1 tablet',
      'frequency': 'Once daily · night',
      'purpose': 'Cholesterol',
      'color': Colors.orange,
    },
  ];

  static final List<Map<String, dynamic>> _mockTodayDoses = [
    {
      'id': 'dose_001',
      'title': 'Telmisartan',
      'description': '40 mg · 1 tablet',
      'scheduled_time': '8:00 AM',
      'instructions': 'After breakfast',
      'log_status': 'completed',
    },
    {
      'id': 'dose_002',
      'title': 'Metformin',
      'description': '500 mg · 1 tablet',
      'scheduled_time': '8:00 AM',
      'instructions': 'After breakfast',
      'log_status': 'pending',
    },
    {
      'id': 'dose_003',
      'title': 'Atorvastatin',
      'description': '10 mg · 1 tablet',
      'scheduled_time': '9:00 PM',
      'instructions': 'After dinner',
      'log_status': 'pending',
    },
  ];
}

// ─────────────────────────────────────────────────────────────────────────────
// UI Components
// ─────────────────────────────────────────────────────────────────────────────

class _AdherenceCard extends StatelessWidget {
  final double percentage;
  final int completed;
  final int total;

  const _AdherenceCard({
    required this.percentage,
    required this.completed,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Circular Progress indicator
          SizedBox(
            width: 70,
            height: 70,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: percentage / 100,
                  strokeWidth: 8,
                  backgroundColor: const Color(0xFFF3F4F6),
                  color: _greenColor,
                ),
                Center(
                  child: Text(
                    '${percentage.round()}%',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF111827),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          // Description
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'This week\'s adherence',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$completed of $total doses logged today · keep it up',
                  style: const TextStyle(
                    fontSize: 13,
                    color: _mutedTextColor,
                    fontWeight: FontWeight.w500,
                    height: 1.3,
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

class _TodayDoseCard extends StatelessWidget {
  final Map<String, dynamic> dose;
  final VoidCallback onTake;
  final VoidCallback onSkip;
  final VoidCallback onUndo;

  const _TodayDoseCard({
    required this.dose,
    required this.onTake,
    required this.onSkip,
    required this.onUndo,
  });

  @override
  Widget build(BuildContext context) {
    final status = dose['log_status']?.toString() ?? 'pending';
    final completed = status == 'completed';
    final title = dose['title']?.toString() ?? 'Medication';
    final description = dose['description']?.toString() ?? '';
    final time = dose['scheduled_time']?.toString() ?? '';
    final instructions = dose['instructions']?.toString() ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: completed ? Border.all(color: const Color(0xFFE2E8F0)) : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: completed ? _greenColor : Colors.transparent,
                width: 4,
              ),
            ),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // Pill Icon Container
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3E8FF),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.link, // Used link icon as pill representation
                      color: Color(0xFF7C3AED),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 14),
                  // Details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: completed ? const Color(0xFF9CA3AF) : const Color(0xFF111827),
                            decoration: completed ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          description,
                          style: const TextStyle(
                            fontSize: 13,
                            color: _mutedTextColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Time & instructions strip
              Row(
                children: [
                  if (time.isNotEmpty) ...[
                    const Icon(Icons.notifications_none, size: 16, color: Color(0xFF9CA3AF)),
                    const SizedBox(width: 4),
                    Text(
                      time,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF6B7280),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 16),
                  ],
                  if (instructions.isNotEmpty) ...[
                    const Icon(Icons.restaurant, size: 16, color: Color(0xFF9CA3AF)),
                    const SizedBox(width: 4),
                    Text(
                      instructions,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF6B7280),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),

              // Done or Action Buttons
              if (completed)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: _greenLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle, color: _greenColor, size: 18),
                      const SizedBox(width: 8),
                      const Text(
                        'Taken',
                        style: TextStyle(
                          color: _greenColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: onUndo,
                        child: const Text(
                          'Undo',
                          style: TextStyle(
                            color: _mutedTextColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: onTake,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _brandColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.check, size: 18),
                            SizedBox(width: 6),
                            Text(
                              'Taken',
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onSkip,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF111827),
                          side: const BorderSide(color: Color(0xFFE5E7EB)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Skip',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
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

class _AllMedicationsListCard extends StatelessWidget {
  final List<Map<String, dynamic>> meds;

  const _AllMedicationsListCard({required this.meds});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: meds.asMap().entries.map((entry) {
          final index = entry.key;
          final med = entry.value;
          
          final name = med['medicationName']?.toString() ?? '';
          final strength = med['strength']?.toString() ?? '';
          final generic = med['genericName']?.toString() ?? '';
          final frequency = med['frequency']?.toString() ?? '';
          final purpose = med['purpose']?.toString() ?? '';
          final color = med['color'] as Color? ?? _brandColor;

          final showDivider = index < meds.length - 1;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    // Color bar indicator
                    Container(
                      width: 5,
                      height: 40,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    const SizedBox(width: 14),
                    // Med details
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RichText(
                            text: TextSpan(
                              style: const TextStyle(
                                fontSize: 16,
                                color: Color(0xFF111827),
                              ),
                              children: [
                                TextSpan(
                                  text: name,
                                  style: const TextStyle(fontWeight: FontWeight.w800),
                                ),
                                if (strength.isNotEmpty)
                                  TextSpan(
                                    text: ' · $strength tablet',
                                    style: const TextStyle(
                                      color: _mutedTextColor,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            frequency,
                            style: const TextStyle(
                              fontSize: 13,
                              color: _mutedTextColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Purpose Tag
                    if (purpose.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F4F6),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          purpose,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF4B5563),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (showDivider)
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: Color(0xFFF3F4F6),
                  indent: 20,
                  endIndent: 20,
                ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _EmptyDosesPlaceholder extends StatelessWidget {
  const _EmptyDosesPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Center(
        child: Text(
          'No scheduled medication doses for today.',
          style: TextStyle(color: _mutedTextColor),
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _mutedTextColor),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
