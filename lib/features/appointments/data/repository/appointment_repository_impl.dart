import '../../../../core/network/api_client.dart';
import '../../../../core/services/auth_service.dart';
import '../../domain/repository/appointment_repository.dart';

class AppointmentRepositoryImpl implements AppointmentRepository {
  Future<String?> _token() => AuthService.instance.ensureAccessToken();

  List<Map<String, dynamic>> _list(dynamic raw) {
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return const [];
  }

  Map<String, dynamic> _map(dynamic raw, String errorMsg) {
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    throw ApiException(0, errorMsg);
  }

  @override
  Future<List<Map<String, dynamic>>> getDoctors({
    String? category,
    String? search,
  }) async {
    final query = <String, String>{};
    if (category != null && category.isNotEmpty) query['category'] = category;
    if (search != null && search.isNotEmpty) query['search'] = search;

    final suffix = query.isNotEmpty ? '?${Uri(queryParameters: query).query}' : '';
    final path = '/api/v1/doctor$suffix';

    final res = await ApiClient.instance.get(path, token: await _token());
    return _list(res['data']);
  }

  @override
  Future<Map<String, dynamic>> getDoctor(String doctorId) async {
    final res = await ApiClient.instance.get('/api/v1/doctor/$doctorId', token: await _token());
    return _map(res['data'], 'Invalid doctor response');
  }

  @override
  Future<List<Map<String, dynamic>>> getMyAppointmentRequests() async {
    final res = await ApiClient.instance.get('/api/v1/doctor-requests/mine', token: await _token());
    return _list(res['data']);
  }

  @override
  Future<Map<String, dynamic>> getAppointmentRequest(String requestId) async {
    final res = await ApiClient.instance.get('/api/v1/doctor-requests/$requestId', token: await _token());
    return _map(res['data'], 'Invalid appointment request response');
  }

  @override
  Future<void> submitAppointmentRequest({
    required String patientId,
    required String doctorId,
    required String patientIssue,
    required String description,
    required String specialty,
    required String preferredDate,
    required String preferredTime,
    required String appointmentType,
  }) async {
    await ApiClient.instance.post(
      '/api/v1/doctor-requests',
      {
        'patient_id': patientId,
        'doctor_id': doctorId,
        'doctor_user_id': doctorId,
        'patient_issue': patientIssue,
        'issue': patientIssue,
        'patient_description': description,
        'description': description,
        'specialty': specialty,
        'preferred_date': preferredDate,
        'preferred_time': preferredTime,
        'type': appointmentType,
      },
      token: await _token(),
    );
  }

  @override
  Future<void> cancelAppointmentRequest(String requestId) async {
    await ApiClient.instance.patch(
      '/api/v1/doctor-requests/$requestId',
      {'status': 'cancelled'},
      token: await _token(),
    );
  }
}
