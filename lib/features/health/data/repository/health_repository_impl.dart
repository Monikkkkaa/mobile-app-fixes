import '../../../../core/network/api_client.dart';
import '../../../../core/services/auth_service.dart';
import '../../domain/repository/health_repository.dart';

class HealthRepositoryImpl implements HealthRepository {
  Future<String?> _token() => AuthService.instance.ensureAccessToken();

  List<Map<String, dynamic>> _list(dynamic raw) {
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return const [];
  }

  @override
  Future<List<Map<String, dynamic>>> getCarePlans() async {
    final res = await ApiClient.instance.get('/api/v1/me/care-plans', token: await _token());
    return _list(res['data']);
  }

  @override
  Future<Map<String, dynamic>> getCarePlan(String id) async {
    final res = await ApiClient.instance.get('/api/v1/me/care-plans/$id', token: await _token());
    final data = res['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    throw const ApiException(0, 'Invalid care plan response');
  }

  @override
  Future<List<Map<String, dynamic>>> getTodayActions() async {
    final res = await ApiClient.instance.get(
      '/api/v1/me/care-plan-actions/today',
      token: await _token(),
    );
    return _list(res['data']);
  }

  @override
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

  @override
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

  @override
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

  @override
  Future<String> uploadMedicalRecord({
    String? filePath,
    List<int>? fileBytes,
    required String fileName,
    required String type,
  }) async {
    final response = await ApiClient.instance.uploadFile(
      filePath: filePath,
      fileBytes: fileBytes,
      fileName: fileName,
      type: type,
      token: await _token(),
    );
    final data = response['data'];
    if (data is Map<String, dynamic> && data['url'] is String) {
      return data['url'] as String;
    }
    throw const ApiException(0, 'Server did not return a valid file URL');
  }
}
