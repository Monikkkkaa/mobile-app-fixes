import '../network/api_client.dart';
import 'auth_service.dart';

/// Patient-facing Care Plan service.
/// All patient endpoints are under /api/v1/me/
/// Response shape from backend: { "message": string, "status": bool, "data": T }
class CarePlanService {
  CarePlanService._();
  static final instance = CarePlanService._();

  Future<String?> _token() => AuthService.instance.ensureAccessToken();

  List<Map<String, dynamic>> _list(dynamic raw) {
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return const [];
  }

  // ── Care Plans ──────────────────────────────────────────────────────────
  // GET /api/v1/me/care-plans
  // Returns []CarePlan — each plan MAY have nested phases/goals/actions
  Future<List<Map<String, dynamic>>> getCarePlans() async {
    final res = await ApiClient.instance.get('/api/v1/me/care-plans', token: await _token());
    return _list(res['data']);
  }

  // GET /api/v1/me/care-plans/:carePlanId
  // Returns full CarePlan with nested phases[], goals[], goals[].actions[]
  Future<Map<String, dynamic>> getCarePlan(String id) async {
    final res = await ApiClient.instance.get('/api/v1/me/care-plans/$id', token: await _token());
    final data = res['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    throw const ApiException(0, 'Invalid care plan response');
  }

  // ── Today Actions ───────────────────────────────────────────────────────
  // GET /api/v1/me/care-plan-actions/today
  // Returns []TodayAction: { id, care_plan_id, goal_id, title, description,
  //   action_type, domain, scheduled_time, target_metric_code, target_value,
  //   target_unit, log_id, log_status, actual_value, actual_unit, completed_at }
  Future<List<Map<String, dynamic>>> getTodayActions() async {
    final res = await ApiClient.instance.get(
      '/api/v1/me/care-plan-actions/today',
      token: await _token(),
    );
    return _list(res['data']);
  }

  // ── Log Action ──────────────────────────────────────────────────────────
  // POST /api/v1/me/care-plan-actions/:actionId/logs
  // Body: ActionLogRequest { log_date, status, completion_source, actual_value,
  //   actual_unit, note, source_observation_id, source_ref_type, source_ref_id }
  Future<void> logAction(
    String actionId, {
    required String status,
    String completionSource = 'patient_self_report',
    String? note,
    double? actualValue,
    String? actualUnit,
  }) async {
    final today = DateTime.now();
    final logDate =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    final body = <String, dynamic>{
      'log_date': logDate,
      'status': status,
      'completion_source': completionSource,
      if (note != null && note.isNotEmpty) 'note': note,
      if (actualValue != null) 'actual_value': actualValue,
      if (actualUnit != null && actualUnit.isNotEmpty) 'actual_unit': actualUnit,
    };
    await ApiClient.instance.post(
      '/api/v1/me/care-plan-actions/$actionId/logs',
      body,
      token: await _token(),
    );
  }

  // ── Observations ─────────────────────────────────────────────────────────
  // GET /api/v1/me/observations?metric_code=&limit=
  // Returns []PatientObservation: { id, patient_id, metric_code, metric_label,
  //   value, unit, observed_at, observed_for_date, source_type, ... }
  Future<List<Map<String, dynamic>>> getObservations({
    String? metricCode,
    int limit = 20,
  }) async {
    final query = <String, String>{'limit': '$limit'};
    if (metricCode != null && metricCode.isNotEmpty) query['metric_code'] = metricCode;
    final suffix = '?${Uri(queryParameters: query).query}';
    final res = await ApiClient.instance.get('/api/v1/me/observations$suffix', token: await _token());
    return _list(res['data']);
  }

  // POST /api/v1/me/observations
  // Body: ObservationRequest { metric_code, metric_label, value, unit,
  //   observed_at, observed_for_date, source_type, source_ref_id }
  Future<void> createObservation({
    required String metricCode,
    required double value,
    required String unit,
    String sourceType = 'manual_patient',
    String? metricLabel,
    String? observedAt,
    String? observedForDate,
  }) async {
    final today = DateTime.now();
    final dateStr =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    await ApiClient.instance.post(
      '/api/v1/me/observations',
      {
        'metric_code': metricCode,
        'metric_label': metricLabel ?? _metricLabel(metricCode),
        'value': value,
        'unit': unit,
        'source_type': sourceType,
        'observed_for_date': observedForDate ?? dateStr,
        if (observedAt != null) 'observed_at': observedAt,
      },
      token: await _token(),
    );
  }

  String _metricLabel(String code) {
    const labels = {
      'daily_steps': 'Daily Steps',
      'weight': 'Weight',
      'hba1c': 'HbA1c',
      'fasting_glucose': 'Fasting Glucose',
      'systolic_bp': 'Systolic BP',
      'diastolic_bp': 'Diastolic BP',
      'sleep_hours': 'Sleep Hours',
      'water_intake': 'Water Intake',
      'heart_rate': 'Heart Rate',
      'spo2': 'SpO₂',
    };
    return labels[code] ?? code.replaceAll('_', ' ');
  }
}
