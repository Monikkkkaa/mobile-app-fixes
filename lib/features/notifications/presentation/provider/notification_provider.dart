import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repository/notification_repository.dart';
import '../../data/repository/notification_repository_impl.dart';
import '../../../../core/utils/error_handler.dart';

// ─── Repository Provider ──────────────────────────────────────────────────────

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepositoryImpl();
});

// ─── State ────────────────────────────────────────────────────────────────────

class NotificationsState {
  final bool isLoading;
  final List<NotificationItem> notifications;
  final String? error;

  const NotificationsState({
    this.isLoading = true,
    this.notifications = const [],
    this.error,
  });

  bool get hasUnread => notifications.any((n) => n.isUnread);
  int get unreadCount => notifications.where((n) => n.isUnread).length;

  NotificationsState copyWith({
    bool? isLoading,
    List<NotificationItem>? notifications,
    String? error,
    bool clearError = false,
  }) {
    return NotificationsState(
      isLoading: isLoading ?? this.isLoading,
      notifications: notifications ?? this.notifications,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

// ─── Notifier ─────────────────────────────────────────────────────────────────

class NotificationsNotifier extends StateNotifier<NotificationsState> {
  final NotificationRepository _repo;

  NotificationsNotifier(this._repo) : super(const NotificationsState()) {
    refresh();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final items = await _repo.fetchNotifications();
      state = state.copyWith(isLoading: false, notifications: items);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: ErrorHandler.getMessage(e),
      );
    }
  }

  Future<void> markAllRead() async {
    // Optimistically update UI
    final updated = state.notifications.map((n) => n.copyWith(isUnread: false)).toList();
    state = state.copyWith(notifications: updated);
    try {
      await _repo.markAllRead();
    } catch (_) {
      // Silently fail — not critical; UI already updated.
    }
  }
}

// ─── Provider ─────────────────────────────────────────────────────────────────

final notificationsProvider =
    StateNotifierProvider<NotificationsNotifier, NotificationsState>((ref) {
  return NotificationsNotifier(ref.watch(notificationRepositoryProvider));
});
