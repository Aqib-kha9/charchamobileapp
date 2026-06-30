import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../config/app_config.dart';
import '../../config/permissions.dart';
import '../../models/app_user.dart';
import '../../models/issue.dart';
import '../../services/authority_issue_service.dart';
import '../../services/authority_management_service.dart';
import '../../widgets/issue_timeline.dart';
import '../../widgets/priority_badge.dart';
import '../../widgets/severity_badge.dart';
import '../../widgets/status_badge.dart';

/// Authority Issue Detail (doc §5.1.11.2 + §5.1.11.3).
///
/// The operational heart of the command center:
/// - Full status pipeline (Reported → Verified → Assigned → In Progress → Resolved)
/// - Assign to a ward officer / re-route to another department (Dept Head+)
/// - Manual escalation up the chain
/// - Resolution evidence upload (after-photo + note) when marking Resolved
///
/// Every action is permission-gated via the RBAC engine.
class AuthorityIssueDetailScreen extends StatefulWidget {
  final String issueId;
  final AppUser user;

  const AuthorityIssueDetailScreen({
    super.key,
    required this.issueId,
    required this.user,
  });

  @override
  State<AuthorityIssueDetailScreen> createState() =>
      _AuthorityIssueDetailScreenState();
}

class _AuthorityIssueDetailScreenState
    extends State<AuthorityIssueDetailScreen> {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AuthorityIssueService.instance,
      builder: (context, _) {
        final issue =
            AuthorityIssueService.instance.findById(widget.issueId);
        if (issue == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Issue not found.')),
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: Text(issue.id.toUpperCase(),
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w700)),
            actions: [
              if (Permissions.canEscalateIssue(widget.user.role) &&
                  issue.status.toLowerCase() != 'resolved')
                IconButton(
                  tooltip: 'Escalate',
                  icon: const Icon(Icons.arrow_upward, size: 20),
                  onPressed: () => _confirmEscalate(issue),
                ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _Header(issue: issue),
              const SizedBox(height: 16),
              _ImageCard(issue: issue),
              const SizedBox(height: 16),
              _MetaGrid(issue: issue),
              const SizedBox(height: 16),
              _StatusPipeline(issue: issue, user: widget.user),
              const SizedBox(height: 16),
              _ActionButtons(issue: issue, user: widget.user),
              const SizedBox(height: 20),
              const _SectionLabel(label: 'Resolution Timeline'),
              const SizedBox(height: 8),
              IssueTimeline(events: issue.timeline),
              if (issue.resolutionImageUrl != null) ...[
                const SizedBox(height: 16),
                const _SectionLabel(label: 'Resolution Evidence'),
                const SizedBox(height: 8),
                _ResolutionEvidence(issue: issue),
              ],
            ],
          ),
        );
      },
    );
  }

  // ── Actions ──

  void _confirmEscalate(Issue issue) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Escalate Issue?'),
        content: Text(
          issue.escalationLevel >= 1
              ? 'This issue is already escalated (level ${issue.escalationLevel}). Escalate further to ${issue.escalationLevel >= 2 ? 'the top' : 'Super Admin'}?'
              : 'This will escalate the issue to the Department Head, creating internal accountability.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Escalate'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      AuthorityIssueService.instance
          .escalateIssue(issue.id, widget.user);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Issue escalated up the chain.'),
            backgroundColor: Color(0xFFF59E0B),
          ),
        );
      }
    }
  }
}

// ──────────────────────────────────────────────
// Header
// ──────────────────────────────────────────────
class _Header extends StatelessWidget {
  final Issue issue;
  const _Header({required this.issue});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            StatusBadge(status: issue.status),
            SeverityBadge(severity: issue.severity),
            PriorityBadge(
              score: issue.priorityScore,
              label: issue.priorityLabel,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          issue.title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          issue.description,
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey.shade700,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

// ──────────────────────────────────────────────
// Image card
// ──────────────────────────────────────────────
class _ImageCard extends StatelessWidget {
  final Issue issue;
  const _ImageCard({required this.issue});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: issue.imageUrl != null
            ? Image.network(
                issue.imageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: Colors.grey.shade200,
                  child: const Icon(Icons.broken_image, size: 40),
                ),
              )
            : Container(
                color: Colors.grey.shade200,
                child: const Icon(Icons.image, size: 40),
              ),
      ),
    );
  }
}

// ──────────────────────────────────────────────
// Meta grid
// ──────────────────────────────────────────────
class _MetaGrid extends StatelessWidget {
  final Issue issue;
  const _MetaGrid({required this.issue});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          _MetaRow(
              label: 'Category', value: issue.category),
          _MetaRow(
              label: 'Department',
              value: issue.assignedDepartment ??
                  issue.suggestedDepartment ??
                  '—'),
          _MetaRow(label: 'Ward', value: issue.ward),
          _MetaRow(label: 'Area', value: issue.areaName),
          _MetaRow(
              label: 'Assigned Officer',
              value: issue.assignedOfficer ?? 'Unassigned'),
          _MetaRow(
              label: 'Community',
              value:
                  '${issue.confirmationCount} confirmed · ${issue.supportCount} supporters'),
          if (issue.dueAt != null)
            _MetaRow(
              label: 'Action Due',
              value:
                  '${issue.dueAt!.day}/${issue.dueAt!.month}/${issue.dueAt!.year}',
              valueColor: issue.isOverdue
                  ? const Color(0xFFEF4444)
                  : null,
            ),
          if (issue.escalationLevel > 0)
            _MetaRow(
              label: 'Escalation',
              value: issue.escalationLevel >= 2
                  ? 'Level 2 — Super Admin'
                  : 'Level 1 — Department Head',
              valueColor: const Color(0xFFF59E0B),
            ),
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _MetaRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: valueColor ?? Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// Status pipeline
// ──────────────────────────────────────────────
class _StatusPipeline extends StatelessWidget {
  final Issue issue;
  final AppUser user;
  const _StatusPipeline({required this.issue, required this.user});

  @override
  Widget build(BuildContext context) {
    final pipeline = Permissions.statusPipeline;
    final currentIndex = pipeline.indexOf(issue.status);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Status Pipeline',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              if (Permissions.canUpdateIssueStatus(user.role) &&
                  issue.status.toLowerCase() != 'resolved')
                TextButton.icon(
                  onPressed: () => _showStatusPicker(context),
                  icon: const Icon(Icons.edit, size: 16),
                  label: const Text('Change'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: List.generate(pipeline.length, (i) {
              final reached = i <= currentIndex;
              final isCurrent = i == currentIndex;
              return Expanded(
                child: Row(
                  children: [
                    Column(
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: reached
                                ? const Color(0xFF10B981)
                                : Colors.grey.shade300,
                          ),
                          child: reached
                              ? const Icon(Icons.check,
                                  size: 14, color: Colors.white)
                              : null,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          pipeline[i],
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: isCurrent
                                ? FontWeight.w800
                                : FontWeight.w500,
                            color: isCurrent
                                ? const Color(0xFF1E3A8A)
                                : Colors.grey.shade600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                    if (i < pipeline.length - 1)
                      Expanded(
                        child: Container(
                          height: 2,
                          margin: const EdgeInsets.only(
                              bottom: 18, left: 2, right: 2),
                          color: i < currentIndex
                              ? const Color(0xFF10B981)
                              : Colors.grey.shade300,
                        ),
                      ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  void _showStatusPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Set Status',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ),
            ...Permissions.statusPipeline.map((s) {
              final valid = Permissions.isValidTransition(issue.status, s);
              return ListTile(
                leading: Icon(
                  s == issue.status
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  size: 20,
                  color: valid
                      ? const Color(0xFF1E3A8A)
                      : Colors.grey.shade400,
                ),
                title: Text(
                  s,
                  style: TextStyle(
                    color: valid ? Colors.black87 : Colors.grey.shade400,
                  ),
                ),
                enabled: valid,
                onTap: valid
                    ? () {
                        AuthorityIssueService.instance
                            .setStatus(issue.id, s, user);
                        Navigator.pop(ctx);
                      }
                    : null,
              );
            }),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────
// Action buttons
// ──────────────────────────────────────────────
class _ActionButtons extends StatelessWidget {
  final Issue issue;
  final AppUser user;
  const _ActionButtons({required this.issue, required this.user});

  @override
  Widget build(BuildContext context) {
    final canUpdate =
        Permissions.canUpdateIssueStatus(user.role) &&
        issue.status.toLowerCase() != 'resolved';
    final canAssign = Permissions.canAssignIssue(user.role);
    final canReroute = Permissions.canRerouteIssue(user.role);
    final canResolve = Permissions.canUploadResolutionEvidence(user.role) &&
        issue.status.toLowerCase() != 'resolved';

    final next = Permissions.nextStatus(issue.status);

    return Column(
      children: [
        if (canUpdate && next != null)
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {
                AuthorityIssueService.instance
                    .advanceStatus(issue.id, user);
              },
              icon: const Icon(Icons.arrow_forward, size: 18),
              label: Text('Advance to "$next"'),
            ),
          ),
        if (canUpdate && next != null) const SizedBox(height: 10),
        if (canResolve)
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
              ),
              onPressed: () => _showResolveSheet(context),
              icon: const Icon(Icons.task_alt, size: 18),
              label: const Text('Mark Resolved + Upload Evidence'),
            ),
          ),
        if (canResolve) const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          children: [
            if (canAssign)
              _SecondaryButton(
                label: 'Assign',
                icon: Icons.person_add_alt,
                onTap: () => _showAssignSheet(context),
              ),
            if (canReroute)
              _SecondaryButton(
                label: 'Re-route',
                icon: Icons.swap_horiz,
                onTap: () => _showRerouteSheet(context),
              ),
          ],
        ),
      ],
    );
  }

  void _showResolveSheet(BuildContext context) {
    File? imageFile;
    final noteCtrl = TextEditingController();
    bool isUploading = false;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => Padding(
          padding: EdgeInsets.fromLTRB(
            16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Resolution Evidence',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                'Mandatory: upload an after-photo and a short note. '
                'This becomes part of the public timeline.',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.warning_amber_rounded, size: 16, color: Color(0xFFD97706)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Live Camera Only: EXIF GPS & Timestamp will be verified to prevent fake resolutions.',
                        style: TextStyle(fontSize: 11, color: Color(0xFFD97706), fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // ── After-photo picker ──
              GestureDetector(
                onTap: isUploading
                    ? null
                    : () async {
                        final picker = ImagePicker();
                        final picked = await picker.pickImage(
                          source: ImageSource.camera,
                          imageQuality: 85,
                        );
                        if (picked != null) {
                          setSt(() => imageFile = File(picked.path));
                        }
                      },
                child: Container(
                  height: 140,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: imageFile != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(imageFile!, fit: BoxFit.cover),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.camera_alt, size: 32, color: Colors.grey.shade500),
                            const SizedBox(height: 8),
                            Text(
                              'Tap to capture after-photo',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Resolution note',
                  hintText: 'e.g. Pothole filled, road tested.',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981),
                ),
                onPressed: isUploading
                    ? null
                    : () async {
                        if (imageFile == null || noteCtrl.text.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  'Both the after-photo and note are required.'),
                            ),
                          );
                          return;
                        }
                        setSt(() => isUploading = true);
                        final ok =
                            await AuthorityIssueService.instance
                                .uploadResolutionEvidence(
                          issue.id,
                          imageFile: imageFile!,
                          note: noteCtrl.text.trim(),
                          by: user,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(ok
                                  ? 'Resolution evidence uploaded.'
                                  : 'Upload failed. Please try again.'),
                            ),
                          );
                        }
                      },
                icon: isUploading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check, size: 18),
                label: Text(isUploading ? 'Uploading…' : 'Mark Resolved'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAssignSheet(BuildContext context) {
    // Fetch real ward officers from the backend.
    final officers = AuthorityManagementService.instance
        .authoritiesByRole(Role.wardOfficer);
    String? selectedOfficerId;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Assign to Ward Officer',
                  style: TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 16),
                ),
              ),
              if (officers.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'No ward officers found. Ask a Super Admin to onboard field workers first.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                )
              else
                RadioGroup<String>(
                  groupValue: selectedOfficerId,
                  onChanged: (v) => setSt(() => selectedOfficerId = v),
                  child: Column(
                    children: [
                      ...officers.map(
                        (o) => RadioListTile<String>(
                          value: o.id,
                          title: Text(o.name),
                          subtitle: Text(
                            '${o.designation ?? 'Ward Officer'}'
                            '${o.ward != null ? ' • ${o.ward}' : ''}',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(
                  onPressed: selectedOfficerId == null
                      ? null
                      : () {
                          AuthorityIssueService.instance.assignIssue(
                            issue.id,
                            officer: selectedOfficerId,
                            by: user,
                          );
                          Navigator.pop(ctx);
                        },
                  child: const Text('Assign'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showRerouteSheet(BuildContext context) {
    String? selectedDept;
    showModalBottomSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Re-route to Department',
                  style: TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 16),
                ),
              ),
              RadioGroup<String>(
                groupValue: selectedDept,
                onChanged: (v) => setSt(() => selectedDept = v),
                child: Column(
                  children: [
                    ...AppConfig.departments.map(
                      (d) => RadioListTile<String>(
                        value: d,
                        title: Text(d),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(
                  onPressed: selectedDept == null
                      ? null
                      : () {
                          AuthorityIssueService.instance.rerouteIssue(
                            issue.id,
                            selectedDept!,
                            user,
                          );
                          Navigator.pop(ctx);
                        },
                  child: const Text('Re-route'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SecondaryButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const _SecondaryButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16),
      label: Text(label),
    );
  }
}

// ──────────────────────────────────────────────
// Resolution evidence
// ──────────────────────────────────────────────
class _ResolutionEvidence extends StatelessWidget {
  final Issue issue;
  const _ResolutionEvidence({required this.issue});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF10B981).withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: const Color(0xFF10B981).withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.verified, size: 18,
                  color: Color(0xFF10B981)),
              const SizedBox(width: 8),
              const Text(
                'Resolved',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF10B981),
                ),
              ),
              const Spacer(),
              Text(
                '${issue.resolutionVerifications} verified · '
                '${issue.resolutionDisputes} disputed',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (issue.resolutionImageUrl != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                issue.resolutionImageUrl!,
                height: 160,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  height: 160,
                  color: Colors.grey.shade200,
                  child: const Icon(Icons.broken_image),
                ),
              ),
            ),
          const SizedBox(height: 10),
          Text(
            issue.resolutionNote ?? '',
            style: TextStyle(
              fontSize: 12.5,
              color: Colors.grey.shade800,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 14,
      ),
    );
  }
}

