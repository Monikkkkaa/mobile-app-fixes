import '../../../../core/services/health_services_api.dart';
import '../../domain/repository/services_repository.dart';

class ServicesRepositoryImpl implements ServicesRepository {
  @override
  Future<List<HealthServiceItem>> listServices({String? type, String status = 'active'}) {
    return HealthServicesApi.instance.listServices(type: type, status: status);
  }

  @override
  Future<HealthServiceDetail> getService(String serviceId) {
    return HealthServicesApi.instance.getService(serviceId);
  }

  @override
  Future<List<ServiceRequestItem>> listMyRequests() {
    return HealthServicesApi.instance.listMyRequests();
  }

  @override
  Future<ServiceRequestDetail> getMyRequest(String requestId) {
    return HealthServicesApi.instance.getMyRequest(requestId);
  }

  @override
  Future<List<ServicePatientOption>> listRequestPatients() {
    return HealthServicesApi.instance.listRequestPatients();
  }
  @override
  Future<ServiceRequestItem> createMyRequest({
    required String serviceId,
    String? patientId,
    String? requestedForUserId,
    String? preferredStartDate,
    String? preferredTime,
    String? preferredDeliveryMode,
    String? patientNotes,
    String? address,
  }) {
    return HealthServicesApi.instance.createMyRequest(
      serviceId: serviceId,
      patientId: patientId,
      requestedForUserId: requestedForUserId,
      preferredStartDate: preferredStartDate,
      preferredTime: preferredTime,
      preferredDeliveryMode: preferredDeliveryMode,
      patientNotes: patientNotes,
      address: address,
    );
  }
}
