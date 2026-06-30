import 'dart:io';
import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/issue.dart';

/// A flat card that displays a civic issue in a classic "Facebook/LinkedIn" style.
/// This utilizes full width for content so no space is wasted under the avatar.
class IssueCard extends StatelessWidget {
  final Issue issue;
  final VoidCallback? onTap;
  final VoidCallback? onConfirm;
  final VoidCallback? onSupport;
  final VoidCallback? onShare;

  const IssueCard({
    super.key,
    required this.issue,
    this.onTap,
    this.onConfirm,
    this.onSupport,
    this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border.withValues(alpha: 0.5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── 1. Header: Avatar & User Info (Full Width) ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: AppTheme.primary.withValues(alpha: 0.2),
                    backgroundImage: issue.isAnonymous
                        ? null
                        : const NetworkImage('https://i.pravatar.cc/150?u=fake'),
                    child: issue.isAnonymous
                        ? const Icon(Icons.person, color: AppTheme.onPrimary)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                issue.reporterDisplayName,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: onShare,
                              behavior: HitTestBehavior.opaque,
                              child: const Padding(
                                padding: EdgeInsets.all(4.0),
                                child: Icon(Icons.ios_share, color: AppTheme.textHint, size: 20),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Text(
                              issue.timeAgo,
                              style: const TextStyle(fontSize: 12, color: AppTheme.textHint),
                            ),
                            const Text(' • ', style: TextStyle(fontSize: 12, color: AppTheme.textHint)),
                            Expanded(
                              child: Text(
                                issue.areaName.isNotEmpty ? issue.areaName : 'Unknown Location',
                                style: const TextStyle(fontSize: 12, color: AppTheme.textHint),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── 2. Post Content (Full Width) ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    issue.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    issue.description,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppTheme.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── 3. Media (Full Width with padding) ──
            if (issue.imageUrl != null) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: issue.imageUrl!.startsWith('http')
                      ? Image.network(
                          issue.imageUrl!,
                          height: 200,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              _imagePlaceholder(),
                        )
                      : Image.file(
                          File(issue.imageUrl!),
                          height: 200,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              _imagePlaceholder(),
                        ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // ── 4. Civic Tags (Category, Status, Severity) ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildSmallTag(
                    text: issue.category,
                    color: AppTheme.categoryColor(issue.category),
                    icon: AppTheme.categoryIcon(issue.category),
                  ),
                  _buildSmallTag(
                    text: issue.status,
                    color: AppTheme.statusColor(issue.status),
                  ),
                  _buildSmallTag(
                    text: issue.severity,
                    color: AppTheme.severityColor(issue.severity),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ── 5. Actions (Footer) ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Row(
                children: [
                  _socialAction(
                    icon: Icons.check_circle_outline,
                    label: 'Confirm',
                    count: issue.confirmationCount,
                    isActive: issue.hasConfirmed,
                    activeColor: AppTheme.success,
                    onTap: onConfirm,
                  ),
                  const SizedBox(width: 24),
                  _socialAction(
                    icon: Icons.arrow_upward_rounded,
                    label: 'Support',
                    count: issue.supportCount,
                    isActive: issue.hasSupported,
                    activeColor: AppTheme.accent,
                    onTap: onSupport,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildSmallTag({required String text, required Color color, IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            text.toUpperCase(),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _socialAction({
    required IconData icon,
    required String label,
    int? count,
    required bool isActive,
    required Color activeColor,
    VoidCallback? onTap,
  }) {
    final color = isActive ? activeColor : AppTheme.textSecondary;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 6),
            Text(
              (count != null && count > 0) ? '$label ($count)' : label,
              style: TextStyle(
                fontSize: 13,
                color: color,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      height: 200,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Center(
        child: Icon(Icons.broken_image_outlined, size: 48, color: AppTheme.textHint),
      ),
    );
  }
}
