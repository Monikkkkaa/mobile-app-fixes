abstract class AppointmentRepository {
  Future<List<Map<String, dynamic>>> getDoctors({
    String? category,
    String? search,
  });

  Future<Map<String, dynamic>> getDoctor(String doctorId);

  Future<List<Map<String, dynamic>>> getMyAppointmentRequests();

  Future<Map<String, dynamic>> getAppointmentRequest(String requestId);

  Future<void> submitAppointmentRequest({
    required String patientId,
    required String doctorId,
    required String patientIssue,
    required String description,
    required String specialty,
    required String preferredDate,
    required String preferredTime,
    required String appointmentType,
  });

  Future<void> cancelAppointmentRequest(String requestId);
}
