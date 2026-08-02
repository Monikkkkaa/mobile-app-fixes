import '../../../../core/services/health_analysis_service.dart';
import '../../domain/repository/ai_repository.dart';

class AiRepositoryImpl implements AiRepository {
  final HealthAnalysisService _service;

  AiRepositoryImpl({HealthAnalysisService? service})
      : _service = service ?? HealthAnalysisService.instance;

  @override
  Future<HaRound?> getLatestAnalysis({String? userId}) =>
      _service.getLatest(userId: userId);

  @override
  Future<({List<HaRound> rounds, int total})> listHistory({
    String? userId,
    int limit = 50,
    int offset = 0,
  }) =>
      _service.listHistory(userId: userId, limit: limit, offset: offset);

  @override
  Future<void> triggerAnalysis({
    String? userId,
    required String fileUrl,
    required String fileType,
    Map<String, dynamic>? profile,
  }) =>
      _service.triggerAnalysis(
        userId: userId,
        fileUrl: fileUrl,
        fileType: fileType,
        profile: profile,
      );
}
