import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/app_user.dart';

/// Phase 2: User Impact Score / Civic Reputation card.
/// Displays the user's impact score, reputation badge, and progress
/// toward the next reputation tier.
class ImpactScoreCard extends StatelessWidget {
  final AppUser user;

  const ImpactScoreCard({
    super.key,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    final badgeColor = _badgeColor(user.impactScore);

    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.heroGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.elevatedShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.25),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    user.reputationEmoji,
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Civic Impact Score',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.onPrimary.withValues(alpha: 0.8),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${user.impactScore}',
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.onPrimary,
                              height: 1,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              ' pts',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.onPrimary.withValues(alpha: 0.7),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    user.reputationBadge,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: user.reputationProgress,
                minHeight: 8,
                backgroundColor: Colors.white.withValues(alpha: 0.25),
                valueColor: AlwaysStoppedAnimation<Color>(AppTheme.onPrimary),
              ),
            ),

            const SizedBox(height: 8),

            // Next tier info
            if (user.nextTierBadge != null)
              Text(
                '${user.pointsToNextTier} pts to reach ${user.nextTierBadge}',
                style: TextStyle(
                  fontSize: 11,
                  color: AppTheme.onPrimary.withValues(alpha: 0.8),
                  fontWeight: FontWeight.w500,
                ),
              )
            else
              Text(
                'Maximum reputation achieved! 🏆',
                style: TextStyle(
                  fontSize: 11,
                  color: AppTheme.onPrimary.withValues(alpha: 0.8),
                  fontWeight: FontWeight.w600,
                ),
              ),

            const SizedBox(height: 16),

            // Stats row
            Row(
              children: [
                _miniStat(
                  icon: Icons.report_outlined,
                  value: '${user.reportsSubmitted}',
                  label: 'Reports',
                ),
                _verticalDivider(),
                _miniStat(
                  icon: Icons.task_alt,
                  value: '${user.issuesResolved}',
                  label: 'Resolved',
                ),
                _verticalDivider(),
                _miniStat(
                  icon: Icons.verified_outlined,
                  value: '${user.verificationsSubmitted}',
                  label: 'Verifications',
                ),
                _verticalDivider(),
                _miniStat(
                  icon: Icons.how_to_reg_outlined,
                  value: '${user.confirmationsSubmitted}',
                  label: 'Confirmations',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniStat({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 18, color: AppTheme.onPrimary),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppTheme.onPrimary,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              color: AppTheme.onPrimary.withValues(alpha: 0.7),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _verticalDivider() {
    return Container(
      height: 32,
      width: 1,
      color: Colors.white.withValues(alpha: 0.2),
    );
  }

  Color _badgeColor(int score) {
    if (score >= 500) return const Color(0xFFFF6F00);
    if (score >= 250) return const Color(0xFF7B1FA2);
    if (score >= 100) return const Color(0xFF1565C0);
    if (score >= 25) return const Color(0xFF2E7D32);
    return const Color(0xFF757575);
  }
}
