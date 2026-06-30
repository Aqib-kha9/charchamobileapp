import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/issue.dart';

/// Phase 2: Resolution Evidence widget.
/// Displays the authority's "After" photo and lets citizens verify
/// whether the issue is truly resolved (Resolved / Still Not Resolved).
class ResolutionEvidence extends StatefulWidget {
  final Issue issue;
  final ValueChanged<bool>? onVerify;

  const ResolutionEvidence({
    super.key,
    required this.issue,
    this.onVerify,
  });

  @override
  State<ResolutionEvidence> createState() => _ResolutionEvidenceState();
}

class _ResolutionEvidenceState extends State<ResolutionEvidence> {
  bool? _userVote;

  @override
  void initState() {
    super.initState();
    _userVote = widget.issue.hasVerifiedResolution ? true : null;
  }

  @override
  void didUpdateWidget(ResolutionEvidence oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.issue != oldWidget.issue && !widget.issue.hasVerifiedResolution) {
      // If the parent reverted the state (e.g. API failure), reset the local vote
      _userVote = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final issue = widget.issue;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.successLight.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.success.withValues(alpha: 0.25),
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.success,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.verified,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Resolution Evidence',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Text(
                        'Authority uploaded an "After" photo',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // After photo
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                issue.resolutionImageUrl!,
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  height: 200,
                  width: double.infinity,
                  color: AppTheme.successLight.withValues(alpha: 0.15),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.photo_camera_outlined,
                          size: 40, color: AppTheme.success),
                      SizedBox(height: 8),
                      Text(
                        'After Photo',
                        style: TextStyle(
                          color: AppTheme.success,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Resolution note
            if (issue.resolutionNote != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppTheme.divider,
                    width: 1,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.format_quote,
                        size: 16, color: AppTheme.success),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        issue.resolutionNote!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                          height: 1.4,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 14),

            // Verification stats
            Row(
              children: [
                _voteStat(
                  icon: Icons.check_circle,
                  count: issue.resolutionVerifications,
                  label: 'Verified Fixed',
                  color: AppTheme.success,
                ),
                const SizedBox(width: 12),
                _voteStat(
                  icon: Icons.cancel,
                  count: issue.resolutionDisputes,
                  label: 'Still Not Fixed',
                  color: AppTheme.danger,
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Verify buttons
            if (_userVote == null) ...[
              const Text(
                'Was this issue actually resolved?',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _verifyButton(
                      label: 'Resolved',
                      icon: Icons.check,
                      color: AppTheme.success,
                      onTap: () => _castVote(true),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _verifyButton(
                      label: 'Still Not Resolved',
                      icon: Icons.close,
                      color: AppTheme.danger,
                      onTap: () => _castVote(false),
                    ),
                  ),
                ],
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: (_userVote!
                      ? AppTheme.success
                      : AppTheme.danger).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(
                      _userVote! ? Icons.check_circle : Icons.cancel,
                      color: _userVote! ? AppTheme.success : AppTheme.danger,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _userVote!
                            ? 'You verified this as resolved. Thank you for confirming!'
                            : 'You flagged this as still not resolved. The authority has been notified.',
                        style: TextStyle(
                          fontSize: 12,
                          color: _userVote!
                              ? AppTheme.success
                              : AppTheme.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _castVote(bool resolved) {
    setState(() => _userVote = resolved);
    widget.onVerify?.call(resolved);
  }

  Widget _voteStat({
    required IconData icon,
    required int count,
    required String label,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _verifyButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
