import 'package:flutter/material.dart';
import '../config/theme.dart';

/// Phase 2: AI Priority Score badge.
/// Displays the AI-calculated priority score (0–100) with a color-coded
/// label (Critical / High / Medium / Low).
class PriorityBadge extends StatelessWidget {
  final int score;
  final String label;
  final bool compact;
  final bool showScore;

  const PriorityBadge({
    super.key,
    required this.score,
    required this.label,
    this.compact = false,
    this.showScore = true,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.priorityColor(label);
    final bgColor = AppTheme.priorityBgColor(label);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(compact ? 8 : 10),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.auto_awesome,
            size: compact ? 11 : 13,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            showScore ? '$label · $score' : label,
            style: TextStyle(
              color: color,
              fontSize: compact ? 10 : 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}
