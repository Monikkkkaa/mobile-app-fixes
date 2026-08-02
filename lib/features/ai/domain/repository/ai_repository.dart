import '../../../../core/services/health_analysis_service.dart';

export '../../../../core/services/health_analysis_service.dart'
    show HaRound, HaAnalysisResult, HaKeyFinding, HaRecommendation;

abstract class AiRepository {
  /// Returns the latest completed AI health analysis round, or null.
  Future<HaRound?> getLatestAnalysis({String? userId});

  /// Returns paginated history of AI health analysis rounds.
  Future<({List<HaRound> rounds, int total})> listHistory({
    String? userId,
    int limit = 50,
    int offset = 0,
  });

  /// Triggers a new AI health analysis in the background (fire-and-forget).
  Future<void> triggerAnalysis({
    String? userId,
    required String fileUrl,
    required String fileType,
    Map<String, dynamic>? profile,
  });
}
