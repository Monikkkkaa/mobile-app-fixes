abstract class HealthRepository {
  Future<List<Map<String, dynamic>>> getCarePlans();
  Future<Map<String, dynamic>> getCarePlan(String id);
  Future<List<Map<String, dynamic>>> getTodayActions();
  Future<void> logAction(
    String actionId, {
    required String status,
    String completionSource = 'patient_self_report',
    String? note,
    double? actualValue,
    String? actualUnit,
  });
  Future<List<Map<String, dynamic>>> getObservations({
    String? metricCode,
    int limit = 20,
  });
  Future<void> createObservation({
    required String metricCode,
    required double value,
    required String unit,
    String sourceType = 'manual_patient',
    String? metricLabel,
    String? observedAt,
    String? observedForDate,
  });
  Future<String> uploadMedicalRecord({
    String? filePath,
    List<int>? fileBytes,
    required String fileName,
    required String type,
  });
}
