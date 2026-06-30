import 'package:flutter/material.dart';

import '../../config/permissions.dart';
import '../../config/theme.dart';
import '../../models/app_user.dart';
import '../../services/api_service.dart';
import '../../services/authority_issue_service.dart';
import '../../widgets/empty_state.dart';

/// Authority Analytics (doc §5.1.11.4).
///
/// Shows the authority's Resolution Score, performance metrics, and a
/// downloadable governance report. Permission-gated: only authorities with
/// [Permissions.canViewAnalytics] see this screen.
class AuthorityAnalyticsScreen extends StatefulWidget {
  final AppUser user;
  const AuthorityAnalyticsScreen({super.key, required this.user});

  @override
  State<AuthorityAnalyticsScreen> createState() =>
      _AuthorityAnalyticsScreenState();
}

class _AuthorityAnalyticsScreenState extends State<AuthorityAnalyticsScreen> {
  bool _isLoading = false;
  String? _error;
  List<Map<String, dynamic>> _team = [];
  List<Map<String, dynamic>> _deptPerformance = [];

  @override
  void initState() {
    super.initState();
    AuthorityIssueService.instance.load();
    _loadAuxData();
  }

  /// Fetches team members (authorities) and department performance in
  /// parallel from the backend. Only fetches what the user's role permits.
  Future<void> _loadAuxData() async {
    final canTeam = Permissions.canViewTeamPerformance(widget.user.role);
    final canCity = Permissions.canViewCityAnalytics(widget.user.role);
    if (!canTeam && !canCity) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final futures = <Future<dynamic>>[];
      if (canTeam) futures.add(ApiService.instance.get('/authorities'));
      if (canCity) {
        futures.add(ApiService.instance.get('/analytics/departments'));
      }

      final results = await Future.wait(futures);

      int idx = 0;
      List<Map<String, dynamic>> team = [];
      List<Map<String, dynamic>> depts = [];

      if (canTeam) {
        final data = results[idx++];
        final list = (data is Map ? data['authorities'] : null) as List<dynamic>?
            ??
            [];
        team = list.map((e) => e as Map<String, dynamic>).toList();
      }
      if (canCity) {
        final data = results[idx++];
        final list = (data is Map ? data['performance'] : null) as List<dynamic>?
            ??
            [];
        depts = list.map((e) => e as Map<String, dynamic>).toList();
      }

      if (!mounted) return;
      setState(() {
        _team = team;
        _deptPerformance = depts;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final stats = AuthorityIssueService.instance.statsFor(widget.user);
    final canCity = Permissions.canViewCityAnalytics(widget.user.role);
    final canTeam = Permissions.canViewTeamPerformance(widget.user.role);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
        centerTitle: false,
        actions: [
          IconButton(
            tooltip: 'Download Report',
            icon: const Icon(Icons.download_outlined),
            onPressed: () => _downloadReport(context, stats),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadAuxData,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _ResolutionScoreCard(user: widget.user, stats: stats),
            const SizedBox(height: 16),
            _PerformanceMetrics(user: widget.user, stats: stats),
            const SizedBox(height: 16),
            _StatusBreakdown(stats: stats),
            const SizedBox(height: 16),
            if (canTeam)
              _TeamPerformanceCard(
                user: widget.user,
                team: _team,
                isLoading: _isLoading,
                error: _error,
              ),
            if (canTeam) const SizedBox(height: 16),
            if (canCity)
              _CityOverviewCard(
                performance: _deptPerformance,
                isLoading: _isLoading,
                error: _error,
              ),
          ],
        ),
      ),
    );
  }

  void _downloadReport(BuildContext context, AuthorityStats stats) {
    final report = _buildReport(widget.user, stats);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Governance Report'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Text(
              report,
              style: const TextStyle(
                  fontFamily: 'monospace', fontSize: 12, height: 1.5),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                      'Report generated. In production this downloads a PDF/CSV.'),
                ),
              );
            },
            icon: const Icon(Icons.download, size: 18),
            label: const Text('Download'),
          ),
        ],
      ),
    );
  }

  String _buildReport(AppUser user, AuthorityStats stats) {
    final now = DateTime.now();
    return '''
CHARCHA — GOVERNANCE REPORT
Generated: ${now.day}/${now.month}/${now.year} ${now.hour}:${now.minute.toString().padLeft(2, '0')}
═════════════════════════════════════════════

OFFICER
  Name        : ${user.name}
  Role        : ${user.roleLabel}
  Designation : ${user.designation ?? '—'}
  Department  : ${user.department ?? '—'}
  Ward/Zone   : ${user.ward ?? user.zone ?? 'City-wide'}

PERFORMANCE
  Resolution Score   : ${user.resolutionScore}/100
  Avg Time-to-Resolve: ${user.avgResolutionDaysLabel} days
  Satisfaction       : ${user.satisfactionRatingLabel} / 5.0

ISSUE SUMMARY (your scope)
  Total issues   : ${stats.total}
  Active         : ${stats.active}
  Resolved       : ${stats.resolved}
  High priority  : ${stats.highPriority}
  Overdue        : ${stats.overdue}
  Escalated      : ${stats.escalated}
  Resolution rate: ${stats.resolutionRate.toStringAsFixed(1)}%

═════════════════════════════════════════════
Mohalle Se Mantralay Tak
''';
  }
}

// ──────────────────────────────────────────────
// Resolution score card
// ──────────────────────────────────────────────
class _ResolutionScoreCard extends StatelessWidget {
  final AppUser user;
  final AuthorityStats stats;
  const _ResolutionScoreCard({required this.user, required this.stats});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.military_tech,
                  color: Colors.amber, size: 22),
              const SizedBox(width: 8),
              const Text(
                'Resolution Score',
                style: TextStyle(
                  color: AppTheme.onPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const Spacer(),
              Text(
                '${user.resolutionScore}/100',
                style: const TextStyle(
                  color: AppTheme.onPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 28,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: user.resolutionScore / 100,
              minHeight: 8,
              backgroundColor: AppTheme.surface.withValues(alpha: 0.25),
              valueColor: const AlwaysStoppedAnimation(Colors.amber),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _MiniStat(
                  label: 'Resolved', value: '${stats.resolved}'),
              _MiniStat(
                  label: 'Active', value: '${stats.active}'),
              _MiniStat(
                  label: 'Rate',
                  value: '${stats.resolutionRate.toStringAsFixed(0)}%'),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: AppTheme.onPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: AppTheme.onPrimary.withValues(alpha: 0.8),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// Performance metrics
// ──────────────────────────────────────────────
class _PerformanceMetrics extends StatelessWidget {
  final AppUser user;
  final AuthorityStats stats;
  const _PerformanceMetrics({required this.user, required this.stats});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Performance Metrics',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          const SizedBox(height: 14),
          _MetricRow(
            icon: Icons.timer,
            label: 'Avg. Time to Resolve',
            value: '${user.avgResolutionDaysLabel} days',
            color: const Color(0xFF3B82F6),
          ),
          _MetricRow(
            icon: Icons.star_rate,
            label: 'Community Satisfaction',
            value: '${user.satisfactionRatingLabel} / 5.0',
            color: const Color(0xFFF59E0B),
          ),
          _MetricRow(
            icon: Icons.check_circle,
            label: 'Issues Resolved (lifetime)',
            value: '${user.issuesResolved}',
            color: const Color(0xFF10B981),
          ),
          _MetricRow(
            icon: Icons.warning,
            label: 'Overdue in scope',
            value: '${stats.overdue}',
            color: const Color(0xFFEF4444),
          ),
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  const _MetricRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade700,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// Status breakdown
// ──────────────────────────────────────────────
class _StatusBreakdown extends StatelessWidget {
  final AuthorityStats stats;
  const _StatusBreakdown({required this.stats});

  @override
  Widget build(BuildContext context) {
    final total = stats.total == 0 ? 1 : stats.total;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Status Breakdown',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          const SizedBox(height: 14),
          _Bar(
            label: 'Active',
            value: stats.active,
            total: total,
            color: const Color(0xFF3B82F6),
          ),
          _Bar(
            label: 'Resolved',
            value: stats.resolved,
            total: total,
            color: const Color(0xFF10B981),
          ),
          _Bar(
            label: 'High Priority',
            value: stats.highPriority,
            total: total,
            color: const Color(0xFFEF4444),
          ),
          _Bar(
            label: 'Overdue',
            value: stats.overdue,
            total: total,
            color: const Color(0xFFF59E0B),
          ),
          _Bar(
            label: 'Escalated',
            value: stats.escalated,
            total: total,
            color: const Color(0xFF8B5CF6),
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final String label;
  final int value;
  final int total;
  final Color color;
  const _Bar({
    required this.label,
    required this.value,
    required this.total,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final pct = value / total;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 10,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 28,
            child: Text(
              '$value',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// Team performance (Dept Head / Super Admin)
// ──────────────────────────────────────────────
class _TeamPerformanceCard extends StatelessWidget {
  final AppUser user;
  final List<Map<String, dynamic>> team;
  final bool isLoading;
  final String? error;
  const _TeamPerformanceCard({
    required this.user,
    required this.team,
    required this.isLoading,
    required this.error,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Team Performance',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            user.isSuperAdmin
                ? 'All ward officers across the city'
                : 'Ward officers under ${user.department ?? 'your department'}',
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 12),
          if (isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              ),
            )
          else if (error != null)
            EmptyState(
              icon: Icons.cloud_off_rounded,
              title: 'Failed to load team',
              subtitle: error,
            )
          else if (team.isEmpty)
            const EmptyState(
              icon: Icons.group_off_rounded,
              title: 'No subordinate officers found.',
            )
          else
            ...team.map((a) => _OfficerRow(
                  officer: _Officer(
                    name: (a['name'] ?? 'Unknown') as String,
                    ward: (a['ward'] ?? '—') as String,
                    resolved: (a['resolvedIssues'] ?? 0) as int,
                    score: (a['resolutionScore'] ?? 0) as int,
                    avgDays:
                        ((a['avgResolutionDays'] ?? 0) as num).toDouble(),
                  ),
                )),
        ],
      ),
    );
  }
}

class _Officer {
  final String name;
  final String ward;
  final int resolved;
  final int score;
  final double avgDays;
  const _Officer({
    required this.name,
    required this.ward,
    required this.resolved,
    required this.score,
    required this.avgDays,
  });
}

class _OfficerRow extends StatelessWidget {
  final _Officer officer;
  const _OfficerRow({required this.officer});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: const Color(0xFF1E3A8A).withValues(alpha: 0.1),
            child: Text(
              officer.name.isNotEmpty
                  ? officer.name.substring(0, 1)
                  : '?',
              style: const TextStyle(
                color: Color(0xFF1E3A8A),
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  officer.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                Text(
                  '${officer.ward} · ${officer.resolved} resolved · ${officer.avgDays.toStringAsFixed(1)}d avg',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: officer.score >= 75
                  ? const Color(0xFF10B981).withValues(alpha: 0.12)
                  : const Color(0xFFF59E0B).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${officer.score}',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12,
                color: officer.score >= 75
                    ? const Color(0xFF10B981)
                    : const Color(0xFFF59E0B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// City overview (Super Admin only)
// ──────────────────────────────────────────────
class _CityOverviewCard extends StatelessWidget {
  final List<Map<String, dynamic>> performance;
  final bool isLoading;
  final String? error;
  const _CityOverviewCard({
    required this.performance,
    required this.isLoading,
    required this.error,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.location_city, size: 18,
                  color: Color(0xFF1E3A8A)),
              const SizedBox(width: 8),
              const Text(
                'City Overview',
                style: TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Department-level resolution rates across Lucknow',
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 12),
          if (isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              ),
            )
          else if (error != null)
            EmptyState(
              icon: Icons.cloud_off_rounded,
              title: 'Failed to load overview',
              subtitle: error,
            )
          else if (performance.isEmpty)
            const EmptyState(
              icon: Icons.location_city_rounded,
              title: 'No department performance data available.',
            )
          else
            ...performance.map(
              (d) => _DeptPerfRow(
                name: (d['department'] ?? 'Unknown') as String,
                score: (d['resolutionRate'] ?? 0) as int,
              ),
            ),
        ],
      ),
    );
  }
}

class _DeptPerfRow extends StatelessWidget {
  final String name;
  final int score;
  const _DeptPerfRow({required this.name, required this.score});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              name,
              style: const TextStyle(fontSize: 12.5),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 5,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: score / 100,
                minHeight: 8,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation(
                  score >= 80
                      ? const Color(0xFF10B981)
                      : score >= 70
                          ? const Color(0xFFF59E0B)
                          : const Color(0xFFEF4444),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 32,
            child: Text(
              '$score',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}
