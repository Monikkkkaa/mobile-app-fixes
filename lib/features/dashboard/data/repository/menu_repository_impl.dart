import '../../../../core/network/api_client.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/health_services_api.dart';
import '../../../../core/services/wearables_service.dart';
import '../../domain/repository/menu_repository.dart';
import '../../../health/data/repository/health_repository_impl.dart';

class MenuRepositoryImpl implements MenuRepository {
  @override
  Future<Map<String, dynamic>> getProfile() async {
    final res = await AuthService.instance.getProfile();
    return res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{};
  }

  @override
  Future<List<Map<String, dynamic>>> getLatestVitals() async {
    final res = await WearablesService.instance.latestReadings();
    return _mapList(res);
  }

  @override
  Future<List<Map<String, dynamic>>> getCarePlans() async {
    final healthRepo = HealthRepositoryImpl();
    return await healthRepo.getCarePlans();
  }

  @override
  Future<List<Map<String, dynamic>>> getTodayActions() async {
    final healthRepo = HealthRepositoryImpl();
    return await healthRepo.getTodayActions();
  }

  @override
  Future<List<ServiceRequestItem>> getMyRequests() async {
    final res = await HealthServicesApi.instance.listMyRequests();
    if (res is List<ServiceRequestItem>) return res;
    return const [];
  }

  @override
  Future<List<Map<String, dynamic>>> getAppointmentRequests() async {
    final token = await AuthService.instance.ensureAccessToken();
    final data = await ApiClient.instance.get(
      '/api/v1/doctor-requests/mine',
      token: token,
    );
    return _extractList(data);
  }

  @override
  Future<List<ServicePatientOption>> getFamilyMembers() async {
    final res = await HealthServicesApi.instance.listRequestPatients();
    if (res is List<ServicePatientOption>) return res;
    return const [];
  }

  List<Map<String, dynamic>> _mapList(Object? value) {
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  List<Map<String, dynamic>> _extractList(Map<String, dynamic> data) {
    final raw = data['data'];
    if (raw is List) return _mapList(raw);
    if (raw is Map) {
      for (final key in ['requests', 'appointments', 'items', 'results', 'data']) {
        final value = raw[key];
        if (value is List) return _mapList(value);
      }
    }
    for (final key in ['requests', 'appointments', 'items', 'results']) {
      final value = data[key];
      if (value is List) return _mapList(value);
    }
    return const [];
  }
}
