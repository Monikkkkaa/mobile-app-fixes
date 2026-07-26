import 'package:flutter/material.dart';
// ignore_for_file: unnecessary_null_comparison
import '../core/services/care_plan_service.dart';
import '../core/network/api_client.dart';

// ─────────────────────────────────────────────
// Brand tokens
// ─────────────────────────────────────────────
const _brand = Color(0xFF4B1FBF);
const _brandLight = Color(0xFFEDE9FF);
const _gold = Color(0xFFB8860B);
const _goldLight = Color(0xFFFFF8E1);
const _green = Color(0xFF16A34A);
const _greenLight = Color(0xFFE7F8EF);
const _bg = Color(0xFFF5F4FA);

// ─────────────────────────────────────────────
// Root screen
// ─────────────────────────────────────────────
class CarePlanScreen extends StatefulWidget {
  final int initialTab;
  const CarePlanScreen({super.key, this.initialTab = 0});

  @override
  State<CarePlanScreen> createState() => _CarePlanScreenState();
}

class _CarePlanScreenState extends State<CarePlanScreen> {
  late int _tab;
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _plans = [];
  List<Map<String, dynamic>> _today = [];
  List<Map<String, dynamic>> _observations = [];

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait([
        CarePlanService.instance.getCarePlans(),
        CarePlanService.instance.getTodayActions(),
        CarePlanService.instance.getObservations(limit: 5),
      ]);
      setState(() {
        _plans = results[0] as List<Map<String, dynamic>>;
        _today = results[1] as List<Map<String, dynamic>>;
        _observations = results[2] as List<Map<String, dynamic>>;
      });
    } on ApiException catch (err) {
      setState(() => _error = err.message);
    } catch (_) {
      setState(() => _error = 'Unable to load care plan');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showCheckIn(Map<String, dynamic> action) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => ActionCheckInSheet(
        action: action,
        onLogged: () async {
          await _load();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        foregroundColor: const Color(0xFF1A1A2E),
        title: const Text('Care Plan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _brand))
          : _error != null
              ? _ErrorState(message: _error!, onRetry: _load)
              : Column(
                  children: [
                    _TabBar(value: _tab, onChanged: (v) => setState(() => _tab = v)),
                    Expanded(
                      child: IndexedStack(
                        index: _tab,
                        children: [
                          _TodayTab(actions: _today, onTap: _showCheckIn, onRefresh: _load),
                          _PlansTab(plans: _plans),
                          _ProgressTab(actions: _today, observations: _observations),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}

// ─────────────────────────────────────────────
// Tab bar
// ─────────────────────────────────────────────
class _TabBar extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  const _TabBar({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final labels = ['Today', 'Plans', 'Progress'];
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: labels.asMap().entries.map((e) {
          final active = e.key == value;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(e.key),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(
                  color: active ? _brand : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  e.value,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: active ? Colors.white : const Color(0xFF6B7280),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// TODAY TAB
// ─────────────────────────────────────────────
class _TodayTab extends StatelessWidget {
  final List<Map<String, dynamic>> actions;
  final ValueChanged<Map<String, dynamic>> onTap;
  final VoidCallback onRefresh;
  const _TodayTab({required this.actions, required this.onTap, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) {
      return const _EmptyState(
        icon: Icons.check_circle_outline,
        title: 'All clear for today!',
        subtitle: 'Your care team has not scheduled any actions for today.',
      );
    }

    // Group by domain (available in real TodayAction DTO)
    final Map<String, List<Map<String, dynamic>>> grouped = {};
    for (final a in actions) {
      final g = _domainLabel(a['domain']?.toString() ?? '');
      grouped.putIfAbsent(g, () => []).add(a);
    }

    final completed = actions.where((a) => a['log_status'] == 'completed').length;
    final total = actions.length;
    final percent = total == 0 ? 0.0 : completed / total;

    return RefreshIndicator(
      color: _brand,
      onRefresh: () async => onRefresh(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          // Today's summary strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_brand, Color(0xFF7B4FE0)]),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$completed of $total done',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: percent,
                          minHeight: 7,
                          color: Colors.white,
                          backgroundColor: Colors.white30,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                CircleAvatar(
                  radius: 26,
                  backgroundColor: Colors.white24,
                  child: Text(
                    '${(percent * 100).round()}%',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15),
                  ),
                ),
              ],
            ),
          ),

          // Grouped action cards
          ...grouped.entries.map((entry) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  entry.key,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF6B7280), letterSpacing: 0.5),
                ),
              ),
              ...entry.value.map((action) => _ActionCard(action: action, onTap: onTap)),
              const SizedBox(height: 16),
            ],
          )),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final Map<String, dynamic> action;
  final ValueChanged<Map<String, dynamic>> onTap;
  const _ActionCard({required this.action, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final status = action['log_status']?.toString() ?? 'pending';
    final done = status == 'completed';
    final skipped = status == 'skipped';
    final missed = status == 'missed';

    Color iconBg;
    Color iconColor;
    IconData icon;
    if (done) {
      iconBg = _greenLight; iconColor = _green; icon = Icons.check_circle;
    } else if (skipped) {
      iconBg = const Color(0xFFFFF7ED); iconColor = const Color(0xFFC2410C); icon = Icons.skip_next;
    } else if (missed) {
      iconBg = const Color(0xFFFEE2E2); iconColor = const Color(0xFFDC2626); icon = Icons.cancel_outlined;
    } else {
      iconBg = _brandLight; iconColor = _brand; icon = _actionTypeIcon(action['action_type']?.toString());
    }

    return GestureDetector(
      onTap: (done || skipped || missed) ? null : () => onTap(action),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    action['title']?.toString() ?? 'Action',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: (done || skipped || missed) ? const Color(0xFF9CA3AF) : const Color(0xFF1A1A2E),
                      decoration: (done || skipped) ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _actionSubtitle(action),
                    style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF)),
                  ),
                ],
              ),
            ),
            if (!done && !skipped && !missed)
              const Icon(Icons.chevron_right, color: Color(0xFF9CA3AF)),
            if (done)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: _greenLight, borderRadius: BorderRadius.circular(99)),
                child: const Text('Done', style: TextStyle(color: _green, fontSize: 11, fontWeight: FontWeight.w800)),
              ),
            if (skipped)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xFFFFF7ED), borderRadius: BorderRadius.circular(99)),
                child: const Text('Skipped', style: TextStyle(color: Color(0xFFC2410C), fontSize: 11, fontWeight: FontWeight.w800)),
              ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// PLANS TAB
// ─────────────────────────────────────────────
class _PlansTab extends StatelessWidget {
  final List<Map<String, dynamic>> plans;
  const _PlansTab({required this.plans});

  @override
  Widget build(BuildContext context) {
    if (plans.isEmpty) {
      return const _EmptyState(
        icon: Icons.assignment_outlined,
        title: 'No care plans yet',
        subtitle: 'Active care plans from your care team will appear here.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      itemCount: plans.length,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (_, i) {
        final plan = plans[i];
        final isLongevity = plan['plan_type']?.toString() == 'longevity';
        return GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => CarePlanDetailScreen(plan: plan)),
          ),
          child: isLongevity ? _LongevityPlanCard(plan: plan) : _PlanCard(plan: plan),
        );
      },
    );
  }
}

class _PlanCard extends StatelessWidget {
  final Map<String, dynamic> plan;
  const _PlanCard({required this.plan});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42, height: 42,
                decoration: BoxDecoration(color: _brandLight, borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.assignment_outlined, color: _brand, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  plan['title']?.toString() ?? 'Care Plan',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF1A1A2E)),
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 14, color: Color(0xFF9CA3AF)),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8, runSpacing: 8,
            children: [
              _Chip(label: plan['plan_type']?.toString().replaceAll('_', ' ') ?? 'plan', bg: _brandLight, fg: _brand),
              _Chip(label: plan['status']?.toString() ?? 'active', bg: _greenLight, fg: _green),
              if (plan['review_due_date'] != null)
                _Chip(label: 'Review ${_shortDate(plan['review_due_date'])}', bg: const Color(0xFFFFF7ED), fg: const Color(0xFFC2410C)),
            ],
          ),
          if ((plan['patient_summary']?.toString() ?? '').isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              plan['patient_summary'].toString(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFF6B7280), height: 1.4, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }
}

class _LongevityPlanCard extends StatelessWidget {
  final Map<String, dynamic> plan;
  const _LongevityPlanCard({required this.plan});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A1A2E), Color(0xFF2D1B69)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: _brand.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(14)),
                child: const Icon(Icons.auto_awesome, color: Color(0xFFFFD700), size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('HUNDRED PLUS', style: TextStyle(color: Color(0xFFFFD700), fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                    Text(
                      plan['title']?.toString() ?? 'Longevity Plan',
                      style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.white54),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8, runSpacing: 8,
            children: [
              _Chip(label: '12 Months', bg: Colors.white12, fg: Colors.white70),
              _Chip(label: plan['membership_tier']?.toString() ?? 'premium', bg: _goldLight, fg: _gold),
              _Chip(label: 'Quarterly Review', bg: Colors.white12, fg: Colors.white70),
              if (plan['review_due_date'] != null)
                _Chip(label: 'Review ${_shortDate(plan['review_due_date'])}', bg: Colors.orange.withOpacity(0.2), fg: Colors.orange),
            ],
          ),
          if ((plan['patient_summary']?.toString() ?? '').isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              plan['patient_summary'].toString(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Colors.white.withOpacity(0.7), height: 1.4, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// PROGRESS TAB
// ─────────────────────────────────────────────
class _ProgressTab extends StatelessWidget {
  final List<Map<String, dynamic>> actions;
  final List<Map<String, dynamic>> observations;
  const _ProgressTab({required this.actions, required this.observations});

  @override
  Widget build(BuildContext context) {
    final completed = actions.where((a) => a['log_status'] == 'completed').length;
    final total = actions.length;
    final percent = total == 0 ? 0.0 : completed / total;

    // Per-goal breakdown
    final Map<String, List<Map<String, dynamic>>> byGoal = {};
    for (final a in actions) {
      final g = a['goal_title']?.toString() ?? 'General';
      byGoal.putIfAbsent(g, () => []).add(a);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        // Overall ring card
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_brand, Color(0xFF7B4FE0)]),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Today\'s Progress', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700, fontSize: 13)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '$completed of $total actions',
                      style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900),
                    ),
                  ),
                  Text(
                    '${(percent * 100).round()}%',
                    style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: percent,
                  minHeight: 10,
                  color: Colors.white,
                  backgroundColor: Colors.white24,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Per-goal breakdown
        if (byGoal.isNotEmpty) ...[
          const Text('By Goal', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF6B7280))),
          const SizedBox(height: 10),
          ...byGoal.entries.map((entry) {
            final done = entry.value.where((a) => a['log_status'] == 'completed').length;
            final tot = entry.value.length;
            final pct = tot == 0 ? 0.0 : done / tot;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E), fontSize: 14)),
                      ),
                      Text('$done/$tot', style: const TextStyle(fontWeight: FontWeight.w700, color: _brand, fontSize: 13)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: pct,
                      minHeight: 6,
                      color: pct == 1.0 ? _green : _brand,
                      backgroundColor: _brandLight,
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 16),
        ],

        // Observations
        if (observations.isNotEmpty) ...[
          const Text('Recent Observations', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF6B7280))),
          const SizedBox(height: 10),
          ...observations.map((obs) => _ObservationRow(obs: obs)),
        ],
      ],
    );
  }
}

class _ObservationRow extends StatelessWidget {
  final Map<String, dynamic> obs;
  const _ObservationRow({required this.obs});

  @override
  Widget build(BuildContext context) {
    final source = obs['source_type']?.toString() ?? '';
    final icon = _sourceIcon(source);
    final color = _sourceColor(source);
    final date = obs['observed_for_date']?.toString() ?? _shortDate(obs['observed_at']?.toString());

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(obs['metric_label']?.toString() ?? obs['metric_code']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: Color(0xFF1A1A2E))),
                Text(date, style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF))),
              ],
            ),
          ),
          Text(
            '${obs['value']} ${obs['unit']}',
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Color(0xFF1A1A2E)),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// ACTION CHECK-IN SHEET
// ─────────────────────────────────────────────
class ActionCheckInSheet extends StatefulWidget {
  final Map<String, dynamic> action;
  final VoidCallback onLogged;
  const ActionCheckInSheet({required this.action, required this.onLogged});

  @override
  State<ActionCheckInSheet> createState() => ActionCheckInSheetState();
}

class ActionCheckInSheetState extends State<ActionCheckInSheet> {
  bool _loading = false;
  bool _showSkip = false;
  final _valueCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  bool get _needsValue {
    final t = widget.action['action_type']?.toString() ?? '';
    return ['metric_goal', 'exercise_session', 'exercise_target', 'nutrition_target', 'hydration_checkin', 'measurement_entry'].contains(t);
  }

  bool get _isLabUpload {
    final t = widget.action['action_type']?.toString() ?? '';
    return ['lab_upload', 'lab_test', 'document_upload'].contains(t);
  }

  Future<void> _submit({String status = 'completed'}) async {
    setState(() => _loading = true);
    try {
      double? value;
      if (_needsValue && _valueCtrl.text.trim().isNotEmpty) {
        value = double.tryParse(_valueCtrl.text.trim());
      }
      await CarePlanService.instance.logAction(
        widget.action['id'].toString(),
        status: status,
        note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        actualValue: value,
        actualUnit: widget.action['target_unit']?.toString(),
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onLogged();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _valueCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final action = widget.action;
    final actionType = action['action_type']?.toString() ?? '';
    final targetValue = action['target_value'];
    final targetUnit = action['target_unit']?.toString() ?? '';

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 8, 24, MediaQuery.of(context).viewInsets.bottom + 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(color: _brandLight, borderRadius: BorderRadius.circular(14)),
                child: Icon(_actionTypeIcon(actionType), color: _brand, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  action['title']?.toString() ?? 'Care Plan Action',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF1A1A2E)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          if ((action['description']?.toString() ?? '').isNotEmpty)
            Text(action['description'].toString(), style: const TextStyle(color: Color(0xFF6B7280), height: 1.5, fontSize: 14)),

          if (targetValue != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: _brandLight, borderRadius: BorderRadius.circular(10)),
              child: Text(
                'Target: ${action['target_operator']?.toString().replaceAll('_', ' ')} $targetValue $targetUnit',
                style: const TextStyle(color: _brand, fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
          ],

          if ((action['rationale']?.toString() ?? '').isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '💡 ${action['rationale']}',
              style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12, fontStyle: FontStyle.italic, height: 1.4),
            ),
          ],

          const SizedBox(height: 20),

          if (_isLabUpload) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: const Color(0xFFFFF7ED), borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Color(0xFFC2410C)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'To upload lab reports, please use the Medical Records section or contact your care team.',
                      style: const TextStyle(color: Color(0xFFC2410C), fontSize: 13, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Value input for metric-based actions
          if (_needsValue && !_isLabUpload) ...[
            Text(
              'Enter ${action['target_metric_label']?.toString() ?? 'value'} ${targetUnit.isNotEmpty ? "($targetUnit)" : ""}',
              style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E), fontSize: 14),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _valueCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                hintText: 'e.g. ${targetValue ?? '0'}',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _brand, width: 2)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                suffixText: targetUnit,
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Note
          if (!_showSkip && !_isLabUpload) ...[
            GestureDetector(
              onTap: () => setState(() => _showSkip = false),
              child: TextField(
                controller: _noteCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: 'Add a note (optional)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _brand, width: 2)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Skip note
          if (_showSkip) ...[
            const Text('Reason for skipping (optional)', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E), fontSize: 14)),
            const SizedBox(height: 8),
            TextField(
              controller: _noteCtrl,
              decoration: InputDecoration(
                hintText: 'e.g. Travelling today',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.orange, width: 2)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Buttons
          if (!_isLabUpload) ...[
            if (_showSkip) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : () => _submit(status: 'skipped'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _loading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Skip action', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => setState(() => _showSkip = false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _brand,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    side: const BorderSide(color: _brand),
                  ),
                  child: const Text('Back', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ] else ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : () => _submit(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _brand,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _loading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Mark complete', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => setState(() => _showSkip = true),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF6B7280),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    side: const BorderSide(color: Color(0xFFE5E7EB)),
                  ),
                  child: const Text('Skip for today', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// PLAN DETAIL SCREEN
// ─────────────────────────────────────────────
class CarePlanDetailScreen extends StatefulWidget {
  final Map<String, dynamic> plan;
  const CarePlanDetailScreen({super.key, required this.plan});

  @override
  State<CarePlanDetailScreen> createState() => _CarePlanDetailScreenState();
}

class _CarePlanDetailScreenState extends State<CarePlanDetailScreen> {
  bool _loading = true;
  String? _error;
  // Extracted from nested plan response — no separate API calls needed
  List<Map<String, dynamic>> _phases = [];
  List<Map<String, dynamic>> _goals = [];
  List<Map<String, dynamic>> _observations = [];
  String? _selectedPhaseId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final planId = widget.plan['id'].toString();
      // Single call — backend returns nested phases[], goals[], goals[].actions[]
      final results = await Future.wait([
        CarePlanService.instance.getCarePlan(planId),
        CarePlanService.instance.getObservations(limit: 10),
      ]);
      final plan = results[0] as Map<String, dynamic>;
      final obs  = results[1] as List<Map<String, dynamic>>;
      setState(() {
        // Extract nested data from plan response
        _phases = _extractList(plan['phases']);
        _goals  = _extractList(plan['goals']).map((g) {
          // goals already carry nested actions[] from backend
          return g;
        }).toList();
        _observations = obs;
      });
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Unable to load plan details');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> _extractList(dynamic raw) {
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return [];
  }

  List<Map<String, dynamic>> get _filteredGoals {
    if (_selectedPhaseId == null) return _goals;
    return _goals.where((g) => g['phase_id']?.toString() == _selectedPhaseId).toList();
  }

  List<Map<String, dynamic>> get _planActions => _goals
      .expand((goal) => _extractList(goal['actions']))
      .toList();

  double get _overallProgress {
    if (_goals.isEmpty) return 0;
    final done = _goals.where((goal) =>
        goal['status']?.toString().toLowerCase() == 'completed').length;
    return done / _goals.length;
  }

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final isLongevity = plan['plan_type']?.toString() == 'longevity';
    final activeGoals = _goals.where((goal) =>
        goal['status']?.toString().toLowerCase() != 'completed').length;

    return Scaffold(
      backgroundColor: _bg,
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _brand))
          : _error != null
              ? Scaffold(
                  appBar: AppBar(),
                  body: _ErrorState(message: _error!, onRetry: _load),
                )
              : CustomScrollView(
                  slivers: [
                    // Header
                    SliverAppBar(
                      expandedHeight: 230,
                      pinned: true,
                      backgroundColor: isLongevity ? const Color(0xFF1A1A2E) : _brand,
                      foregroundColor: Colors.white,
                      flexibleSpace: FlexibleSpaceBar(
                        background: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: isLongevity
                                  ? [const Color(0xFF1A1A2E), const Color(0xFF2D1B69)]
                                  : [_brand, const Color(0xFF7B4FE0)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: SafeArea(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 50, 20, 18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (isLongevity)
                                    const Text('HUNDRED PLUS', style: TextStyle(color: Color(0xFFFFD700), fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                                  const Text('YOUR CARE PLAN', style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1)),
                                  const SizedBox(height: 6),
                                  Text(
                                    plan['title']?.toString() ?? 'Care Plan',
                                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900),
                                  ),
                                  const SizedBox(height: 7),
                                  Wrap(
                                    spacing: 8, runSpacing: 6,
                                    children: [
                                      _Chip(label: plan['status']?.toString() ?? 'active', bg: const Color(0x33FFFFFF), fg: Colors.white),
                                      if (plan['review_cadence'] != null && plan['review_cadence'] != 'none')
                                        _Chip(label: '${plan['review_cadence']} review', bg: const Color(0x33FFFFFF), fg: Colors.white70),
                                      if (plan['review_due_date'] != null)
                                        _Chip(label: 'Review ${_shortDate(plan['review_due_date'])}', bg: Colors.orange.withOpacity(0.3), fg: Colors.orange),
                                  ],
                                  ),
                                  const Spacer(),
                                  Row(
                                    children: [
                                      _HeaderStat(value: '$activeGoals', label: 'Active goals'),
                                      _HeaderStat(value: '${(_overallProgress * 100).round()}%', label: 'Overall progress'),
                                      _HeaderStat(value: '${_planActions.length}', label: 'This week'),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Summary
                          if ((plan['patient_summary']?.toString() ?? '').isNotEmpty)
                            Container(
                              margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                              child: Text(
                                plan['patient_summary'].toString(),
                                style: const TextStyle(color: Color(0xFF374151), height: 1.5, fontSize: 14),
                              ),
                            ),

                          // Phase tabs (longevity)
                          if (_phases.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            Padding(
                              padding: const EdgeInsets.only(left: 20),
                              child: const Text('Phases', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF6B7280))),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              height: 48,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(horizontal: 20),
                                children: [
                                  _PhaseChip(label: 'All', selected: _selectedPhaseId == null, onTap: () => setState(() => _selectedPhaseId = null)),
                                  ..._phases.map((p) => _PhaseChip(
                                    label: p['name']?.toString() ?? 'Phase',
                                    selected: _selectedPhaseId == p['id'],
                                    status: p['status']?.toString(),
                                    onTap: () => setState(() => _selectedPhaseId = p['id']?.toString()),
                                  )),
                                ],
                              ),
                            ),
                            // Phase detail if selected
                            if (_selectedPhaseId != null) ...[
                              Builder(builder: (context) {
                                final phase = _phases.firstWhere((p) => p['id'] == _selectedPhaseId, orElse: () => {});
                                if (phase.isEmpty) return const SizedBox();
                                final objectives = phase['objectives'] as List? ?? [];
                                final metrics = phase['success_metrics'] as List? ?? [];
                                return Container(
                                  margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(color: _brandLight, borderRadius: BorderRadius.circular(16)),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(children: [
                                        Expanded(child: Text(phase['name']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w900, color: _brand, fontSize: 15))),
                                        _Chip(label: phase['status']?.toString() ?? '', bg: Colors.white, fg: _brand),
                                      ]),
                                      if (phase['start_date'] != null) ...[
                                        const SizedBox(height: 4),
                                        Text('${_shortDate(phase['start_date'])} → ${_shortDate(phase['end_date'])}', style: const TextStyle(color: _brand, fontSize: 12)),
                                      ],
                                      if (objectives.isNotEmpty) ...[
                                        const SizedBox(height: 10),
                                        const Text('Objectives', style: TextStyle(fontWeight: FontWeight.w800, color: _brand, fontSize: 12)),
                                        const SizedBox(height: 4),
                                        ...objectives.map((o) => Padding(
                                          padding: const EdgeInsets.only(bottom: 3),
                                          child: Row(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              const Text('• ', style: TextStyle(color: _brand, fontWeight: FontWeight.w900)),
                                              Expanded(child: Text(o.toString(), style: const TextStyle(color: Color(0xFF374151), fontSize: 13, height: 1.4))),
                                            ],
                                          ),
                                        )),
                                      ],
                                      if (metrics.isNotEmpty) ...[
                                        const SizedBox(height: 8),
                                        const Text('Success Metrics', style: TextStyle(fontWeight: FontWeight.w800, color: _brand, fontSize: 12)),
                                        const SizedBox(height: 4),
                                        ...metrics.map((m) => Padding(
                                          padding: const EdgeInsets.only(bottom: 3),
                                          child: Row(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              const Text('✓ ', style: TextStyle(color: _green, fontWeight: FontWeight.w900)),
                                              Expanded(child: Text(m.toString(), style: const TextStyle(color: Color(0xFF374151), fontSize: 13, height: 1.4))),
                                            ],
                                          ),
                                        )),
                                      ],
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ],

                          // Goals
                          const SizedBox(height: 20),
                          Padding(
                            padding: const EdgeInsets.only(left: 20),
                            child: Text(
                              _filteredGoals.isEmpty ? 'Goals' : 'Goals (${_filteredGoals.length})',
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF6B7280)),
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (_filteredGoals.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(24),
                              child: Center(child: Text('No goals for this phase.', style: TextStyle(color: Color(0xFF9CA3AF)))),
                            )
                          else
                            ..._filteredGoals.map((goal) => _CarePlanGoalCard(goal: goal)),

                          if (_planActions.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            const Padding(
                              padding: EdgeInsets.only(left: 20),
                              child: Text("This week's plan", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF33303A))),
                            ),
                            const SizedBox(height: 10),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              child: _WeeklyPlan(actions: _planActions),
                            ),
                          ],

                          // Observations
                          if (_observations.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            const Padding(
                              padding: EdgeInsets.only(left: 20),
                              child: Text('Health Observations', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF6B7280))),
                            ),
                            const SizedBox(height: 10),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              child: Column(children: _observations.map((o) => _ObservationRow(obs: o)).toList()),
                            ),
                          ],
                          const SizedBox(height: 28),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}

// ─────────────────────────────────────────────
// GOAL CARD (expandable with actions)
// ─────────────────────────────────────────────
class _HeaderStat extends StatelessWidget {
  final String value;
  final String label;
  const _HeaderStat({required this.value, required this.label});
  @override
  Widget build(BuildContext context) => Expanded(child: Container(padding: const EdgeInsets.only(left: 9), decoration: const BoxDecoration(border: Border(left: BorderSide(color: Color(0x55FFFFFF)))), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(value, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)), Text(label, style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 9))])));
}

class _CarePlanGoalCard extends StatelessWidget {
  final Map<String, dynamic> goal;
  const _CarePlanGoalCard({required this.goal});
  @override
  Widget build(BuildContext context) {
    final domain = goal['domain']?.toString() ?? 'Goal';
    final color = _domainColor(domain);
    final done = goal['status']?.toString().toLowerCase() == 'completed';
    final progress = done ? 1.0 : .45;
    return Container(margin: const EdgeInsets.fromLTRB(20, 0, 20, 10), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(13), boxShadow: [BoxShadow(color: Colors.black.withOpacity(.035), blurRadius: 7)]), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [_Chip(label: domain.replaceAll('_', ' '), bg: color.withOpacity(.11), fg: color), const Spacer(), Text('${(progress * 100).round()}%', style: const TextStyle(color: _brand, fontSize: 14, fontWeight: FontWeight.w900))]), const SizedBox(height: 7), Text(goal['title']?.toString() ?? 'Goal', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF27232E))), const SizedBox(height: 8), ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: progress, minHeight: 4, backgroundColor: const Color(0xFFEDEAF2), valueColor: AlwaysStoppedAnimation(color))), const SizedBox(height: 7), Text('Current: ${goal['baseline_value'] ?? '—'}  ·  Target: ${goal['target_value'] ?? '—'}', style: const TextStyle(color: Color(0xFF8D8998), fontSize: 9))]));
  }
}

class _WeeklyPlan extends StatelessWidget {
  final List<Map<String, dynamic>> actions;
  const _WeeklyPlan({required this.actions});
  @override
  Widget build(BuildContext context) => Column(children: actions.take(6).map((action) { final done = action['log_status']?.toString() == 'completed'; final color = _domainColor(action['domain']?.toString() ?? ''); return Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(11), border: Border.all(color: const Color(0xFFEAE6F0))), child: Row(children: [Container(width: 27, height: 27, decoration: BoxDecoration(color: color.withOpacity(.12), borderRadius: BorderRadius.circular(8)), child: Icon(_actionTypeIcon(action['action_type']?.toString() ?? ''), size: 14, color: color)), const SizedBox(width: 9), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(action['title']?.toString() ?? 'Care task', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: done ? const Color(0xFF96919E) : const Color(0xFF292530), fontSize: 11, fontWeight: FontWeight.w800, decoration: done ? TextDecoration.lineThrough : null)), Text(_actionSubtitle(action), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF9A95A3), fontSize: 9))])), Icon(done ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded, color: done ? _green : const Color(0xFFC9C3D1), size: 17)])); }).toList());
}

class _GoalCard extends StatefulWidget {
  final Map<String, dynamic> goal;
  const _GoalCard({required this.goal});

  @override
  State<_GoalCard> createState() => _GoalCardState();
}

class _GoalCardState extends State<_GoalCard> {
  bool _expanded = false;

  // Actions come nested in the goal from the backend plan response
  List<Map<String, dynamic>> get _actions {
    final raw = widget.goal['actions'];
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return [];
  }

  void _toggle() => setState(() => _expanded = !_expanded);

  @override
  Widget build(BuildContext context) {
    final goal = widget.goal;
    final domain = goal['domain']?.toString() ?? '';
    final targetValue = goal['target_value'];
    final baselineValue = goal['baseline_value'];

    return GestureDetector(
      onTap: _toggle,
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(color: _domainColor(domain).withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
                        child: Icon(_domainIcon(domain), color: _domainColor(domain), size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(goal['title']?.toString() ?? 'Goal', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Color(0xFF1A1A2E))),
                      ),
                      AnimatedRotation(
                        turns: _expanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF9CA3AF)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _Chip(label: domain.replaceAll('_', ' '), bg: _domainColor(domain).withOpacity(0.1), fg: _domainColor(domain)),
                      if (goal['status'] != null) ...[
                        const SizedBox(width: 8),
                        _Chip(label: goal['status'], bg: _greenLight, fg: _green),
                      ],
                      if (goal['due_date'] != null) ...[
                        const SizedBox(width: 8),
                        _Chip(label: 'Due ${_shortDate(goal['due_date'])}', bg: const Color(0xFFFFF7ED), fg: const Color(0xFFC2410C)),
                      ],
                    ],
                  ),
                  if (targetValue != null) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _MetricBar(
                            label: 'Baseline',
                            value: baselineValue?.toDouble() ?? 0,
                            unit: goal['baseline_unit']?.toString() ?? goal['target_unit']?.toString() ?? '',
                            color: const Color(0xFF9CA3AF),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward, size: 16, color: Color(0xFF9CA3AF)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _MetricBar(
                            label: 'Target',
                            value: (targetValue as num).toDouble(),
                            unit: goal['target_unit']?.toString() ?? '',
                            color: _brand,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // Expanded actions
            if (_expanded) ...[
              const Divider(height: 1, color: Color(0xFFF3F4F6)),
              if (_actions.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No actions defined.', style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 13)),
                )
              else
                ..._actions.map((action) => _ActionListTile(action: action)),
            ],
          ],
        ),
      ),
    );
  }
}

class _ActionListTile extends StatelessWidget {
  final Map<String, dynamic> action;
  const _ActionListTile({required this.action});

  @override
  Widget build(BuildContext context) {
    final actionType = action['action_type']?.toString() ?? '';
    final schedule = action['schedule_type']?.toString() ?? '';
    final scheduledTime = action['scheduled_time']?.toString();

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFF9FAFB)))),
      child: Row(
        children: [
          Container(
            width: 34, height: 34,
            decoration: BoxDecoration(color: _brandLight, borderRadius: BorderRadius.circular(10)),
            child: Icon(_actionTypeIcon(actionType), color: _brand, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(action['title']?.toString() ?? 'Action', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: Color(0xFF1A1A2E))),
                Text(
                  [
                    if (schedule != 'none') schedule,
                    if (scheduledTime != null) 'at $scheduledTime',
                    if (action['target_value'] != null) '${action['target_value']} ${action['target_unit'] ?? ''}',
                  ].join(' · '),
                  style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF)),
                ),
              ],
            ),
          ),
          _Chip(
            label: action['completion_source']?.toString().replaceAll('_', ' ') ?? '',
            bg: const Color(0xFFF3F4F6),
            fg: const Color(0xFF6B7280),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// SHARED SMALL WIDGETS
// ─────────────────────────────────────────────
class _PhaseChip extends StatelessWidget {
  final String label;
  final bool selected;
  final String? status;
  final VoidCallback onTap;
  const _PhaseChip({required this.label, required this.selected, required this.onTap, this.status});

  @override
  Widget build(BuildContext context) {
    final isActive = status == 'active';
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? _brand : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? _brand : const Color(0xFFE5E7EB)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isActive && !selected) ...[
              Container(width: 7, height: 7, decoration: const BoxDecoration(color: _green, shape: BoxShape.circle)),
              const SizedBox(width: 5),
            ],
            Text(label, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: selected ? Colors.white : const Color(0xFF374151))),
          ],
        ),
      ),
    );
  }
}

class _MetricBar extends StatelessWidget {
  final String label;
  final double value;
  final String unit;
  final Color color;
  const _MetricBar({required this.label, required this.value, required this.unit, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
          Text('$value $unit', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: color)),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;
  const _Chip({required this.label, required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
        child: Text(label, style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w800)),
      );
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 42, color: Color(0xFF9CA3AF)),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF6B7280))),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ),
        ),
      );
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _EmptyState({required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: const Color(0xFFB8B3C8)),
              const SizedBox(height: 12),
              Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF1A1A2E))),
              const SizedBox(height: 6),
              Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF6B7280), height: 1.4)),
            ],
          ),
        ),
      );
}

// ─────────────────────────────────────────────
// HELPERS
// ─────────────────────────────────────────────
IconData _actionTypeIcon(String? type) {
  switch (type) {
    case 'medication_checkin': return Icons.medication_outlined;
    case 'habit_checkin': return Icons.check_circle_outline;
    case 'metric_goal': return Icons.show_chart;
    case 'lab_upload': return Icons.upload_file_outlined;
    case 'lab_test': return Icons.biotech_outlined;
    case 'exercise_session':
    case 'exercise_target': return Icons.fitness_center_outlined;
    case 'nutrition_target': return Icons.restaurant_outlined;
    case 'hydration_checkin': return Icons.water_drop_outlined;
    case 'supplement_checkin': return Icons.medication_liquid_outlined;
    case 'appointment_booking':
    case 'consultation': return Icons.calendar_month_outlined;
    case 'education': return Icons.menu_book_outlined;
    default: return Icons.task_alt_outlined;
  }
}

IconData _domainIcon(String domain) {
  switch (domain) {
    case 'activity': return Icons.directions_run;
    case 'nutrition': return Icons.restaurant;
    case 'medication': return Icons.medication;
    case 'sleep': return Icons.bedtime;
    case 'mental_health': return Icons.self_improvement;
    case 'vitals': return Icons.monitor_heart;
    case 'labs': return Icons.biotech;
    case 'weight': return Icons.monitor_weight;
    case 'hydration': return Icons.water_drop;
    case 'cardiovascular': return Icons.favorite;
    case 'metabolic': return Icons.science;
    case 'strength': return Icons.fitness_center;
    case 'longevity': return Icons.auto_awesome;
    case 'preventive': return Icons.shield_outlined;
    default: return Icons.track_changes;
  }
}

Color _domainColor(String domain) {
  switch (domain) {
    case 'activity': return const Color(0xFF059669);
    case 'nutrition': return const Color(0xFFD97706);
    case 'medication': return const Color(0xFF7C3AED);
    case 'sleep': return const Color(0xFF2563EB);
    case 'mental_health': return const Color(0xFFDB2777);
    case 'vitals': return const Color(0xFFDC2626);
    case 'labs': return const Color(0xFF0891B2);
    case 'weight': return const Color(0xFF65A30D);
    case 'hydration': return const Color(0xFF0284C7);
    case 'cardiovascular': return const Color(0xFFE11D48);
    case 'metabolic': return const Color(0xFF7C3AED);
    case 'strength': return const Color(0xFFEA580C);
    case 'longevity': return _gold;
    case 'preventive': return const Color(0xFF059669);
    default: return _brand;
  }
}

IconData _sourceIcon(String source) {
  switch (source) {
    case 'apple_health':
    case 'google_fit': return Icons.watch_outlined;
    case 'lab_report': return Icons.biotech_outlined;
    case 'device': return Icons.devices_outlined;
    default: return Icons.person_outlined;
  }
}

Color _sourceColor(String source) {
  switch (source) {
    case 'apple_health':
    case 'google_fit': return const Color(0xFF059669);
    case 'lab_report': return const Color(0xFF0891B2);
    case 'device': return const Color(0xFF7C3AED);
    default: return _brand;
  }
}

String _actionSubtitle(Map<String, dynamic> action) {
  final parts = <String>[];
  final schedule = action['schedule_type']?.toString();
  if (schedule != null && schedule != 'none') parts.add(schedule);
  final time = action['scheduled_time']?.toString();
  if (time != null) parts.add('at $time');
  final target = action['target_value'];
  final unit = action['target_unit']?.toString();
  if (target != null) parts.add('$target ${unit ?? ''}');
  return parts.join(' · ');
}

String _domainLabel(String domain) {
  const labels = {
    'activity': 'Physical Activity',
    'nutrition': 'Nutrition',
    'medication': 'Medication',
    'supplement': 'Supplements',
    'sleep': 'Sleep',
    'mental_health': 'Mental Health',
    'vitals': 'Vitals',
    'labs': 'Lab Tests',
    'weight': 'Weight',
    'hydration': 'Hydration',
    'cardiovascular': 'Cardiovascular',
    'metabolic': 'Metabolic',
    'strength': 'Strength',
    'preventive': 'Preventive',
    'longevity': 'Longevity',
  };
  return labels[domain] ?? domain.replaceAll('_', ' ').split(' ').map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1)).join(' ');
}

String _shortDate(dynamic value) {
  final text = value?.toString() ?? '';
  if (text.length < 10) return text;
  return text.substring(0, 10);
}
