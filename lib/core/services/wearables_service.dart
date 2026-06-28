import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:health/health.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../network/api_client.dart';
import 'auth_service.dart';

const wearablesPeriodicTaskName = 'wearables.periodic.sync';
const wearablesPeriodicTaskId = 'wearables_periodic_sync';

class WearablesService {
  WearablesService._();
  static final instance = WearablesService._();

  static const _lastSyncKey = 'wearables.last_sync_at';
  static const _permissionAskedKey = 'wearables.permission_asked';
  static const _enabledKey = 'wearables.enabled';
  static const _maxSyncBatchSize = 1000;
  static const _deltaOverlap = Duration(minutes: 30);
  static const _androidInitialBackfill = Duration(hours: 24);
  static const _iosInitialBackfill = Duration(days: 7);
  static const _manualRefreshBackfill = Duration(days: 7);

  final Health _health = Health();

  bool get isSupportedPlatform => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  static const List<HealthDataType> _types = [
    HealthDataType.HEART_RATE,
    HealthDataType.BLOOD_OXYGEN,
    HealthDataType.BLOOD_PRESSURE_SYSTOLIC,
    HealthDataType.BLOOD_PRESSURE_DIASTOLIC,
    HealthDataType.BODY_TEMPERATURE,
    HealthDataType.STEPS,
    HealthDataType.SLEEP_ASLEEP,
    HealthDataType.RESPIRATORY_RATE,
    HealthDataType.BLOOD_GLUCOSE,
  ];

  Future<void> initializeBackgroundWorker() async {
    if (kIsWeb) return;
    await Workmanager().initialize(wearablesCallbackDispatcher);
  }

  Future<void> registerPeriodicSync() async {
    if (kIsWeb) return;
    await Workmanager().registerPeriodicTask(
      wearablesPeriodicTaskId,
      wearablesPeriodicTaskName,
      frequency: const Duration(minutes: 15),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
  }

  Future<bool> shouldShowFirstLoginPrompt() async {
    final prefs = await SharedPreferences.getInstance();
    final asked = prefs.getBool(_permissionAskedKey) ?? false;
    if (asked) return false;
    return !await isConnected();
  }

  Future<bool> isConnected() async {
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool(_enabledKey) ?? false)) return false;
    final token = await AuthService.instance.ensureAccessToken();
    if (token == null || token.isEmpty) return false;
    if (!isSupportedPlatform) return false;

    if (Platform.isIOS) {
      await registerPeriodicSync();
      return true;
    }

    final hasPermissions = await hasHealthPermissions();
    await prefs.setBool(_enabledKey, hasPermissions);
    if (hasPermissions) await registerPeriodicSync();
    return hasPermissions;
  }

  Future<bool> hasHealthPermissions() async {
    if (!isSupportedPlatform) return false;
    await _health.configure();
    if (Platform.isIOS) {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_enabledKey) ?? false;
    }
    final types = _availableTypes();
    return (await _readableTypes(types)).isNotEmpty;
  }

  Future<bool> requestPermissionsAndInitialSync() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_permissionAskedKey, true);

    if (!isSupportedPlatform) {
      await prefs.setBool(_enabledKey, false);
      return false;
    }

    await _health.configure();
    final types = _availableTypes();
    final requested = await _health.requestAuthorization(
      types,
      permissions: _readPermissionsFor(types),
    );
    if (!requested) {
      if (!Platform.isAndroid || (await _readableTypes(types)).isEmpty) {
        await prefs.setBool(_enabledKey, false);
        return false;
      }
    }

    if (Platform.isAndroid) {
      final backgroundAvailable = await _health
          .isHealthDataInBackgroundAvailable();
      if (backgroundAvailable) {
        await _health.requestHealthDataInBackgroundAuthorization();
      }
    }

    await prefs.setBool(_enabledKey, true);
    await syncBackfill();
    await registerPeriodicSync();
    return true;
  }

  Future<List<Map<String, dynamic>>> latestReadings() async {
    final token = await AuthService.instance.ensureAccessToken();
    if (token == null || token.isEmpty) return const [];
    final res = await ApiClient.instance.get(
      '/api/v1/vitals/latest',
      token: token,
    );
    final data = res['data'];
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return const [];
  }

  Future<List<Map<String, dynamic>>> recentReadings({
    String? metric,
    DateTime? from,
    DateTime? to,
    int limit = 1000,
  }) async {
    final token = await AuthService.instance.ensureAccessToken();
    if (token == null || token.isEmpty) return const [];
    final params = <String>[
      'limit=$limit',
      if (metric != null && metric.isNotEmpty) 'metric=$metric',
      if (from != null)
        'from=${Uri.encodeQueryComponent(from.toUtc().toIso8601String())}',
      if (to != null)
        'to=${Uri.encodeQueryComponent(to.toUtc().toIso8601String())}',
    ].join('&');
    final res = await ApiClient.instance.get(
      '/api/v1/vitals?$params',
      token: token,
    );
    final data = res['data'];
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return const [];
  }

  Future<Map<String, dynamic>?> latestReadingForMetric(String metric) async {
    final readings = await recentReadings(metric: metric, limit: 1);
    return readings.isEmpty ? null : readings.first;
  }

  Future<int> syncBackfill() async {
    final now = DateTime.now().toUtc();
    final window = isSupportedPlatform && Platform.isIOS
        ? _iosInitialBackfill
        : _androidInitialBackfill;
    return syncRange(now.subtract(window), now);
  }

  Future<int> syncManualRefresh() async {
    final now = DateTime.now().toUtc();
    return syncRange(now.subtract(_manualRefreshBackfill), now);
  }

  Future<int> syncDelta() async {
    if (!await isConnected()) return 0;
    final prefs = await SharedPreferences.getInstance();
    final lastSync = DateTime.tryParse(prefs.getString(_lastSyncKey) ?? '');
    final now = DateTime.now().toUtc();
    final from = lastSync == null
        ? now.subtract(
            Platform.isIOS ? _iosInitialBackfill : _androidInitialBackfill,
          )
        : lastSync.subtract(_deltaOverlap);
    return syncRange(from, now, previousLastSync: lastSync);
  }

  Future<int> syncRange(
    DateTime from,
    DateTime to, {
    DateTime? previousLastSync,
  }) async {
    final token = await AuthService.instance.ensureAccessToken();
    if (token == null || token.isEmpty) return 0;
    if (!isSupportedPlatform) return 0;

    await _health.configure();
    final types = _availableTypes();

    final points = await _readHealthDataPoints(types, from, to);
    final readings = points
        .map(_toReading)
        .whereType<Map<String, dynamic>>()
        .toList();
    final glucoseCount = readings
        .where((reading) => reading['metric'] == 'glucose')
        .length;
    debugPrint(
      'Wearables sync mapped ${readings.length} readings; glucose=$glucoseCount',
    );
    if (readings.isEmpty) {
      return 0;
    }

    var accepted = 0;
    DateTime? lastSyncedAt;
    for (var i = 0; i < readings.length; i += _maxSyncBatchSize) {
      final end = (i + _maxSyncBatchSize).clamp(0, readings.length);
      final batch = readings.sublist(i, end);
      final batchGlucoseCount = batch
          .where((reading) => reading['metric'] == 'glucose')
          .length;
      debugPrint(
        'Posting vitals batch size=${batch.length}; glucose=$batchGlucoseCount',
      );
      final res = await ApiClient.instance.post('/api/v1/vitals/sync', {
        'readings': batch,
      }, token: token);
      accepted += (res['accepted_count'] as num?)?.toInt() ?? batch.length;
      lastSyncedAt =
          DateTime.tryParse(res['last_synced_at']?.toString() ?? '') ??
          lastSyncedAt;
    }

    final nextLastSync = lastSyncedAt ?? to;
    if (previousLastSync == null || nextLastSync.isAfter(previousLastSync)) {
      await _storeLastSync(nextLastSync);
    }
    return accepted;
  }

  Future<void> _storeLastSync(DateTime value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastSyncKey, value.toUtc().toIso8601String());
  }

  List<HealthDataType> _availableTypes() {
    return _types.where(_health.isDataTypeAvailable).toList();
  }

  List<HealthDataAccess> _readPermissionsFor(List<HealthDataType> types) {
    return List<HealthDataAccess>.filled(types.length, HealthDataAccess.READ);
  }

  Future<List<HealthDataType>> _readableTypes(List<HealthDataType> types) async {
    final readable = <HealthDataType>[];
    for (final type in types) {
      final hasPermission =
          await _health.hasPermissions(
            [type],
            permissions: const [HealthDataAccess.READ],
          ) ??
          false;
      if (hasPermission) readable.add(type);
    }
    return readable;
  }

  Future<List<HealthDataPoint>> _readHealthDataPoints(
    List<HealthDataType> types,
    DateTime from,
    DateTime to,
  ) async {
    final points = <HealthDataPoint>[];
    for (final type in types) {
      try {
        final typePoints = await _health.getHealthDataFromTypes(
          types: [type],
          startTime: from.toLocal(),
          endTime: to.toLocal(),
        );
        if (type == HealthDataType.BLOOD_GLUCOSE) {
          debugPrint(
            'Health Connect returned ${typePoints.length} BLOOD_GLUCOSE points',
          );
        }
        points.addAll(typePoints);
      } catch (e) {
        debugPrint('Skipping health type ${type.name}: $e');
      }
    }
    return _health.removeDuplicates(points);
  }

  Map<String, dynamic>? _toReading(HealthDataPoint point) {
    final mapping = _metricFor(point.type);
    if (mapping == null) return null;
    final value = point.value;
    if (value is! NumericHealthValue) return null;
    return {
      'source': point.sourcePlatform == HealthPlatformType.appleHealth
          ? 'apple_health'
          : 'health_connect',
      'metric': mapping.metric,
      'value': value.numericValue,
      'unit': mapping.unit,
      'recorded_at': point.dateTo.toUtc().toIso8601String(),
    };
  }

  _MetricMapping? _metricFor(HealthDataType type) {
    switch (type) {
      case HealthDataType.HEART_RATE:
        return const _MetricMapping('heart_rate', 'bpm');
      case HealthDataType.BLOOD_OXYGEN:
        return const _MetricMapping('spo2', 'percent');
      case HealthDataType.BLOOD_PRESSURE_SYSTOLIC:
        return const _MetricMapping('blood_pressure_systolic', 'mmhg');
      case HealthDataType.BLOOD_PRESSURE_DIASTOLIC:
        return const _MetricMapping('blood_pressure_diastolic', 'mmhg');
      case HealthDataType.BODY_TEMPERATURE:
        return const _MetricMapping('body_temperature', 'celsius');
      case HealthDataType.STEPS:
        return const _MetricMapping('steps', 'count');
      case HealthDataType.SLEEP_ASLEEP:
        return const _MetricMapping('sleep', 'minutes');
      case HealthDataType.RESPIRATORY_RATE:
        return const _MetricMapping('respiratory_rate', 'breaths/min');
      case HealthDataType.BLOOD_GLUCOSE:
        return const _MetricMapping('glucose', 'mg/dl');
      default:
        return null;
    }
  }
}

class _MetricMapping {
  const _MetricMapping(this.metric, this.unit);
  final String metric;
  final String unit;
}

@pragma('vm:entry-point')
void wearablesCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task == wearablesPeriodicTaskName || task == wearablesPeriodicTaskId) {
      try {
        await AuthService.instance.restoreSession();
        await WearablesService.instance.syncDelta();
      } catch (_) {
        return false;
      }
    }
    return true;
  });
}
