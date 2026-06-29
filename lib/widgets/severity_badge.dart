import 'package:flutter/material.dart';
import '../config/theme.dart';

/// A pill-shaped badge that displays an issue's severity level
/// with the appropriate color coding from the design system.
class SeverityBadge extends StatelessWidget {
  final String severity;
  final bool showIcon;

  const SeverityBadge({
    super.key,
    required this.severity,
    this.showIcon = true,
  });

  IconData _icon() {
    switch (severity) {
      case 'Low':
        return Icons.info_outline;
      case 'Medium':
        return Icons.warning_amber_rounded;
      case 'High':
        return Icons.error_outline;
      case 'Critical':
        return Icons.dangerous_outlined;
      default:
        return Icons.info_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.severityColor(severity);
    final bgColor = AppTheme.severityBgColor(severity);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showIcon) ...[
            Icon(_icon(), size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            severity,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
