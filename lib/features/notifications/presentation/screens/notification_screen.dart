import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../provider/notification_provider.dart';
import '../../domain/repository/notification_repository.dart';

const _bg    = Color(0xFFF8F7FB);
const _ink   = Color(0xFF111827);
const _muted = Color(0xFF8A8798);
const _brand = Color(0xFF4B1FBF);

// ─── Screen ───────────────────────────────────────────────────────────────────

class NotificationScreen extends ConsumerWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(notificationsProvider);

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: RefreshIndicator(
          color: _brand,
          onRefresh: () => ref.read(notificationsProvider.notifier).refresh(),
          child: _buildBody(context, ref, state),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, WidgetRef ref, NotificationsState state) {
    if (state.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: _brand, strokeWidth: 2.5),
      );
    }

    if (state.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.notifications_off_outlined, color: _muted, size: 48),
              const SizedBox(height: 16),
              const Text(
                'Could not load notifications',
                style: TextStyle(color: _ink, fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                state.error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _muted, fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () => ref.read(notificationsProvider.notifier).refresh(),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Try Again'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _brand,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
      children: [
        _Header(
          hasUnread: state.hasUnread,
          unreadCount: state.unreadCount,
          onMarkAllRead: () => ref.read(notificationsProvider.notifier).markAllRead(),
        ),
        const SizedBox(height: 18),
        if (state.notifications.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Column(
                children: [
                  Icon(Icons.notifications_none_rounded, size: 48, color: _muted),
                  SizedBox(height: 12),
                  Text(
                    'No notifications yet',
                    style: TextStyle(color: _muted, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          )
        else
          ...state.notifications.map((n) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: n.isUnread
                    ? _NotificationCard(item: n)
                    : _NotificationRow(item: n),
              )),
      ],
    );
  }
}

// ─── Header ───────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  final bool hasUnread;
  final int unreadCount;
  final VoidCallback onMarkAllRead;

  const _Header({
    required this.hasUnread,
    required this.unreadCount,
    required this.onMarkAllRead,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: hasUnread ? onMarkAllRead : null,
            style: TextButton.styleFrom(
              foregroundColor: _brand,
              disabledForegroundColor: _muted,
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Mark all read',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Text(
              'Notifications',
              style: TextStyle(color: _ink, fontSize: 28, fontWeight: FontWeight.w900, height: 1),
            ),
            if (unreadCount > 0) ...[
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: _brand,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$unreadCount',
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

// ─── Notification Card (unread — elevated) ────────────────────────────────────

class _NotificationCard extends StatelessWidget {
  final NotificationItem item;
  const _NotificationCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEDEDF2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IconBadge(icon: item.icon, iconColor: item.iconColor, iconBg: item.iconBg),
          const SizedBox(width: 13),
          Expanded(
            child: _NotificationText(
              title: item.title,
              message: item.message,
              time: item.time,
              unread: item.isUnread,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Notification Row (read — flat) ──────────────────────────────────────────

class _NotificationRow extends StatelessWidget {
  final NotificationItem item;
  const _NotificationRow({required this.item});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IconBadge(icon: item.icon, iconColor: item.iconColor, iconBg: item.iconBg),
          const SizedBox(width: 13),
          Expanded(
            child: _NotificationText(
              title: item.title,
              message: item.message,
              time: item.time,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Shared sub-widgets ───────────────────────────────────────────────────────

class _NotificationText extends StatelessWidget {
  final String title;
  final String message;
  final String time;
  final bool unread;

  const _NotificationText({
    required this.title,
    required this.message,
    required this.time,
    this.unread = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(color: _ink, fontSize: 13, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 4),
              Text(
                message,
                style: const TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w700, height: 1.25),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(time, style: const TextStyle(color: _muted, fontSize: 10, fontWeight: FontWeight.w700)),
            if (unread) ...[
              const SizedBox(height: 4),
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(color: _brand, shape: BoxShape.circle),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _IconBadge extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;

  const _IconBadge({required this.icon, required this.iconColor, required this.iconBg});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(11)),
      child: Icon(icon, color: iconColor, size: 18),
    );
  }
}
