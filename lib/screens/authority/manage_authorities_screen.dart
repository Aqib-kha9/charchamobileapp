import 'package:flutter/material.dart';

import '../../config/permissions.dart';
import '../../config/app_config.dart';
import '../../config/theme.dart';
import '../../models/app_user.dart';
import '../../models/department.dart';
import '../../services/authority_management_service.dart';

/// Super Admin — Manage Authorities screen (doc §5.1.11).
///
/// Lets the city commissioner:
///   1. Create departments from predefined templates (tap to add).
///   2. Assign a department head to each department (tap to assign).
///   3. See the full org chart: departments → heads → field workers.
///
/// Everything is predefined and tap-to-assign — no free-text input.
class ManageAuthoritiesScreen extends StatefulWidget {
  final AppUser user;

  const ManageAuthoritiesScreen({super.key, required this.user});

  @override
  State<ManageAuthoritiesScreen> createState() =>
      _ManageAuthoritiesScreenState();
}

class _ManageAuthoritiesScreenState extends State<ManageAuthoritiesScreen> {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AuthorityManagementService.instance,
      builder: (context, _) {
        final svc = AuthorityManagementService.instance;
        final departments = svc.departments;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Manage Authorities'),
            centerTitle: false,
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              _buildIntroCard(departments.length),
              const SizedBox(height: 16),
              _buildSectionHeader(
                'Departments',
                '${departments.length} active',
                Icons.domain_outlined,
              ),
              const SizedBox(height: 8),
              ...departments.map((d) => _DepartmentCard(department: d)),
              const SizedBox(height: 24),
              _buildSectionHeader(
                'Add New Department',
                'Tap a template to create',
                Icons.add_circle_outline,
              ),
              const SizedBox(height: 8),
              _buildCreateDepartmentButton(),
              const SizedBox(height: 24),
              _buildOrgSummaryCard(),
            ],
          ),
        );
      },
    );
  }

  // ── Intro card ──

  Widget _buildIntroCard(int deptCount) {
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
              Icon(Icons.admin_panel_settings, color: AppTheme.onPrimary, size: 22),
              SizedBox(width: 8),
              Text(
                'City Command Center',
                style: TextStyle(
                  color: AppTheme.onPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Create departments, assign department heads, and build your '
            'city\'s governance org chart. Everything is one tap away.',
            style: TextStyle(
              color: AppTheme.onPrimary.withValues(alpha: 0.9),
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _statChip('Departments', '$deptCount'),
              const SizedBox(width: 10),
              _statChip(
                'Heads Assigned',
                '${AuthorityManagementService.instance.authoritiesByRole(Role.departmentHead).length}',
              ),
              const SizedBox(width: 10),
              _statChip(
                'Field Workers',
                '${AuthorityManagementService.instance.authoritiesByRole(Role.wardOfficer).length}',
              ),
            ],
          ),
        ],
      ),
    );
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

  // ── Create department button ──

  Widget _buildCreateDepartmentButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () => _showCreateDepartmentForm(context),
        icon: const Icon(Icons.add_business),
        label: const Text('Create New Department'),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  void _showCreateDepartmentForm(BuildContext context) {
    String? selectedDeptName;
    final areaCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    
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
                  const Text('Create Department', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: selectedDeptName,
                    decoration: const InputDecoration(labelText: 'Department Name'),
                    items: AppConfig.departments.map((dept) {
                      return DropdownMenuItem(value: dept, child: Text(dept));
                    }).toList(),
                    onChanged: (val) {
                      setState(() {
                        selectedDeptName = val;
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(controller: areaCtrl, decoration: const InputDecoration(labelText: 'Responsibility Area (e.g. Water Supply)')),
                  const SizedBox(height: 8),
                  TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Description')),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        if (selectedDeptName == null) return;
                        
                        if (AuthorityManagementService.instance.departmentExists(selectedDeptName!)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('⚠️ This department has already been created.'),
                              backgroundColor: Colors.orange,
                            ),
                          );
                          return;
                        }

                        final dept = await AuthorityManagementService.instance.createDepartment(
                          name: selectedDeptName!,
                          responsibilityArea: areaCtrl.text,
                          description: descCtrl.text,
                          handledCategories: ['Other'],
                          serviceArea: 'Lucknow City',
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (dept != null && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('✅ Department ${dept.name} created'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        } else if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('❌ Failed to create department (might already exist in server).'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      },
                      child: const Text('Create Department'),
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

  // ── Org summary ──

  Widget _buildOrgSummaryCard() {
    final svc = AuthorityManagementService.instance;
    final heads = svc.authoritiesByRole(Role.departmentHead);
    final workers = svc.authoritiesByRole(Role.wardOfficer);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F9FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBAE6FD)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.account_tree_outlined,
                  size: 18, color: Color(0xFF0369A1)),
              SizedBox(width: 8),
              Text(
                'Organization Summary',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0369A1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _summaryRow('👑 Super Admin', '1', 'City-wide command'),
          _summaryRow('🏛️ Department Heads', '${heads.length}',
              'Manage departments'),
          _summaryRow('🛡️ Field Workers', '${workers.length}',
              'On-field resolution'),
          const SizedBox(height: 8),
          const Divider(height: 1),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.lightbulb_outline,
                  size: 14, color: Color(0xFF0369A1)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Tip: After assigning a head, log out and tap their card '
                  'on the login screen to explore their view.',
                  style: TextStyle(
                    fontSize: 11,
                    color: const Color(0xFF0369A1).withValues(alpha: 0.85),
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String count, String desc) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFF0369A1).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              count,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0369A1),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: Text(
              desc,
              style: const TextStyle(
                fontSize: 10.5,
                color: AppTheme.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        margin: const EdgeInsets.all(12),
      ),
    );
  }
}

// ============================================================
// Department card — shows the department, its head, and field workers
// ============================================================

class _DepartmentCard extends StatelessWidget {
  final Department department;

  const _DepartmentCard({required this.department});

  @override
  Widget build(BuildContext context) {
    final svc = AuthorityManagementService.instance;
    final head = svc.headOfDepartment(department.name);
    final workers = svc.fieldWorkersOfDepartment(department.name);
    final Color color = const Color(0xFF1E3A8A);
    final IconData icon = Icons.domain;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.divider),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(14),
                topRight: Radius.circular(14),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        department.name,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        department.responsibilityArea,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${workers.length} 👷',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Body: head + workers
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Department head row
                if (head != null)
                  _PersonRow(
                    emoji: '🏛️',
                    name: head.name,
                    role: head.designation ?? 'Department Head',
                    email: head.email,
                    color: color,
                  )
                else
                  _AssignHeadButton(
                    department: department,
                    color: color,
                  ),
                if (workers.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Padding(
                    padding: EdgeInsets.only(left: 2, bottom: 6),
                    child: Text(
                      'Field Workers',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                  ...workers.map(
                    (w) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: _PersonRow(
                        emoji: '🛡️',
                        name: w.name,
                        role: w.designation ?? 'Field Worker',
                        email: w.email,
                        color: color,
                        compact: true,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// Person row (head or field worker)
// ============================================================

class _PersonRow extends StatelessWidget {
  final String emoji;
  final String name;
  final String role;
  final String email;
  final Color color;
  final bool compact;

  const _PersonRow({
    required this.emoji,
    required this.name,
    required this.role,
    required this.email,
    required this.color,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: compact ? 13 : 16,
          backgroundColor: color.withValues(alpha: 0.12),
          child: Text(emoji, style: TextStyle(fontSize: compact ? 13 : 16)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: TextStyle(
                  fontSize: compact ? 12.5 : 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                role,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AppTheme.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        Icon(Icons.check_circle, size: 14, color: color.withValues(alpha: 0.6)),
      ],
    );
  }
}

// ============================================================
// Assign head button — opens a bottom sheet of predefined templates
// ============================================================

class _AssignHeadButton extends StatelessWidget {
  final Department department;
  final Color color;

  const _AssignHeadButton({required this.department, required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => _showAssignSheet(context),
        icon: Icon(Icons.person_add_alt_1, size: 16, color: color),
        label: Text(
          'Assign Department Head',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 10),
          side: BorderSide(color: color.withValues(alpha: 0.4)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          backgroundColor: color.withValues(alpha: 0.04),
        ),
      ),
    );
  }

  void _showAssignSheet(BuildContext context) {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final desigCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            left: 16, right: 16, top: 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Assign Department Head', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Text(department.name, style: TextStyle(fontSize: 14, color: color)),
              const SizedBox(height: 16),
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Officer Name')),
              const SizedBox(height: 8),
              TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email Address')),
              const SizedBox(height: 8),
              TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Phone Number')),
              const SizedBox(height: 8),
              TextField(controller: desigCtrl, decoration: const InputDecoration(labelText: 'Designation (e.g. Chief Engineer)')),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (nameCtrl.text.isEmpty || emailCtrl.text.isEmpty) return;
                    final user = await AuthorityManagementService.instance.assignDepartmentHead(
                      dept: department,
                      name: nameCtrl.text,
                      email: emailCtrl.text,
                      phone: phoneCtrl.text,
                      designation: desigCtrl.text,
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (user != null && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('✅ ${nameCtrl.text} assigned as head of ${department.name}'),
                          behavior: SnackBarBehavior.floating,
                          margin: const EdgeInsets.all(12),
                        ),
                      );
                    } else if (user == null && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('❌ Failed to assign head. User might already exist.'),
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: Colors.red,
                          margin: EdgeInsets.all(12),
                        ),
                      );
                    }
                  },
                  child: const Text('Assign Head'),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }
}

