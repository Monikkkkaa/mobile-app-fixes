import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/wearables_service.dart';
import '../../../../core/utils/error_handler.dart';

class WearablesState {
  final bool isConnected;
  final bool isSyncing;
  final String? error;
  final List<Map<String, dynamic>> latestVitals;
  final List<Map<String, dynamic>> heartHistory;

  WearablesState({
    this.isConnected = false,
    this.isSyncing = false,
    this.error,
    this.latestVitals = const [],
    this.heartHistory = const [],
  });

  WearablesState copyWith({
    bool? isConnected,
    bool? isSyncing,
    String? error,
    List<Map<String, dynamic>>? latestVitals,
    List<Map<String, dynamic>>? heartHistory,
  }) {
    return WearablesState(
      isConnected: isConnected ?? this.isConnected,
      isSyncing: isSyncing ?? this.isSyncing,
      error: error,
      latestVitals: latestVitals ?? this.latestVitals,
      heartHistory: heartHistory ?? this.heartHistory,
    );
  }
}

class WearablesNotifier extends StateNotifier<WearablesState> {
  WearablesNotifier() : super(WearablesState()) {
    _init();
  }

  Future<void> _init() async {
    final connected = await WearablesService.instance.isConnected();
    if (connected) {
      state = state.copyWith(isConnected: true);
      await loadVitals();
    }
  }

  Future<WearableConnectResult> connect() async {
    final result = await WearablesService.instance.requestPermissionsAndInitialSync();
    if (result.isConnected) {
      state = state.copyWith(isConnected: true, error: null);
      await loadVitals();
    } else {
      state = state.copyWith(error: result.message);
    }
    return result;
  }

  Future<void> disconnect() async {
    await WearablesService.instance.disconnect();
    state = state.copyWith(
      isConnected: false,
      latestVitals: [],
      heartHistory: [],
    );
  }

  Future<void> sync() async {
    if (!state.isConnected) return;
    state = state.copyWith(isSyncing: true, error: null);
    try {
      await WearablesService.instance.syncDelta();
      await loadVitals();
    } catch (e) {
      state = state.copyWith(
        error: ErrorHandler.getMessage(e),
      );
    } finally {
      state = state.copyWith(isSyncing: false);
    }
  }

  Future<void> loadVitals() async {
    try {
      final latest = await WearablesService.instance.latestReadings();
      final history = await WearablesService.instance.recentReadings(metric: 'HEART_RATE');
      state = state.copyWith(latestVitals: latest, heartHistory: history);
    } catch (e) {
      // Non-fatal error during load
    }
  }

  Future<void> openHealthConnectInstall() async {
    await WearablesService.instance.openHealthConnectInstall();
  }
}

final wearablesProvider = StateNotifierProvider<WearablesNotifier, WearablesState>((ref) {
  return WearablesNotifier();
});
