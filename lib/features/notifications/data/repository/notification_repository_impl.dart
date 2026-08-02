import 'package:flutter/material.dart';
import '../../domain/repository/notification_repository.dart';

/// In-memory implementation — ready for real API plug-in.
/// Replace [fetchNotifications] with an actual network call when the backend
/// notifications endpoint is available.
class NotificationRepositoryImpl implements NotificationRepository {
  static const _seed = <NotificationItem>[
    NotificationItem(
      id: 'n1',
      icon: Icons.check_circle_outline,
      iconColor: Color(0xFF16A34A),
      iconBg: Color(0xFFEAFBF4),
      title: 'Appointment confirmed',
      message: 'Dr. Prashant Mehta · Tue 10 Jun, 10:30 AM at Breach Candy.',
      time: '2h ago',
      isUnread: true,
    ),
    NotificationItem(
      id: 'n2',
      icon: Icons.warning_amber_rounded,
      iconColor: Color(0xFFF59E0B),
      iconBg: Color(0xFFFFF3D8),
      title: 'Wearable alert',
      message: 'Elevated heart rate (118 bpm) detected at 9:15 AM.',
      time: '5h ago',
      isUnread: true,
    ),
    NotificationItem(
      id: 'n3',
      icon: Icons.explore_outlined,
      iconColor: Color(0xFF4B1FBF),
      iconBg: Color(0xFFF0EAFB),
      title: 'Booking update',
      message: 'Your Soukya retreat request is being arranged by Amit.',
      time: 'Yesterday',
    ),
    NotificationItem(
      id: 'n4',
      icon: Icons.description_outlined,
      iconColor: Color(0xFF4B1FBF),
      iconBg: Color(0xFFF0EAFB),
      title: 'New document',
      message: "ECG Report added to Rajesh's records via ABDM.",
      time: 'Yesterday',
    ),
    NotificationItem(
      id: 'n5',
      icon: Icons.group_outlined,
      iconColor: Color(0xFF4B1FBF),
      iconBg: Color(0xFFF0EAFB),
      title: 'Invitation accepted',
      message: 'Aarav Sharma joined your family plan.',
      time: '2 days ago',
    ),
  ];

  @override
  Future<List<NotificationItem>> fetchNotifications() async {
    // Simulate a small network delay; replace with real API call.
    await Future.delayed(const Duration(milliseconds: 400));
    return List.unmodifiable(_seed);
  }

  @override
  Future<void> markAllRead() async {
    // No-op for now; persist to API when available.
    await Future.delayed(const Duration(milliseconds: 100));
  }
}
