import '../../../../core/services/health_services_api.dart';

abstract class MenuRepository {
  Future<Map<String, dynamic>> getProfile();
  Future<List<Map<String, dynamic>>> getLatestVitals();
  Future<List<Map<String, dynamic>>> getCarePlans();
  Future<List<Map<String, dynamic>>> getTodayActions();
  Future<List<ServiceRequestItem>> getMyRequests();
  Future<List<Map<String, dynamic>>> getAppointmentRequests();
  Future<List<ServicePatientOption>> getFamilyMembers();
}
