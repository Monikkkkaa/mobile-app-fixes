import 'package:flutter/material.dart';

class NotificationItem {
  final String id;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String message;
  final String time;
  final bool isUnread;

  const NotificationItem({
    required this.id,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.message,
    required this.time,
    this.isUnread = false,
  });

  NotificationItem copyWith({bool? isUnread}) {
    return NotificationItem(
      id: id,
      icon: icon,
      iconColor: iconColor,
      iconBg: iconBg,
      title: title,
      message: message,
      time: time,
      isUnread: isUnread ?? this.isUnread,
    );
  }
}

abstract class NotificationRepository {
  Future<List<NotificationItem>> fetchNotifications();
  Future<void> markAllRead();
}
