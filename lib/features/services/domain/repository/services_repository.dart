import '../../../../core/services/health_services_api.dart';

abstract class ServicesRepository {
  Future<List<HealthServiceItem>> listServices({String? type, String status = 'active'});
  Future<HealthServiceDetail> getService(String serviceId);
  Future<List<ServiceRequestItem>> listMyRequests();
  Future<ServiceRequestDetail> getMyRequest(String requestId);
  Future<ServiceRequestItem> createMyRequest({
    required String serviceId,
    String? patientId,
    String? requestedForUserId,
    String? preferredStartDate,
    String? preferredTime,
    String? preferredDeliveryMode,
    String? patientNotes,
    String? address,
  });
  Future<List<ServicePatientOption>> listRequestPatients();
}
