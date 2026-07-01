import 'package:flutter/material.dart';

const appNavHome = 0;
const appNavAppointments = 1;
const appNavServices = 2;
const appNavMore = 3;

class AppBottomNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTap;
  final Color activeColor;
  final Color inactiveColor;
  final Color borderColor;

  const AppBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onTap,
    required this.activeColor,
    this.inactiveColor = const Color(0xFF9CA3AF),
    this.borderColor = const Color(0xFFF3F4F6),
  });

  static const _items = [
    (Icons.home_outlined, 'Home'),
    (Icons.event_available_outlined, 'Appointments'),
    (Icons.work_outline, 'Services'),
    (Icons.more_horiz, 'More'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: borderColor)),
      ),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(_items.length, (index) {
          final selected = index == selectedIndex;
          final item = _items[index];
          return GestureDetector(
            onTap: () => onTap(index),
            behavior: HitTestBehavior.opaque,
            child: SizedBox(
              width: 78,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    item.$1,
                    size: 24,
                    color: selected ? activeColor : inactiveColor,
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      item.$2,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                        color: selected ? activeColor : inactiveColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
