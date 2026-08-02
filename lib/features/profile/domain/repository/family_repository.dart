import '../../../../core/services/health_services_api.dart';

abstract class FamilyRepository {
  Future<List<ServicePatientOption>> getFamilyMembers();
}
