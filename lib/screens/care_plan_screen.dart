import 'package:flutter/material.dart';
import '../core/network/api_client.dart';
import '../core/services/auth_service.dart';

const _brand = Color(0xFF4B1FBF);
const _brandLight = Color(0xFFEDE9FF);

class CarePlanScreen extends StatefulWidget {
  const CarePlanScreen({super.key});

  @override
  State<CarePlanScreen> createState() => _CarePlanScreenState();
}

class _CarePlanScreenState extends State<CarePlanScreen> {
  int _tab = 0;
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _plans = [];
  List<Map<String, dynamic>> _today = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        AuthService.instance.getCarePlans(),
        AuthService.instance.getTodayCareActions(),
      ]);
      setState(() {
        _plans = results[0];
        _today = results[1];
      });
    } on ApiException catch (err) {
      setState(() => _error = err.message);
    } catch (_) {
      setState(() => _error = 'Unable to load care plan');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _complete(Map<String, dynamic> action) async {
    try {
      await AuthService.instance.logCareAction(action['id'].toString());
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Marked complete')));
      await _load();
    } on ApiException catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err.message)));
    }
  }

  void _showCheckIn(Map<String, dynamic> action) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(action['title']?.toString() ?? 'Care plan action', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E))),
            const SizedBox(height: 8),
            Text(action['description']?.toString().isNotEmpty == true ? action['description'].toString() : 'Mark this action complete for today.', style: const TextStyle(color: Color(0xFF6B7280), height: 1.4)),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _complete(action),
                style: ElevatedButton.styleFrom(backgroundColor: _brand, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 15), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                child: const Text('Mark complete', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F4FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F4FA),
        elevation: 0,
        foregroundColor: const Color(0xFF1A1A2E),
        title: const Text('Care Plan', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _brand))
          : _error != null
              ? _ErrorState(message: _error!, onRetry: _load)
              : Column(
                  children: [
                    _Tabs(value: _tab, onChanged: (value) => setState(() => _tab = value)),
                    Expanded(
                      child: IndexedStack(
                        index: _tab,
                        children: [
                          _TodayTab(actions: _today, onTap: _showCheckIn),
                          _PlansTab(plans: _plans),
                          _ProgressTab(actions: _today),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}

class _Tabs extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  const _Tabs({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final labels = ['Today', 'Plans', 'Progress'];
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: labels.asMap().entries.map((entry) {
          final active = entry.key == value;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(entry.key),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(color: active ? _brand : Colors.transparent, borderRadius: BorderRadius.circular(12)),
                child: Text(entry.value, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w800, color: active ? Colors.white : const Color(0xFF6B7280))),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _TodayTab extends StatelessWidget {
  final List<Map<String, dynamic>> actions;
  final ValueChanged<Map<String, dynamic>> onTap;
  const _TodayTab({required this.actions, required this.onTap});

  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) return const _EmptyState(title: 'No actions today', subtitle: 'Your care team has not assigned today’s actions yet.');
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      itemCount: actions.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, index) {
        final action = actions[index];
        final status = action['log_status']?.toString() ?? 'pending';
        final done = status == 'completed';
        return GestureDetector(
          onTap: done ? null : () => onTap(action),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))]),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: done ? const Color(0xFFE7F8EF) : _brandLight, borderRadius: BorderRadius.circular(14)),
                  child: Icon(done ? Icons.check_circle : Icons.radio_button_unchecked, color: done ? const Color(0xFF16A34A) : _brand),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(action['title']?.toString() ?? 'Care action', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E))),
                      const SizedBox(height: 4),
                      Text(_targetText(action), style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280))),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Color(0xFF9CA3AF)),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PlansTab extends StatelessWidget {
  final List<Map<String, dynamic>> plans;
  const _PlansTab({required this.plans});

  @override
  Widget build(BuildContext context) {
    if (plans.isEmpty) return const _EmptyState(title: 'No care plans yet', subtitle: 'Active care plans from your care manager will appear here.');
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      itemCount: plans.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, index) {
        final plan = plans[index];
        final type = plan['plan_type']?.toString().replaceAll('_', ' ') ?? 'care plan';
        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(plan['title']?.toString() ?? 'Care plan', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF1A1A2E))),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _Badge(label: type, background: _brandLight, foreground: _brand),
                  _Badge(label: plan['status']?.toString() ?? 'active', background: const Color(0xFFE7F8EF), foreground: const Color(0xFF15803D)),
                  if (plan['review_due_date'] != null) _Badge(label: 'Review ${_shortDate(plan['review_due_date'])}', background: const Color(0xFFFFF7ED), foreground: const Color(0xFFC2410C)),
                ],
              ),
              const SizedBox(height: 12),
              Text(plan['patient_summary']?.toString().isNotEmpty == true ? plan['patient_summary'].toString() : 'Your care team is preparing this plan.', style: const TextStyle(color: Color(0xFF6B7280), height: 1.4)),
            ],
          ),
        );
      },
    );
  }
}

class _ProgressTab extends StatelessWidget {
  final List<Map<String, dynamic>> actions;
  const _ProgressTab({required this.actions});

  @override
  Widget build(BuildContext context) {
    final completed = actions.where((a) => a['log_status'] == 'completed').length;
    final total = actions.length;
    final percent = total == 0 ? 0 : ((completed / total) * 100).round();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(color: _brand, borderRadius: BorderRadius.circular(24)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Today’s completion', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              Text('$completed of $total actions', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(value: percent / 100, minHeight: 10, color: Colors.white, backgroundColor: Colors.white24),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;
  const _Badge({required this.label, required this.background, required this.foreground});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(999)),
        child: Text(label, style: TextStyle(color: foreground, fontSize: 12, fontWeight: FontWeight.w800)),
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
              Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF6B7280))),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ),
        ),
      );
}

class _EmptyState extends StatelessWidget {
  final String title;
  final String subtitle;
  const _EmptyState({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.assignment_outlined, size: 42, color: Color(0xFFB8B3C8)),
              const SizedBox(height: 12),
              Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF1A1A2E))),
              const SizedBox(height: 6),
              Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF6B7280), height: 1.4)),
            ],
          ),
        ),
      );
}

String _targetText(Map<String, dynamic> action) {
  final metric = action['target_metric_code']?.toString() ?? '';
  final value = action['target_value']?.toString() ?? '';
  final unit = action['target_unit']?.toString() ?? '';
  if (metric.isEmpty && value.isEmpty) return action['action_type']?.toString() ?? 'Care plan action';
  return '$metric $value $unit'.trim();
}

String _shortDate(dynamic value) {
  final text = value?.toString() ?? '';
  if (text.length < 10) return text;
  return text.substring(0, 10);
}
