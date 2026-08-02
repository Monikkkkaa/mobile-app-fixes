import '../../../../core/services/health_services_api.dart';

abstract class DashboardRepository {
  Future<List<HealthServiceItem>> getFeaturedServices();
}
