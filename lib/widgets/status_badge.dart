import 'package:flutter/material.dart';
import '../config/theme.dart';

/// A pill-shaped badge that displays an issue's current status
/// with the appropriate color coding from the design system.
class StatusBadge extends StatelessWidget {
  final String status;
  final bool compact;
  final bool showDot;

  const StatusBadge({
    super.key,
    required this.status,
    this.compact = false,
    this.showDot = true,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.statusColor(status);
    final bgColor = AppTheme.statusBgColor(status);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 12,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(compact ? 6 : 20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot)
            Container(
              width: compact ? 6 : 8,
              height: compact ? 6 : 8,
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
          Text(
            status,
            style: TextStyle(
              color: color,
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
