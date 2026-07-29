import '../network/api_client.dart';
import 'auth_service.dart';

// ─── Models ───────────────────────────────────────────────────────────────────

class HaKeyFinding {
  final String category;
  final String finding;
  final String severity; // "critical" | "warning" | "normal"
  final String value;
  final String normalRange;

  const HaKeyFinding({
    required this.category,
    required this.finding,
    required this.severity,
    required this.value,
    required this.normalRange,
  });

  factory HaKeyFinding.fromJson(Map<String, dynamic> j) => HaKeyFinding(
        category: _s(j['category']),
        finding: _s(j['finding']),
        severity: _s(j['severity']),
        value: _s(j['value']),
        normalRange: _s(j['normal_range']),
      );
}

class HaRecommendation {
  final String priority; // "high" | "medium" | "low"
  final String area;
  final String suggestion;

  const HaRecommendation({
    required this.priority,
    required this.area,
    required this.suggestion,
  });

  factory HaRecommendation.fromJson(Map<String, dynamic> j) => HaRecommendation(
        priority: _s(j['priority']),
        area: _s(j['area']),
        suggestion: _s(j['suggestion']),
      );
}

class HaAnalysisResult {
  final int overallHealthScore;
  final String summary;
  final List<HaKeyFinding> keyFindings;
  final List<String> riskFactors;
  final List<HaRecommendation> recommendations;
  final List<String> followUpTests;
  final List<String> medicationsNoted;
  final DateTime? analyzedAt;

  const HaAnalysisResult({
    required this.overallHealthScore,
    required this.summary,
    required this.keyFindings,
    required this.riskFactors,
    required this.recommendations,
    required this.followUpTests,
    required this.medicationsNoted,
    required this.analyzedAt,
  });

  factory HaAnalysisResult.fromJson(Map<String, dynamic> j) {
    List<T> listOf<T>(Object? raw, T Function(Map<String, dynamic>) fromJson) {
      if (raw is! List) return [];
      return raw.whereType<Map>().map((e) => fromJson(Map<String, dynamic>.from(e))).toList();
    }

    List<String> strList(Object? raw) {
      if (raw is! List) return [];
      return raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
    }

    return HaAnalysisResult(
      overallHealthScore: j['overall_health_score'] is int
          ? j['overall_health_score'] as int
          : int.tryParse(_s(j['overall_health_score'])) ?? 0,
      summary: _s(j['summary']),
      keyFindings: listOf(j['key_findings'], HaKeyFinding.fromJson),
      riskFactors: strList(j['risk_factors']),
      recommendations: listOf(j['recommendations'], HaRecommendation.fromJson),
      followUpTests: strList(j['follow_up_tests']),
      medicationsNoted: strList(j['medications_noted']),
      analyzedAt: DateTime.tryParse(_s(j['analyzed_at'])),
    );
  }

  /// Label for the overall score.
  String get scoreLabel {
    if (overallHealthScore >= 80) return 'Good Health';
    if (overallHealthScore >= 60) return 'Moderate Attention Needed';
    if (overallHealthScore >= 40) return 'Elevated Risk';
    return 'High Risk / Critical';
  }
}

class HaRound {
  final String id;
  final String userId;
  final int roundNumber;
  final String aiModelUsed;
  final String triggerFileUrl;
  final String triggerFileType;
  final String status; // "pending" | "processing" | "completed" | "failed"
  final String? errorMessage;
  final DateTime? createdAt;
  final HaAnalysisResult? result;

  const HaRound({
    required this.id,
    required this.userId,
    required this.roundNumber,
    required this.aiModelUsed,
    required this.triggerFileUrl,
    required this.triggerFileType,
    required this.status,
    required this.errorMessage,
    required this.createdAt,
    required this.result,
  });

  bool get isCompleted => status == 'completed';
  bool get isFailed => status == 'failed';
  bool get isPending => status == 'pending' || status == 'processing';

  factory HaRound.fromJson(Map<String, dynamic> j) {
    final resultRaw = j['result'];
    return HaRound(
      id: _s(j['id']),
      userId: _s(j['user_id']),
      roundNumber: j['round_number'] is int ? j['round_number'] as int : int.tryParse(_s(j['round_number'])) ?? 0,
      aiModelUsed: _s(j['ai_model_used']),
      triggerFileUrl: _s(j['trigger_file_url']),
      triggerFileType: _s(j['trigger_file_type']),
      status: _s(j['status']).isEmpty ? 'pending' : _s(j['status']),
      errorMessage: j['error_message'] as String?,
      createdAt: DateTime.tryParse(_s(j['created_at'])),
      result: resultRaw is Map
          ? HaAnalysisResult.fromJson(Map<String, dynamic>.from(resultRaw))
          : null,
    );
  }
}

// ─── Service ──────────────────────────────────────────────────────────────────

class HealthAnalysisService {
  HealthAnalysisService._();
  static final instance = HealthAnalysisService._();

  Future<String?> _token() => AuthService.instance.ensureAccessToken();

  String get _userId {
    final user = AuthService.instance.currentUser;
    if (user == null) return '';
    return _s(user['id'] ?? user['user_id']);
  }

  /// GET /api/v1/health-analysis/users/:user_id/latest
  /// Returns the most recent completed round, or null if none exists.
  Future<HaRound?> getLatest({String? userId}) async {
    final uid = userId ?? _userId;
    if (uid.isEmpty) throw const ApiException(401, 'Not authenticated');
    final token = await _token();
    try {
      final res = await ApiClient.instance.get(
        '/api/v1/health-analysis/users/$uid/latest',
        token: token,
      );
      final data = res['data'];
      if (data == null) return null;
      return HaRound.fromJson(Map<String, dynamic>.from(data as Map));
    } on ApiException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  /// GET /api/v1/health-analysis/users/:user_id/history?limit=&offset=
  /// Returns list of all rounds and total count.
  Future<({List<HaRound> rounds, int total})> listHistory({
    String? userId,
    int limit = 50,
    int offset = 0,
  }) async {
    final uid = userId ?? _userId;
    if (uid.isEmpty) throw const ApiException(401, 'Not authenticated');
    final token = await _token();
    final res = await ApiClient.instance.get(
      '/api/v1/health-analysis/users/$uid/history?limit=$limit&offset=$offset',
      token: token,
    );
    final data = res['data'];
    final total = res['total'] is int ? res['total'] as int : int.tryParse(_s(res['total'])) ?? 0;
    final list = data is List
        ? data
            .whereType<Map>()
            .map((e) => HaRound.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <HaRound>[];
    return (rounds: list, total: total);
  }

  /// POST /api/v1/health-analysis/users/:user_id/trigger
  /// Fire-and-forget: triggers a new AI analysis in the background.
  /// Pass [profile] to give the AI patient context (name, age, conditions, etc.).
  Future<void> triggerAnalysis({
    String? userId,
    required String fileUrl,
    required String fileType,
    Map<String, dynamic>? profile,
  }) async {
    final uid = userId ?? _userId;
    if (uid.isEmpty) throw const ApiException(401, 'Not authenticated');
    final token = await _token();
    // Include the caller's profile snapshot when available so the backend
    // AI model has patient context alongside the uploaded document.
    final body = <String, dynamic>{
      'file_url': fileUrl,
      'file_type': fileType,
      if (profile != null && profile.isNotEmpty) 'profile': profile,
    };
    await ApiClient.instance.post(
      '/api/v1/health-analysis/users/$uid/trigger',
      body,
      token: token,
    );
  }
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

String _s(Object? v) => v?.toString() ?? '';
