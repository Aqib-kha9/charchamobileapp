import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/civic_alert.dart';

/// Phase 2: Civic Alert card.
/// Redesigned to match the flat native social media aesthetic.
class AlertCard extends StatelessWidget {
  final CivicAlert alert;
  final VoidCallback? onTap;

  const AlertCard({
    super.key,
    required this.alert,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final typeColor = _typeColor(alert.type);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row (Icon + Source + Title)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon (Avatar style)
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: typeColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      _typeIcon(alert.type),
                      color: typeColor,
                      size: 24,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                // Source and Title
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Source & Time Row
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              alert.source ?? 'Civic Update',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (alert.source != null) ...[
                            const SizedBox(width: 4),
                            const Icon(Icons.verified, color: AppTheme.primary, size: 16),
                          ],
                          const SizedBox(width: 6),
                          Text(
                            '•  ${alert.timeAgo}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.textHint,
                            ),
                          ),
                          const Spacer(),
                          if (!alert.isRead)
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: typeColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      // Title
                      Text(
                        alert.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                          height: 1.4,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // Message (Now taking full width!)
            Text(
              alert.message,
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 16),
            
            // Meta Tags Row (Now taking full width!)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                // Location Tag
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceVariant.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.location_on, size: 14, color: AppTheme.textHint),
                      const SizedBox(width: 4),
                      Text(
                        alert.areaName,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                // Affected Count Tag
                if (alert.affectedCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: typeColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.people_outline, size: 14, color: typeColor),
                        const SizedBox(width: 4),
                        Text(
                          '${alert.affectedCount} affected',
                          style: TextStyle(
                            fontSize: 10,
                            color: typeColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _typeColor(String type) {
    switch (type) {
      case 'outage':
        return const Color(0xFFE53935);
      case 'advisory':
        return const Color(0xFF1E88E5);
      case 'update':
        return const Color(0xFF7B1FA2);
      case 'achievement':
        return const Color(0xFF2E7D32);
      case 'warning':
        return const Color(0xFFFB8C00);
      default:
        return AppTheme.textSecondary;
    }
  }

  IconData _typeIcon(String type) {
    switch (type) {
      case 'outage':
        return Icons.power_off_rounded;
      case 'advisory':
        return Icons.campaign_rounded;
      case 'update':
        return Icons.update_rounded;
      case 'achievement':
        return Icons.emoji_events_rounded;
      case 'warning':
        return Icons.report_problem_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }
}
