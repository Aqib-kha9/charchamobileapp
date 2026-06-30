import 'package:flutter/material.dart';

import '../../config/permissions.dart';
import '../../config/theme.dart';
import '../../models/app_user.dart';
import '../../models/issue.dart';
import '../../services/authority_issue_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/priority_badge.dart';
import '../../widgets/severity_badge.dart';
import '../../widgets/status_badge.dart';
import 'authority_issue_detail_screen.dart';

/// Authority Dashboard (doc §5.1.9 + §5.1.11).
///
/// Shows role-scoped stats and the AI Priority Queue — issues sorted by
/// priority score, with overdue/escalated items floated to the top.
class AuthorityDashboardScreen extends StatefulWidget {
  final AppUser user;
  const AuthorityDashboardScreen({super.key, required this.user});

  @override
  State<AuthorityDashboardScreen> createState() =>
      _AuthorityDashboardScreenState();
}

class _AuthorityDashboardScreenState
    extends State<AuthorityDashboardScreen> {
  @override
  void initState() {
    super.initState();
    AuthorityIssueService.instance.load();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AuthorityIssueService.instance,
      builder: (context, _) {
        final stats =
            AuthorityIssueService.instance.statsFor(widget.user);
        final queue =
            AuthorityIssueService.instance.priorityQueue(widget.user);
        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                const Text(
                  'CHARCHA',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 22,
                    letterSpacing: 0.5,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryDark.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'Command Center',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
            centerTitle: false,
          ),
          body: RefreshIndicator(
            onRefresh: () async =>
                setState(() {}),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                _ScopeBanner(user: widget.user),
                const SizedBox(height: 16),
                _StatsGrid(stats: stats),
                const SizedBox(height: 24),
                _SectionTitle(
                  title: 'AI Priority Queue',
                  subtitle:
                      'Sorted by urgency — overdue & escalated first',
                  icon: Icons.auto_awesome,
                ),
                const SizedBox(height: 12),
                if (queue.isEmpty)
                  const EmptyState(
                    icon: Icons.inbox_outlined,
                    title: 'No issues in your scope',
                    subtitle:
                        'Issues routed to your department/ward will appear here.',
                  )
                else
                  ...queue.take(8).map(
                        (i) => _PriorityQueueTile(
                          issue: i,
                          user: widget.user,
                        ),
                      ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ──────────────────────────────────────────────
// Scope banner — shows the authority's data scope
// ──────────────────────────────────────────────
class _ScopeBanner extends StatelessWidget {
  final AppUser user;
  const _ScopeBanner({required this.user});

  @override
  Widget build(BuildContext context) {
    final scope = Permissions.dataScopeFor(user.role);
    final scopeLabel = switch (scope) {
      DataScope.city => 'City-wide',
      DataScope.department => user.department ?? 'Department',
      DataScope.ward => user.ward ?? 'Ward',
      DataScope.none => '—',
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppTheme.surface.withValues(alpha: 0.3),
            child: Text(user.roleEmoji, style: const TextStyle(fontSize: 20)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  style: const TextStyle(
                    color: AppTheme.onPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${user.roleLabel} · $scopeLabel',
                  style: TextStyle(
                    color: AppTheme.onPrimary.withValues(alpha: 0.8),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          if (user.isVerifiedAuthority)
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.surface.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.verified, size: 12, color: AppTheme.onPrimary),
                  SizedBox(width: 4),
                  Text(
                    'Verified',
                    style: TextStyle(
                        color: AppTheme.onPrimary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// Stats grid
// ──────────────────────────────────────────────
class _StatsGrid extends StatelessWidget {
  final AuthorityStats stats;
  const _StatsGrid({required this.stats});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.7,
      children: [
        _StatCard(
          title: 'Active',
          value: '${stats.active}',
          icon: Icons.pending_actions,
          color: AppTheme.info,
        ),
        _StatCard(
          title: 'Resolved',
          value: '${stats.resolved}',
          icon: Icons.check_circle,
          color: AppTheme.success,
        ),
        _StatCard(
          title: 'High Priority',
          value: '${stats.highPriority}',
          icon: Icons.priority_high,
          color: AppTheme.danger,
        ),
        _StatCard(
          title: 'Overdue',
          value: '${stats.overdue}',
          icon: Icons.warning_amber,
          color: AppTheme.warning,
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Icon(icon, color: color, size: 18),
            ],
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// Section title
// ──────────────────────────────────────────────
class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  const _SectionTitle({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppTheme.info.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: AppTheme.info),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ──────────────────────────────────────────────
// Priority queue tile
// ──────────────────────────────────────────────
class _PriorityQueueTile extends StatelessWidget {
  final Issue issue;
  final AppUser user;
  const _PriorityQueueTile({required this.issue, required this.user});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => AuthorityIssueDetailScreen(
                issueId: issue.id,
                user: user,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: issue.imageUrl != null
                    ? Image.network(
                        issue.imageUrl!,
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          width: 56,
                          height: 56,
                          color: Colors.grey.shade200,
                          child: const Icon(Icons.broken_image, size: 20),
                        ),
                      )
                    : Container(
                        width: 56,
                        height: 56,
                        color: Colors.grey.shade200,
                        child: const Icon(Icons.image, size: 20),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (issue.isOverdue || issue.escalationLevel > 0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            if (issue.isOverdue)
                              const _MiniTag(
                                label: 'OVERDUE',
                                color: Color(0xFFEF4444),
                              ),
                            if (issue.isOverdue &&
                                issue.escalationLevel > 0)
                              const SizedBox(width: 6),
                            if (issue.escalationLevel > 0)
                              _MiniTag(
                                label: issue.escalationLevel >= 2
                                    ? 'ESCALATED · SUPER ADMIN'
                                    : 'ESCALATED · DEPT HEAD',
                                color: const Color(0xFFF59E0B),
                              ),
                          ],
                        ),
                      ),
                    Text(
                      issue.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        StatusBadge(status: issue.status, compact: true),
                        SeverityBadge(severity: issue.severity),
                        PriorityBadge(
                          score: issue.priorityScore,
                          label: issue.priorityLabel,
                          compact: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${issue.areaName} · ${issue.ward}',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  final String label;
  final Color color;
  const _MiniTag({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
