import '../../../../core/services/health_services_api.dart';
import '../../domain/repository/family_repository.dart';

class FamilyRepositoryImpl implements FamilyRepository {
  @override
  Future<List<ServicePatientOption>> getFamilyMembers() async {
    final members = await HealthServicesApi.instance.listRequestPatients();
    if (members is List<ServicePatientOption>) return members;
    return const [];
  }
}
