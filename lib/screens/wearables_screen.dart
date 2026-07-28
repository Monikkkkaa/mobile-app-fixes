import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/models/care_manager.dart';
import '../core/network/api_client.dart';
import '../core/services/auth_service.dart';
import '../core/services/wearables_service.dart';
import 'app_bottom_nav.dart';
import 'apps_screen.dart';
import 'doctors_screen.dart';
import 'menu_screen.dart';

const _brand = Color(0xFF5B2EC6);
const _ink = Color(0xFF080711);
const _muted = Color(0xFF8D8AA3);
const _surface = Color(0xFFFAF8FF);
const _cardBorder = Color(0xFFECE8F5);
const _green = Color(0xFF20965F);
const _red = Color(0xFFD04437);
const _amber = Color(0xFFB7791F);
const _warningBg = Color(0xFFFFF4DC);
const _warningBorder = Color(0xFFF3D79C);
const _notAvailable = '--';

class WearablesScreen extends StatefulWidget {
  const WearablesScreen({super.key});

  @override
  State<WearablesScreen> createState() => _WearablesScreenState();
}

class _WearablesScreenState extends State<WearablesScreen>
    with WidgetsBindingObserver {
  bool _loading = true;
  bool _syncing = false;
  bool _connected = false;
  String? _error;
  List<Map<String, dynamic>> _latest = const [];
  List<Map<String, dynamic>> _heartHistory = const [];
  String _careManagerFirstName = '';
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadCareManager();
    _load(syncHealth: true);
    _refreshTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _refreshFromHealth(showSpinner: false),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshFromHealth(showSpinner: false);
    }
  }

  Future<void> _load({bool syncHealth = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final connected = await WearablesService.instance.isConnected();
      if (connected && syncHealth) {
        await WearablesService.instance.syncDelta();
      }
      await _loadServerVitals(connected);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Fetched once on open, not on every refresh — the care manager rarely
  /// changes and the profile endpoint is uncached.
  Future<void> _loadCareManager() async {
    try {
      final profile = await AuthService.instance.getProfile();
      if (!mounted) return;
      final manager = CareManager.fromProfile(
        Map<String, dynamic>.from(profile),
      );
      setState(() => _careManagerFirstName = manager.firstName);
    } catch (e) {
      debugPrint('Care manager load failed: $e');
    }
  }

  Future<void> _loadServerVitals(bool connected) async {
    final latest = await WearablesService.instance.latestReadings();
    final latestSpo2 = await WearablesService.instance.latestReadingForMetric(
      'spo2',
    );
    final now = DateTime.now().toUtc();
    final heartHistory = await WearablesService.instance.recentReadings(
      metric: 'heart_rate',
      from: now.subtract(const Duration(hours: 24)),
      to: now,
    );
    if (!mounted) return;
    setState(() {
      _connected = connected;
      _latest = _replaceMetric(latest, latestSpo2);
      _heartHistory = heartHistory;
    });
  }

  Future<void> _connect() async {
    setState(() {
      _syncing = true;
      _error = null;
    });
    try {
      final result = await WearablesService.instance
          .requestPermissionsAndInitialSync();
      // _load() clears _error, so surface the failure after it settles.
      await _load(syncHealth: result.isConnected);
      if (!mounted || result.isConnected) return;
      setState(() => _error = result.message);
      if (result.needsHealthConnectInstall) {
        _promptHealthConnectInstall();
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  void _promptHealthConnectInstall() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Health Connect is required to sync vitals.'),
        duration: const Duration(seconds: 8),
        action: SnackBarAction(
          label: 'Install',
          onPressed: WearablesService.instance.openHealthConnectInstall,
        ),
      ),
    );
  }

  Future<void> _syncNow() async {
    await _refreshFromHealth(showSpinner: true);
  }

  Future<void> _refreshFromHealth({required bool showSpinner}) async {
    if (_syncing) return;
    // Inside the try: this runs on a 1-minute timer, and an unguarded throw
    // here (e.g. Health Connect missing) would repeat for the life of the screen.
    try {
      final connected = await WearablesService.instance.isConnected();
      if (!mounted) return;
      setState(() {
        _connected = connected;
        if (showSpinner) _syncing = true;
        _error = null;
      });
      if (connected) {
        await WearablesService.instance.syncDelta();
      }
      await _loadServerVitals(connected);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Map<String, dynamic>? _reading(String metric) {
    for (final reading in _latest) {
      if (reading['metric']?.toString() == metric) return reading;
    }
    return null;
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

  String get _subtitle {
    final reading =
        _reading('heart_rate') ?? (_latest.isNotEmpty ? _latest[0] : null);
    if (reading == null) {
      return _connected ? 'No readings yet' : 'Not connected';
    }
    final source = _sourceLabel(reading['source']?.toString());
    final synced = _timeAgo(reading['recorded_at']?.toString());
    return synced == null ? source : '$source · synced $synced';
  }

  String get _heartRateDisplay => _displayValue(_reading('heart_rate'));

  String get _spo2Display => _displayValue(_reading('spo2'));

  String get _spo2Caption {
    final reading = _reading('spo2');
    if (_displayValue(reading) == _notAvailable) return 'Not available';
    return _isStale(reading) ? 'Not updated' : 'Normal range';
  }

  Color get _spo2StatusColor {
    final reading = _reading('spo2');
    if (_displayValue(reading) == _notAvailable) return _muted;
    return _isStale(reading) ? _amber : _green;
  }

  String get _glucoseDisplay => _displayValue(_reading('glucose'));

  String get _bloodPressureDisplay {
    final systolic = _displayValue(_reading('blood_pressure_systolic'));
    final diastolic = _displayValue(_reading('blood_pressure_diastolic'));
    if (systolic == _notAvailable || diastolic == _notAvailable) {
      return _notAvailable;
    }
    return '$systolic/$diastolic';
  }

  String get _temperatureDisplay {
    final reading = _reading('body_temperature');
    final value = _numValue(reading);
    if (value == null) return _notAvailable;
    final unit = reading?['unit']?.toString().toLowerCase() ?? '';
    final fahrenheit = unit == 'celsius' ? (value * 9 / 5) + 32 : value;
    return fahrenheit.toStringAsFixed(1);
  }

  List<_HeartPoint> get _heartPoints {
    final values = _heartHistory
        .map((reading) {
          final value = reading['value'];
          final recordedAt = DateTime.tryParse(
            reading['recorded_at']?.toString() ?? '',
          );
          if (value is! num || recordedAt == null) return null;
          return _HeartPoint(recordedAt.toLocal(), value.toDouble());
        })
        .whereType<_HeartPoint>()
        .toList();
    values.sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    return values;
  }

  bool get _hasElevatedHeartRate {
    return _heartPoints.any((point) => point.value >= 110);
  }

  /// Null when no reading crossed the threshold, so the banner can omit the
  /// time rather than name one that never happened.
  String? get _alertTime {
    for (final point in _heartPoints.reversed) {
      if (point.value >= 110) {
        return _formatClockTime(point.recordedAt);
      }
    }
    return null;
  }

  String _displayValue(Map<String, dynamic>? reading) {
    final value = _numValue(reading);
    if (value == null) return _notAvailable;
    return value.toStringAsFixed(0);
  }

  double? _numValue(Map<String, dynamic>? reading) {
    final raw = reading?['value'];
    if (raw is num) return raw.toDouble();
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final heartPoints = _heartPoints;
    return Scaffold(
      backgroundColor: _surface,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => _load(syncHealth: true),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 34, 18, 24),
                  children: [
                    _Header(
                      subtitle: _subtitle,
                      syncing: _syncing,
                      onAction: _connected ? _syncNow : _connect,
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      _InlineError(message: _error!),
                    ],
                    const SizedBox(height: 16),
                    if (_hasElevatedHeartRate)
                      _AlertBanner(
                        value: heartPoints
                            .map((point) => point.value.round())
                            .reduce(math.max),
                        time: _alertTime,
                        careManagerFirstName: _careManagerFirstName,
                      ),
                    const SizedBox(height: 16),
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.only(top: 80),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else ...[
                      _HeartRateCard(
                        value: _heartRateDisplay,
                        points: heartPoints,
                      ),
                      const SizedBox(height: 14),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final width = (constraints.maxWidth - 12) / 2;
                          return Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              _MetricCard(
                                width: width,
                                icon: Icons.ssid_chart,
                                value: _spo2Display,
                                unit: _unitFor(_spo2Display, '%'),
                                label: 'SpO₂',
                                caption: _spo2Caption,
                                statusColor: _spo2StatusColor,
                              ),
                              _MetricCard(
                                width: width,
                                icon: Icons.water_drop_outlined,
                                value: _glucoseDisplay,
                                unit: _unitFor(_glucoseDisplay, 'mg/dL'),
                                label: 'Glucose',
                                caption: _captionFor(_glucoseDisplay),
                                statusColor: _statusColorFor(_glucoseDisplay),
                              ),
                              _MetricCard(
                                width: width,
                                icon: Icons.monitor_heart_outlined,
                                value: _bloodPressureDisplay,
                                unit: '',
                                label: 'Blood pressure',
                                caption: _captionFor(_bloodPressureDisplay),
                                statusColor: _statusColorFor(
                                  _bloodPressureDisplay,
                                ),
                              ),
                              _MetricCard(
                                width: width,
                                icon: Icons.thermostat_outlined,
                                value: _temperatureDisplay,
                                unit: '°F',
                                label: 'Temperature',
                                caption: _captionFor(_temperatureDisplay),
                                statusColor: _statusColorFor(
                                  _temperatureDisplay,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const _VitalsBottomNav(),
          ],
        ),
      ),
    );
  }

  String _sourceLabel(String? source) {
    switch (source) {
      case 'health_connect':
        return 'Health Connect';
      case 'apple_health':
        // Not necessarily a watch — could be the iPhone or a third-party app.
        return 'Apple Health';
      default:
        return 'Wearable';
    }
  }

  /// Null when there is no usable timestamp. Callers must drop the "synced …"
  /// clause entirely rather than substitute a placeholder.
  String? _timeAgo(String? value) {
    final recordedAt = DateTime.tryParse(value ?? '');
    if (recordedAt == null) return null;
    final diff = DateTime.now().toUtc().difference(recordedAt.toUtc());
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} hr ago';
    return '${diff.inDays} d ago';
  }

  String _formatClockTime(DateTime value) {
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final minute = value.minute.toString().padLeft(2, '0');
    final suffix = value.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $suffix';
  }

  String _captionFor(String value) {
    return value == _notAvailable ? 'Not available' : 'Normal range';
  }

  Color _statusColorFor(String value) {
    return value == _notAvailable ? _muted : _green;
  }

  String _unitFor(String value, String unit) {
    return value == _notAvailable ? '' : unit;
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

class _HeartPoint {
  const _HeartPoint(this.recordedAt, this.value);

  final DateTime recordedAt;
  final double value;
}

class _Header extends StatelessWidget {
  const _Header({
    required this.subtitle,
    required this.syncing,
    required this.onAction,
  });

  final String subtitle;
  final bool syncing;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Vitals',
                style: TextStyle(
                  color: _ink,
                  fontSize: 31,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: syncing ? 'Syncing' : 'Sync vitals',
          onPressed: syncing ? null : onAction,
          icon: syncing
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.watch_outlined, color: _brand, size: 20),
        ),
      ],
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Text(message, style: const TextStyle(color: _red, fontSize: 13));
  }
}

class _AlertBanner extends StatelessWidget {
  const _AlertBanner({
    required this.value,
    required this.time,
    required this.careManagerFirstName,
  });

  final int value;
  final String? time;

  /// Empty when the profile carries no care manager, in which case the alert
  /// falls back to the generic role rather than naming someone.
  final String careManagerFirstName;

  @override
  Widget build(BuildContext context) {
    final reading = time == null ? '$value bpm' : '$value bpm at $time';
    final notified = careManagerFirstName.isEmpty
        ? 'Your care manager has been notified.'
        : '$careManagerFirstName has been notified.';
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: _warningBg,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _warningBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: _amber, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Elevated heart rate detected',
                  style: TextStyle(
                    color: Color(0xFF7C541A),
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$reading. $notified',
                  style: const TextStyle(
                    color: Color(0xFF7C541A),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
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

class _HeartRateCard extends StatelessWidget {
  const _HeartRateCard({required this.value, required this.points});

  final String value;
  final List<_HeartPoint> points;

  @override
  Widget build(BuildContext context) {
    final chartPoints = _chartPoints;
    final hasData = chartPoints.isNotEmpty;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 17, 14, 16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.eco_outlined, color: _red, size: 17),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Heart rate',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF7F0),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.circle, color: _green, size: 8),
                    SizedBox(width: 5),
                    Text(
                      'Normal',
                      style: TextStyle(
                        color: _green,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                hasData ? _rangeText(chartPoints) : value,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 31,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
              if (hasData || value != _notAvailable) ...[
                const SizedBox(width: 7),
                const Padding(
                  padding: EdgeInsets.only(bottom: 3),
                  child: Text(
                    'bpm now',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            hasData ? _zoneSummary(chartPoints) : 'No readings yet',
            style: const TextStyle(
              color: _muted,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 182,
            child: !hasData
                ? const Center(
                    child: Text(
                      'No heart-rate data in the last 24 hours',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                : CustomPaint(
                    painter: _HeartRateChartPainter(points: chartPoints),
                    child: const SizedBox.expand(),
                  ),
          ),
          const SizedBox(height: 10),
          _HeartAxisLabels(labels: _axisLabels(chartPoints)),
          const SizedBox(height: 16),
          const _ZoneLegend(),
        ],
      ),
    );
  }

  List<_HeartPoint> get _chartPoints {
    final now = DateTime.now();
    final today = points
        .where((point) => _isSameDay(point.recordedAt, now))
        .toList();
    return today.isNotEmpty ? today : points;
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String _rangeText(List<_HeartPoint> points) {
    final values = points.map((point) => point.value.round()).toList();
    return '${values.reduce(math.min)}-${values.reduce(math.max)}';
  }

  String _zoneSummary(List<_HeartPoint> points) {
    final high = points.map((point) => point.value.round()).reduce(math.max);
    final zone = _zoneName(high);
    return 'High of $high bpm in $zone zone';
  }

  String _zoneName(int value) {
    if (value >= 172) return 'peak';
    if (value >= 140) return 'vigorous';
    if (value >= 115) return 'moderate';
    return 'light';
  }

  List<String> _axisLabels(List<_HeartPoint> points) {
    if (points.length < 2) return const ['', '', ''];
    final start = points.first.recordedAt;
    final end = _chartEnd(points);
    final spanMs = end.difference(start).inMilliseconds;
    if (spanMs <= 0) return [_formatAxisTime(start), '', ''];
    final labelCount = spanMs <= const Duration(hours: 2).inMilliseconds
        ? 3
        : 5;
    return List.generate(labelCount, (index) {
      final t = start.add(
        Duration(milliseconds: (spanMs * index / (labelCount - 1)).round()),
      );
      return _formatAxisTime(t);
    });
  }

  DateTime _chartEnd(List<_HeartPoint> points) {
    final start = points.first.recordedAt;
    final end = points.last.recordedAt;
    final minimumEnd = start.add(const Duration(minutes: 15));
    return end.isBefore(minimumEnd) ? minimumEnd : end;
  }

  String _formatAxisTime(DateTime value) {
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final minute = value.minute.toString().padLeft(2, '0');
    final suffix = value.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $suffix';
  }
}

class _HeartAxisLabels extends StatelessWidget {
  const _HeartAxisLabels({required this.labels});

  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final label in labels) Text(label, style: const _AxisStyle()),
      ],
    );
  }
}

class _ZoneLegend extends StatelessWidget {
  const _ZoneLegend();

  @override
  Widget build(BuildContext context) {
    return const Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        _LegendItem(color: Color(0xFF67C8F4), label: 'Light'),
        _LegendItem(color: Color(0xFF7BD88F), label: 'Moderate'),
        _LegendItem(color: Color(0xFFFFC247), label: 'Vigorous'),
        _LegendItem(color: Color(0xFFE16F68), label: 'Peak'),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 10, color: color),
        const SizedBox(width: 7),
        Text(
          label,
          style: const TextStyle(
            color: _muted,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.width,
    required this.icon,
    required this.value,
    required this.unit,
    required this.label,
    required this.caption,
    required this.statusColor,
  });

  final double width;
  final IconData icon;
  final String value;
  final String unit;
  final String label;
  final String caption;
  final Color statusColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Container(
        height: 118,
        padding: const EdgeInsets.fromLTRB(14, 15, 14, 13),
        decoration: _cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: _brand, size: 18),
                const Spacer(),
                Icon(Icons.circle, color: statusColor, size: 8),
              ],
            ),
            const Spacer(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    value,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      height: 1,
                    ),
                  ),
                ),
                if (unit.isNotEmpty && value != _notAvailable) ...[
                  const SizedBox(width: 3),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      unit,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 5),
            Text(
              label,
              style: const TextStyle(
                color: _ink,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              caption,
              style: const TextStyle(
                color: _muted,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeartRateChartPainter extends CustomPainter {
  const _HeartRateChartPainter({required this.points});

  final List<_HeartPoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    const yMin = 30.0;
    const yMax = 172.0;
    const rightScaleWidth = 40.0;
    final plot = Rect.fromLTWH(0, 0, size.width - rightScaleWidth, size.height);
    final start = points.first.recordedAt;
    final minimumEnd = start.add(const Duration(minutes: 15));
    final lastPoint = points.last.recordedAt;
    final end = lastPoint.isBefore(minimumEnd) ? minimumEnd : lastPoint;
    final spanMs = math.max(1, end.difference(start).inMilliseconds);

    double yFor(double value) {
      final clamped = value.clamp(yMin, yMax);
      return plot.bottom - ((clamped - yMin) / (yMax - yMin) * plot.height);
    }

    double xFor(DateTime value) {
      final offset = value.difference(start).inMilliseconds / spanMs;
      return plot.left + (offset.clamp(0.0, 1.0) * plot.width);
    }

    void drawZone(double low, double high, Color color) {
      final rect = Rect.fromLTRB(plot.left, yFor(high), plot.right, yFor(low));
      canvas.drawRect(rect, Paint()..color = color);
    }

    drawZone(30, 115, const Color(0xFFE8F6FD));
    drawZone(115, 140, const Color(0xFFE8F7EB));
    drawZone(140, 172, const Color(0xFFFFF5D8));

    final borderPaint = Paint()
      ..color = _cardBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawRect(plot, borderPaint);

    for (final tick in const [172.0, 140.0, 115.0, 72.0, 30.0]) {
      final y = yFor(tick);
      _drawDottedLine(
        canvas,
        Offset(plot.left, y),
        Offset(plot.right, y),
        _zoneColor(tick),
      );
      _drawScaleLabel(
        canvas,
        tick.round().toString(),
        Offset(plot.right + 10, y),
      );
    }

    if (points.length == 1) {
      final point = points.first;
      canvas.drawCircle(
        Offset(xFor(point.recordedAt), yFor(point.value)),
        3.5,
        Paint()..color = const Color(0xFF67C8F4),
      );
      return;
    }

    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final point = points[i];
      final offset = Offset(xFor(point.recordedAt), yFor(point.value));
      if (i == 0) {
        path.moveTo(offset.dx, offset.dy);
      } else {
        path.lineTo(offset.dx, offset.dy);
      }
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF55BFEF)
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _HeartRateChartPainter oldDelegate) {
    return oldDelegate.points != points;
  }

  Color _zoneColor(double tick) {
    if (tick >= 172) return const Color(0xFFE16F68);
    if (tick >= 140) return const Color(0xFFFFC247);
    if (tick >= 115) return const Color(0xFF7BD88F);
    return const Color(0xFF67C8F4);
  }

  void _drawDottedLine(Canvas canvas, Offset start, Offset end, Color color) {
    const dash = 2.0;
    const gap = 7.0;
    var x = start.dx;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    while (x < end.dx) {
      canvas.drawLine(
        Offset(x, start.dy),
        Offset(math.min(x + dash, end.dx), end.dy),
        paint,
      );
      x += dash + gap;
    }
  }

  void _drawScaleLabel(Canvas canvas, String text, Offset anchor) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: _muted,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, Offset(anchor.dx, anchor.dy - painter.height / 2));
  }
}

class _VitalsBottomNav extends StatelessWidget {
  const _VitalsBottomNav();

  @override
  Widget build(BuildContext context) {
    return AppBottomNav(
      selectedIndex: appNavHome,
      activeColor: _brand,
      inactiveColor: _muted,
      borderColor: _cardBorder,
      onTap: (index) {
        if (index == appNavAppointments) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => const DoctorsScreen(initialTab: 2),
            ),
          );
        } else if (index == appNavServices) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const AppsScreen()),
          );
        } else if (index == appNavMore) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MenuScreen()),
          );
        }
      },
    );
  }
}

class _AxisStyle extends TextStyle {
  const _AxisStyle()
    : super(color: _muted, fontSize: 11, fontWeight: FontWeight.w700);
}

BoxDecoration _cardDecoration() {
  return BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: _cardBorder),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.035),
        blurRadius: 10,
        offset: const Offset(0, 4),
      ),
    ],
  );
}
