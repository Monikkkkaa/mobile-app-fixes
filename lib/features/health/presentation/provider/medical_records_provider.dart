import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/app_config.dart';
import '../../../profile/presentation/provider/user_provider.dart';
import '../../domain/repository/health_repository.dart';
import '../screens/medical_records_vault_screen.dart';
import 'care_plan_provider.dart';
import '../../../../core/utils/error_handler.dart';

class MedicalRecordsState {
  final bool isUploading;
  final String? error;

  MedicalRecordsState({this.isUploading = false, this.error});

  MedicalRecordsState copyWith({bool? isUploading, String? error, bool clearError = false}) {
    return MedicalRecordsState(
      isUploading: isUploading ?? this.isUploading,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class MedicalRecordsNotifier extends StateNotifier<MedicalRecordsState> {
  final HealthRepository _repository;
  final UserNotifier _userNotifier;
  final UserState _userState;

  MedicalRecordsNotifier(this._repository, this._userNotifier, this._userState) : super(MedicalRecordsState());

  List<String> getCategoryUrls(String key) {
    final profile = _userState.profile ?? {};
    final val = profile[key];
    if (val is List) {
      return val.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
    }
    return [];
  }

  Map<String, dynamic> _buildFullVaultPayload(String targetKey, List<String> updatedUrls) {
    final payload = <String, dynamic>{};
    final keys = kVaultCategories.map((c) => c.key).toList();
    for (final key in keys) {
      if (key == targetKey) {
        payload[key] = updatedUrls;
      } else {
        payload[key] = getCategoryUrls(key);
      }
    }
    return payload;
  }

  Future<bool> uploadDocument(String categoryKey, {
    String? filePath,
    List<int>? fileBytes,
    required String fileName,
  }) async {
    state = state.copyWith(isUploading: true, clearError: true);
    try {
      final newUrl = await _repository.uploadMedicalRecord(
        filePath: filePath,
        fileBytes: fileBytes,
        fileName: fileName,
        type: 'aadhaar', // Document upload type from screen
      );
      String fullUrl = newUrl.startsWith('http') ? newUrl : '${AppConfig.baseUrl}$newUrl';
      
      final currentUrls = getCategoryUrls(categoryKey);
      final updatedUrls = [...currentUrls, fullUrl];
      
      final payload = _buildFullVaultPayload(categoryKey, updatedUrls);
      final success = await _userNotifier.updateProfile(payload);
      
      state = state.copyWith(isUploading: false);
      return success;
    } catch (e) {
      state = state.copyWith(isUploading: false, error: ErrorHandler.getMessage(e));
      return false;
    }
  }

  Future<bool> deleteDocument(String categoryKey, String targetUrl) async {
    state = state.copyWith(isUploading: true, clearError: true);
    try {
      final currentUrls = getCategoryUrls(categoryKey);
      final updatedUrls = currentUrls.where((u) => u != targetUrl).toList();
      
      final payload = _buildFullVaultPayload(categoryKey, updatedUrls);
      final success = await _userNotifier.updateProfile(payload);
      
      state = state.copyWith(isUploading: false);
      return success;
    } catch (e) {
      state = state.copyWith(isUploading: false, error: ErrorHandler.getMessage(e));
      return false;
    }
  }
}

final medicalRecordsProvider = StateNotifierProvider<MedicalRecordsNotifier, MedicalRecordsState>((ref) {
  final repository = ref.watch(healthRepositoryProvider);
  final userNotifier = ref.watch(userProvider.notifier);
  final userState = ref.watch(userProvider);
  return MedicalRecordsNotifier(repository, userNotifier, userState);
});
