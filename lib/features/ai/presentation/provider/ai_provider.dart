import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/health_analysis_service.dart';
import '../../../dashboard/presentation/provider/dashboard_provider.dart';
import '../../domain/repository/ai_repository.dart';
import '../../data/repository/ai_repository_impl.dart';
import '../../../../core/utils/error_handler.dart';

// ─── Repository Provider ──────────────────────────────────────────────────────

final aiRepositoryProvider = Provider<AiRepository>((ref) {
  return AiRepositoryImpl();
});

// ─────────────────────────────────────────────────────────────────────────────
// AI Health Analysis Provider
// ─────────────────────────────────────────────────────────────────────────────

class AiAnalysisState {
  final bool isLoading;
  final bool isRefreshing;
  final HaRound? round;
  final String? error;

  const AiAnalysisState({
    this.isLoading = true,
    this.isRefreshing = false,
    this.round,
    this.error,
  });

  AiAnalysisState copyWith({
    bool? isLoading,
    bool? isRefreshing,
    HaRound? round,
    String? error,
    bool clearRound = false,
    bool clearError = false,
  }) {
    return AiAnalysisState(
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      round: clearRound ? null : (round ?? this.round),
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AiAnalysisNotifier extends StateNotifier<AiAnalysisState> {
  final AiRepository _repo;

  AiAnalysisNotifier(this._repo) : super(const AiAnalysisState()) {
    load();
  }

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final round = await _repo.getLatestAnalysis();
      state = state.copyWith(isLoading: false, round: round, clearRound: round == null);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: ErrorHandler.getMessage(e),
        clearRound: true,
      );
    }
  }

  Future<void> refresh() async {
    if (state.isRefreshing) return;
    state = state.copyWith(isRefreshing: true, clearError: true);
    try {
      final round = await _repo.getLatestAnalysis();
      state = state.copyWith(isRefreshing: false, round: round);
    } catch (_) {
      state = state.copyWith(isRefreshing: false);
    }
  }
}

final aiAnalysisProvider =
    StateNotifierProvider<AiAnalysisNotifier, AiAnalysisState>((ref) {
  return AiAnalysisNotifier(ref.watch(aiRepositoryProvider));
});

// ─────────────────────────────────────────────────────────────────────────────
// AI History Provider
// ─────────────────────────────────────────────────────────────────────────────

class AiHistoryState {
  final bool isLoading;
  final List<HaRound> rounds;
  final int total;
  final String? error;

  const AiHistoryState({
    this.isLoading = true,
    this.rounds = const [],
    this.total = 0,
    this.error,
  });

  AiHistoryState copyWith({
    bool? isLoading,
    List<HaRound>? rounds,
    int? total,
    String? error,
    bool clearError = false,
  }) {
    return AiHistoryState(
      isLoading: isLoading ?? this.isLoading,
      rounds: rounds ?? this.rounds,
      total: total ?? this.total,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AiHistoryNotifier extends StateNotifier<AiHistoryState> {
  final AiRepository _repo;

  AiHistoryNotifier(this._repo) : super(const AiHistoryState()) {
    load();
  }

  Future<void> load({int limit = 50, int offset = 0}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final result = await _repo.listHistory(limit: limit, offset: offset);
      state = state.copyWith(
        isLoading: false,
        rounds: result.rounds,
        total: result.total,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: ErrorHandler.getMessage(e),
      );
    }
  }
}

final aiHistoryProvider =
    StateNotifierProvider<AiHistoryNotifier, AiHistoryState>((ref) {
  return AiHistoryNotifier(ref.watch(aiRepositoryProvider));
});

// ─────────────────────────────────────────────────────────────────────────────
// Sage Chat Provider
// ─────────────────────────────────────────────────────────────────────────────

class SageMessage {
  final String text;
  final bool isUser;
  final TimeOfDay time;

  const SageMessage({
    required this.text,
    required this.isUser,
    required this.time,
  });
}

class SageChatState {
  final List<SageMessage> messages;
  final bool isThinking;
  final bool chatStarted;
  final String userName;
  final String careManagerName;

  const SageChatState({
    this.messages = const [],
    this.isThinking = false,
    this.chatStarted = false,
    this.userName = 'User',
    this.careManagerName = 'your care manager',
  });

  SageChatState copyWith({
    List<SageMessage>? messages,
    bool? isThinking,
    bool? chatStarted,
    String? userName,
    String? careManagerName,
  }) {
    return SageChatState(
      messages: messages ?? this.messages,
      isThinking: isThinking ?? this.isThinking,
      chatStarted: chatStarted ?? this.chatStarted,
      userName: userName ?? this.userName,
      careManagerName: careManagerName ?? this.careManagerName,
    );
  }
}

class SageChatNotifier extends StateNotifier<SageChatState> {
  SageChatNotifier(Map<String, dynamic> profile)
      : super(const SageChatState()) {
    _initProfile(profile);
  }

  void _initProfile(Map<String, dynamic> profile) {
    final name = _firstNonEmpty([
      profile['name'],
      profile['full_name'],
      '${profile['f_name'] ?? ''} ${profile['l_name'] ?? ''}'.trim(),
    ]);
    final manager = profile['care_manager'] is Map
        ? Map<String, dynamic>.from(profile['care_manager'] as Map)
        : <String, dynamic>{};
    final managerName = _firstNonEmpty([
      manager['name'],
      manager['full_name'],
      profile['care_manager_name'],
      profile['careManagerName'],
    ]);

    final firstName = name.isNotEmpty ? _firstName(name) : 'User';
    final cmName = managerName.isNotEmpty ? managerName : 'your care manager';

    state = state.copyWith(userName: firstName, careManagerName: cmName);
  }

  void sendMessage(String text) {
    if (text.trim().isEmpty) return;
    final userMsg = SageMessage(
      text: text.trim(),
      isUser: true,
      time: TimeOfDay.now(),
    );
    state = state.copyWith(
      messages: [...state.messages, userMsg],
      isThinking: true,
      chatStarted: true,
    );

    Future.delayed(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      final reply = SageMessage(
        text: _mockReply(text, state.careManagerName),
        isUser: false,
        time: TimeOfDay.now(),
      );
      state = state.copyWith(
        messages: [...state.messages, reply],
        isThinking: false,
      );
    });
  }

  static String _mockReply(String prompt, String careManagerName) {
    final lower = prompt.toLowerCase();
    if (lower.contains('lab') || lower.contains('hba1c')) {
      return 'Your HbA1c is 8.2%, above the 6.5% target — it reflects average blood sugar over ~3 months. Dr. Mehta added a note in your Thu appointment to discuss adjusting your plan.';
    }
    if (lower.contains('metformin') || lower.contains('medication') || lower.contains('med')) {
      return "Your Metformin 500mg dose was due at 8:00 AM. I've noted that you took it. Would you like me to remind you tomorrow at the same time?";
    }
    if (lower.contains('eat') || lower.contains('food') || lower.contains('diet')) {
      return "Before a lab test, it's best to fast for at least 8–12 hours. Avoid coffee, juice, and any sweetened drinks. Plain water is fine. I can remind you the night before your next test if you'd like!";
    }
    if (lower.contains('remind') || lower.contains('reminder')) {
      return "Done! I've set a reminder for your medications today. I'll also loop in $careManagerName if you miss more than two doses in a row.";
    }
    if (lower.contains('book') || lower.contains('home visit') || lower.contains('visit')) {
      return 'I can help you book a home visit. Should I check availability for this week? Your nearest diagnostics centre is 2.3 km away.';
    }
    if (lower.contains('blood pressure') || lower.contains('bp')) {
      return "Your last recorded blood pressure was 128/82 mmHg on 25 Jun. That's slightly above the ideal range. Dr. Mehta recommends tracking it daily for the next 2 weeks.";
    }
    return "I'm on it! Let me check your latest health data and get back to you. If this needs a human touch, I'll loop in $careManagerName right away.";
  }

  static String _firstName(String full) {
    final parts = full.trim().split(RegExp(r'\s+'));
    return parts.isNotEmpty ? parts.first : full;
  }

  static String _firstNonEmpty(List<Object?> values) {
    for (final v in values) {
      final s = v?.toString().trim() ?? '';
      if (s.isNotEmpty) return s;
    }
    return '';
  }
}

final sageProvider =
    StateNotifierProvider<SageChatNotifier, SageChatState>((ref) {
  final profile = ref.watch(dashboardProvider).profile;
  return SageChatNotifier(profile);
});
