import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../models/app_user.dart';
import '../../models/department.dart';
import '../../services/authority_management_service.dart';

/// Static list of Lucknow wards (doc §5.1.11.5 — pilot ward: Hazratganj).
/// These are geographical reference areas, not backend-managed data.
const _lucknowWards = <String>[
  'Hazratganj',
  'Indiranagar',
  'Gomti Nagar',
  'Charbagh',
  'Aminabad',
  'Aliganj',
];

/// Department Head — Manage Team screen (doc §5.1.11).
///
/// Lets a department head onboard field workers (ward officers) under their
/// department from predefined templates — tap to assign, pick a ward, done.
///
/// Everything is predefined and tap-to-assign — no free-text input.
class ManageTeamScreen extends StatefulWidget {
  final AppUser user;

  const ManageTeamScreen({super.key, required this.user});

  @override
  State<ManageTeamScreen> createState() => _ManageTeamScreenState();
}

class _ManageTeamScreenState extends State<ManageTeamScreen> {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AuthorityManagementService.instance,
      builder: (context, _) {
        final svc = AuthorityManagementService.instance;
        final deptName = widget.user.department ?? '';
        final department = svc.findDepartmentByName(deptName);
        final workers = svc.fieldWorkersOfDepartment(deptName);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Manage Team'),
            centerTitle: false,
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              _buildIntroCard(deptName, workers.length),
              const SizedBox(height: 16),
              if (department != null) ...[
                _buildDepartmentInfo(department),
                const SizedBox(height: 16),
              ],
              _buildSectionHeader(
                'Your Field Workers',
                '${workers.length} onboarded',
                Icons.groups_outlined,
              ),
              const SizedBox(height: 8),
              if (workers.isEmpty)
                _buildEmptyState()
              else
                ...workers.map((w) => _WorkerCard(worker: w)),
              const SizedBox(height: 24),
              _buildSectionHeader(
                'Onboard New Field Worker',
                'Tap an officer to add',
                Icons.person_add_alt_1,
              ),
              const SizedBox(height: 8),
              _buildOnboardButton(),
            ],
          ),
        );
      },
    );
  }

  // ── Intro card ──

  Widget _buildIntroCard(String deptName, int workerCount) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.engineering, color: AppTheme.onPrimary, size: 22),
              SizedBox(width: 8),
              Text(
                'Your Department Team',
                style: TextStyle(
                  color: AppTheme.onPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            deptName,
            style: TextStyle(
              color: AppTheme.onPrimary.withValues(alpha: 0.9),
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Onboard field workers to handle issues on the ground. '
            'Each worker is scoped to a ward and can update issue status, '
            'upload resolution evidence, and resolve issues.',
            style: TextStyle(
              color: AppTheme.onPrimary.withValues(alpha: 0.9),
              fontSize: 12,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _statChip('Field Workers', '$workerCount'),
              const SizedBox(width: 10),
              _statChip(
                'Wards Covered',
                '${_wardsCoveredCount()}',
              ),
            ],
          ),
        ],
      ),
    );
  }

  int _wardsCoveredCount() {
    final svc = AuthorityManagementService.instance;
    final workers = svc.fieldWorkersOfDepartment(widget.user.department ?? '');
    final wards = workers.map((w) => w.ward).toSet().length;
    return wards;
  }

  Widget _statChip(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: AppTheme.surface.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: AppTheme.onPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: AppTheme.onPrimary.withValues(alpha: 0.85),
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // ── Department info ──

  Widget _buildDepartmentInfo(Department dept) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.domain_outlined,
                  size: 18, color: Color(0xFF1D4ED8)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  dept.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1D4ED8),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            dept.responsibilityArea,
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: dept.handledCategories
                .map((c) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1D4ED8).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        c,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1D4ED8),
                        ),
                      ),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }

  // ── Section header ──

  Widget _buildSectionHeader(String title, String subtitle, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppTheme.textPrimary),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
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

  // ── Empty state ──

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        children: [
          Icon(Icons.group_off_outlined,
              size: 40, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          const Text(
            'No field workers yet',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Onboard your first field worker from the templates below.',
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ── Onboard Form ──

  Widget _buildOnboardButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () => _showOnboardForm(context),
        icon: const Icon(Icons.person_add),
        label: const Text('Onboard Field Worker'),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  void _showOnboardForm(BuildContext context) {
    final deptName = widget.user.department ?? '';
    final department =
        AuthorityManagementService.instance.findDepartmentByName(deptName);
    if (department == null) return;

    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final desigCtrl = TextEditingController();
    String? selectedWard;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
                left: 16, right: 16, top: 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Onboard Field Worker', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Worker Name')),
                  const SizedBox(height: 8),
                  TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email Address')),
                  const SizedBox(height: 8),
                  TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Phone Number')),
                  const SizedBox(height: 8),
                  TextField(controller: desigCtrl, decoration: const InputDecoration(labelText: 'Designation (e.g. Field Officer)')),
                  const SizedBox(height: 16),
                  const Text('Select Ward', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _lucknowWards.map((ward) {
                      final isSelected = selectedWard == ward;
                      return ActionChip(
                        label: Text(ward),
                        avatar: const Icon(Icons.map_outlined, size: 16),
                        backgroundColor: isSelected ? const Color(0xFF1E40AF).withValues(alpha: 0.2) : const Color(0xFF1E40AF).withValues(alpha: 0.06),
                        side: BorderSide(
                            color: isSelected ? const Color(0xFF1E40AF) : const Color(0xFF1E40AF).withValues(alpha: 0.3)),
                        labelStyle: TextStyle(
                          fontSize: 12.5,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w700,
                          color: const Color(0xFF1E40AF),
                        ),
                        onPressed: () {
                          setState(() {
                            selectedWard = ward;
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        if (nameCtrl.text.isEmpty || emailCtrl.text.isEmpty || selectedWard == null) return;
                        final user = await AuthorityManagementService.instance.onboardFieldWorker(
                          dept: department,
                          name: nameCtrl.text,
                          email: emailCtrl.text,
                          phone: phoneCtrl.text,
                          designation: desigCtrl.text,
                          ward: selectedWard!,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (user != null && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('✅ ${nameCtrl.text} onboarded to ${selectedWard}'),
                              behavior: SnackBarBehavior.floating,
                              margin: const EdgeInsets.all(12),
                            ),
                          );
                        } else if (user == null && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('❌ Failed to onboard worker. User might already exist.'),
                              behavior: SnackBarBehavior.floating,
                              backgroundColor: Colors.red,
                              margin: EdgeInsets.all(12),
                            ),
                          );
                        }
                      },
                      child: const Text('Onboard Worker'),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

// ============================================================
// Worker card — shows an onboarded field worker
// ============================================================

class _WorkerCard extends StatelessWidget {
  final AppUser worker;

  const _WorkerCard({required this.worker});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: const Color(0xFF1E40AF).withValues(alpha: 0.1),
            child: const Text('🛡️', style: TextStyle(fontSize: 18)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  worker.name,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  worker.designation ?? 'Field Worker',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.location_on, size: 11,
                        color: Color(0xFF1E40AF)),
                    const SizedBox(width: 3),
                    Text(
                      worker.ward ?? '—',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E40AF),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.phone, size: 11,
                        color: AppTheme.textSecondary),
                    const SizedBox(width: 3),
                    Text(
                      worker.phone ?? '—',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF16A34A).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle, size: 11, color: Color(0xFF16A34A)),
                    SizedBox(width: 3),
                    Text(
                      'Active',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF16A34A),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Initiating Handover for ${worker.name}...'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                child: Row(
                  children: const [
                    Icon(Icons.sync_alt_rounded, size: 12, color: AppTheme.primary),
                    SizedBox(width: 4),
                    Text(
                      'Handover',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

