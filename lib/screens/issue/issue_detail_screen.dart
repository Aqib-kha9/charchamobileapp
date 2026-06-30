import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../config/theme.dart';
import '../../models/app_user.dart';
import '../../models/issue.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/severity_badge.dart';
import '../../widgets/issue_timeline.dart';
import '../../widgets/priority_badge.dart';
import '../../widgets/resolution_evidence.dart';
import '../../services/api_service.dart';

/// Issue Detail screen — Social post aesthetic for civic issues.
class IssueDetailScreen extends StatefulWidget {
  final Issue issue;
  final AppUser user;

  const IssueDetailScreen({
    super.key,
    required this.issue,
    required this.user,
  });

  @override
  State<IssueDetailScreen> createState() => _IssueDetailScreenState();
}

class _IssueDetailScreenState extends State<IssueDetailScreen> {
  late Issue _issue;

  @override
  void initState() {
    super.initState();
    _issue = widget.issue;
  }

  Future<void> _toggleConfirm() async {
    final bool willConfirm = !_issue.hasConfirmed;

    final oldIssue = _issue;
    setState(() {
      _issue = _issue.copyWith(
        confirmationCount: _issue.confirmationCount + (willConfirm ? 1 : -1),
        hasConfirmed: willConfirm,
      );
    });

    try {
      await ApiService.instance.post('/issues/${_issue.id}/confirm');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(willConfirm ? 'Issue confirmed! Thank you for verifying.' : 'Confirmation removed.'),
            backgroundColor: willConfirm ? AppTheme.success : AppTheme.textSecondary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _issue = oldIssue);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to confirm: $e')),
        );
      }
    }
  }

  Future<void> _toggleSupport() async {
    final bool willSupport = !_issue.hasSupported;

    final oldIssue = _issue;
    setState(() {
      _issue = _issue.copyWith(
        supportCount: _issue.supportCount + (willSupport ? 1 : -1),
        hasSupported: willSupport,
      );
    });

    try {
      await ApiService.instance.post('/issues/${_issue.id}/support');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(willSupport ? 'You supported this issue!' : 'Support removed.'),
            backgroundColor: willSupport ? AppTheme.accent : AppTheme.textSecondary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _issue = oldIssue);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to support: $e')),
        );
      }
    }
  }

  Future<void> _shareIssue() async {
    final shareText = 'Check out this issue on Charcha: ${_issue.title}\\nReported at: ${_issue.areaName}';
    await Clipboard.setData(ClipboardData(text: shareText));

    final oldIssue = _issue;
    setState(() {
      _issue = _issue.copyWith(shareCount: _issue.shareCount + 1);
    });

    try {
      await ApiService.instance.post('/issues/${_issue.id}/share');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Issue link copied to clipboard!'),
            backgroundColor: AppTheme.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _issue = oldIssue);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Issue Details'),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share),
            onPressed: _shareIssue,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Social Post Header
            _buildPostHeader(),
            
            // 2. Post Content (Text)
            _buildPostContent(),
            
            // 3. Media (Image)
            if (_issue.imageUrl != null) _buildPostImage(),
            
            // 4. Intelligence Badges
            _buildBadgesRow(),
            
            const Divider(height: 32, thickness: 8, color: AppTheme.surfaceVariant),
            
            // 4.5 Community Engagement Stats
            _buildEngagementStatsRow(),
            
            const Divider(height: 32, thickness: 8, color: AppTheme.surfaceVariant),
            
            // 5. Timeline (Pipeline)
            _buildTimelineSection(),
            
            const Divider(height: 32, thickness: 8, color: AppTheme.surfaceVariant),
            
            // 6. Resolution Evidence (If resolved)
            if (_issue.isResolved && _issue.hasResolutionEvidence) ...[
              _buildResolutionEvidenceSection(),
              const Divider(height: 32, thickness: 8, color: AppTheme.surfaceVariant),
            ],

            // 7. Department Info
            if (_issue.assignedDepartment != null ||
                _issue.suggestedDepartment != null) ...[
              _buildDepartmentSection(),
              const SizedBox(height: 32),
            ],
            
            const SizedBox(height: 100), // Bottom padding for FAB/Action bar
          ],
        ),
      ),
      bottomNavigationBar: _issue.isResolved ? null : _buildBottomActionBar(),
    );
  }

  Widget _buildPostHeader() {
    final bool isAnonymous = _issue.reporterDisplayName.toLowerCase().contains('anonymous') || 
                             _issue.reporterDisplayName.isEmpty;
    final String displayName = isAnonymous ? 'Verified Citizen' : _issue.reporterDisplayName;
    
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
            child: Icon(
              isAnonymous ? Icons.shield_outlined : Icons.person,
              color: AppTheme.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      displayName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    if (!isAnonymous) ...[
                      const SizedBox(width: 4),
                      const Icon(Icons.verified, color: AppTheme.primary, size: 16),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      _issue.timeAgo,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textHint,
                      ),
                    ),
                    const Text(
                      ' • ',
                      style: TextStyle(color: AppTheme.textHint),
                    ),
                    Expanded(
                      child: Text(
                        _issue.areaName.isEmpty
                            ? 'Unknown Location'
                            : _issue.areaName,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textHint,
                        ),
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
    );
  }

  Widget _buildPostContent() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _issue.title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _issue.description,
            style: const TextStyle(
              fontSize: 15,
              color: AppTheme.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildPostImage() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Image.network(
          _issue.imageUrl!,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Container(
            height: 200,
            color: AppTheme.surfaceVariant,
            child: const Center(child: Icon(Icons.broken_image, size: 40, color: AppTheme.textHint)),
          ),
        ),
      ),
    );
  }

  Widget _buildBadgesRow() {
    final catColor = AppTheme.categoryColor(_issue.category);
    final catIcon = AppTheme.categoryIcon(_issue.category);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          // Category
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: catColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(catIcon, size: 14, color: catColor),
                const SizedBox(width: 4),
                Text(
                  _issue.category,
                  style: TextStyle(
                    color: catColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          // Severity
          SeverityBadge(severity: _issue.severity),
          // Priority
          if (_issue.priorityScore > 0)
            PriorityBadge(
              score: _issue.priorityScore,
              label: _issue.priorityLabel,
            ),
          // Status
          StatusBadge(status: _issue.status),
        ],
      ),
    );
  }

  Widget _buildEngagementStatsRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _statItem(
            icon: Icons.check_circle_outline,
            count: _issue.confirmationCount,
            label: 'Confirmed',
            color: AppTheme.success,
          ),
          _statItem(
            icon: Icons.arrow_upward_rounded,
            count: _issue.supportCount,
            label: 'Supported',
            color: AppTheme.accent,
          ),
          _statItem(
            icon: Icons.timeline,
            count: _issue.timeline.length,
            label: 'Updates',
            color: AppTheme.textSecondary,
          ),
        ],
      ),
    );
  }

  Widget _statItem({
    required IconData icon,
    required int count,
    required String label,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 8),
        Text(
          '$count',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppTheme.textHint,
          ),
        ),
      ],
    );
  }

  Widget _buildTimelineSection() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Issue Lifecycle',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Track exactly where this issue is in the resolution pipeline.',
            style: TextStyle(
              fontSize: 14,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 24),
          // Flattened timeline (no card wrapper)
          IssueTimeline(events: _issue.timeline),
        ],
      ),
    );
  }

  Widget _buildResolutionEvidenceSection() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Resolution Evidence',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          ResolutionEvidence(
            issue: _issue,
            onVerify: (verified) async {
              if (_issue.hasVerifiedResolution) return;

              final oldIssue = _issue;
              setState(() {
                _issue = _issue.copyWith(
                  hasVerifiedResolution: true,
                  resolutionVerifications: verified
                      ? _issue.resolutionVerifications + 1
                      : _issue.resolutionVerifications,
                  resolutionDisputes: !verified
                      ? _issue.resolutionDisputes + 1
                      : _issue.resolutionDisputes,
                );
              });

              try {
                await ApiService.instance.post(
                  '/issues/${_issue.id}/verify-resolution',
                  body: {'isResolved': verified},
                );

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(verified
                          ? 'Marked as Resolved. Thank you for verifying!'
                          : 'Marked as Still Not Resolved. We\'ll flag this for re-inspection.'),
                      backgroundColor: verified ? AppTheme.success : AppTheme.warning,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  setState(() => _issue = oldIssue);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Verification failed: $e')),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDepartmentSection() {
    final dept = _issue.assignedDepartment ?? _issue.suggestedDepartment;
    final isAssigned = _issue.assignedDepartment != null;
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surfaceVariant.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.account_balance, color: AppTheme.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAssigned ? 'Assigned Department' : 'Suggested Department',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    dept ?? '',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomActionBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border(
          top: BorderSide(color: AppTheme.border.withValues(alpha: 0.5)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // Confirm button
            Expanded(
              child: _actionButton(
                icon: _issue.hasConfirmed ? Icons.check_circle : Icons.check_circle_outline,
                label: 'Confirm',
                count: _issue.confirmationCount,
                color: AppTheme.success,
                active: _issue.hasConfirmed,
                onTap: _toggleConfirm,
              ),
            ),
            const SizedBox(width: 12),
            // Support button
            Expanded(
              child: _actionButton(
                icon: _issue.hasSupported ? Icons.arrow_upward : Icons.arrow_upward_rounded,
                label: 'Support',
                count: _issue.supportCount,
                color: AppTheme.accent,
                active: _issue.hasSupported,
                onTap: _toggleSupport,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required int count,
    required Color color,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: active ? color.withValues(alpha: 0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: active ? color : AppTheme.border,
            width: active ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: active ? color : AppTheme.textSecondary, size: 20),
            const SizedBox(width: 6),
            Text(
              count > 0 ? '$label ($count)' : label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                color: active ? color : AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
