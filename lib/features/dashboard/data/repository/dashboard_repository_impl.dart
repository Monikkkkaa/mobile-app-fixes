import '../../../../core/services/health_services_api.dart';
import '../../domain/repository/dashboard_repository.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  final HealthServicesApi _api;

  DashboardRepositoryImpl({HealthServicesApi? api})
      : _api = api ?? HealthServicesApi.instance;

  @override
  Future<List<HealthServiceItem>> getFeaturedServices() async {
    return _api.listServices();
  }
}
