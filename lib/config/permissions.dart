import 'app_config.dart';

/// CHARCHA Role-Based Access Control (RBAC) Engine
/// ─────────────────────────────────────────────────────────
/// Implements the Authority Onboarding & Governance Model (doc §5.1.11).
///
/// Role Hierarchy:
///   citizen            → public-facing app (report, verify, support, track)
///   ward_officer       → field officer scoped to ONE ward/zone
///   department_head    → chief engineer / dept head, sees whole department
///   super_admin        → Municipal Commissioner / Smart City officer, city-wide
///
/// Every screen, every action, and every data scope is gated through this file.
/// The UI never hard-codes "if role == X"; it always asks `Permissions.can(user, ...)`.
class Permissions {
  Permissions._();

  // =====================
  // Roles
  // =====================

  /// All recognized roles in the platform.
  static const List<String> allRoles = [
    Role.citizen,
    Role.wardOfficer,
    Role.departmentHead,
    Role.superAdmin,
  ];

  /// Authority roles only (excludes citizen).
  static const List<String> authorityRoles = [
    Role.wardOfficer,
    Role.departmentHead,
    Role.superAdmin,
  ];

  /// Human-readable label for a role.
  static String roleLabel(String role) {
    switch (role) {
      case Role.citizen:
        return 'Citizen';
      case Role.wardOfficer:
        return 'Ward Officer';
      case Role.departmentHead:
        return 'Department Head';
      case Role.superAdmin:
        return 'Super Admin';
      default:
        return 'User';
    }
  }

  /// One-line description of a role's scope.
  static String roleScopeDescription(String role) {
    switch (role) {
      case Role.citizen:
        return 'Report issues, verify & support the community, track progress.';
      case Role.wardOfficer:
        return 'Field officer — sees only issues in your assigned ward/zone.';
      case Role.departmentHead:
        return 'Department chief — sees all issues routed to your department.';
      case Role.superAdmin:
        return 'City-level command — full visibility across all departments.';
      default:
        return '';
    }
  }

  /// Icon representing a role.
  static String roleEmoji(String role) {
    switch (role) {
      case Role.citizen:
        return '👤';
      case Role.wardOfficer:
        return '🛡️';
      case Role.departmentHead:
        return '🏛️';
      case Role.superAdmin:
        return '👑';
      default:
        return '👤';
    }
  }

  /// Whether a role is an authority role.
  static bool isAuthority(String role) => authorityRoles.contains(role);

  /// Whether a role is the citizen role.
  static bool isCitizen(String role) => role == Role.citizen;

  // =====================
  // Permission Checks
  // =====================

  /// Whether the user may access the authority command center at all.
  static bool canAccessAuthorityApp(String role) => isAuthority(role);

  /// Whether the user may access the citizen app.
  /// Authorities can also browse the citizen view (read-only) for context.
  static bool canAccessCitizenApp(String role) => true;

  // ── Issue lifecycle actions ──

  /// Can move an issue forward in the status pipeline
  /// (Verified → Assigned → In Progress → Resolved).
  static bool canUpdateIssueStatus(String role) => isAuthority(role);

  /// Can assign an issue to a department / ward officer.
  /// Department Head and Super Admin only.
  static bool canAssignIssue(String role) =>
      role == Role.departmentHead || role == Role.superAdmin;

  /// Can re-route an issue to a different department (manual override of AI).
  /// Department Head and Super Admin only.
  static bool canRerouteIssue(String role) =>
      role == Role.departmentHead || role == Role.superAdmin;

  /// Can upload resolution evidence (after-photo + note) when marking Resolved.
  /// Any authority working the issue.
  static bool canUploadResolutionEvidence(String role) => isAuthority(role);

  /// Can manually escalate an issue up the chain.
  static bool canEscalateIssue(String role) => isAuthority(role);

  /// Can view the full resolution evidence + verification breakdown.
  static bool canViewResolutionEvidence(String role) => true;

  // ── Reporting actions (citizen) ──

  static bool canReportIssue(String role) => role == Role.citizen;
  static bool canReportAnonymously(String role) => role == Role.citizen;
  static bool canConfirmIssue(String role) => role == Role.citizen;
  static bool canSupportIssue(String role) => role == Role.citizen;
  static bool canVerifyResolution(String role) => role == Role.citizen;

  // ── Analytics & governance ──

  /// Can view the authority analytics dashboard (resolution score, performance).
  static bool canViewAnalytics(String role) => isAuthority(role);

  /// Can view performance metrics of subordinates (officers under them).
  static bool canViewTeamPerformance(String role) =>
      role == Role.departmentHead || role == Role.superAdmin;

  /// Can view city-wide analytics across ALL departments.
  static bool canViewCityAnalytics(String role) => role == Role.superAdmin;

  /// Can download governance reports.
  static bool canDownloadReports(String role) => isAuthority(role);

  /// Can manage (onboard/assign) authority accounts.
  static bool canManageAuthorities(String role) => role == Role.superAdmin;

  /// Can manage (onboard) field workers under their own department.
  /// Department Heads manage their team; Super Admins manage everything.
  static bool canManageTeam(String role) =>
      role == Role.departmentHead || role == Role.superAdmin;

  /// Can view the authority directory (citizens + authorities).
  static bool canViewAuthorityDirectory(String role) => true;

  // =====================
  // Data Scope (what issues a user is allowed to see)
  // =====================

  /// Returns the data-scope rule for an authority role.
  ///
  /// - `ward`        → only issues whose ward matches the officer's ward
  /// - `department`  → all issues assigned to the officer's department
  /// - `city`        → every issue in the city
  static DataScope dataScopeFor(String role) {
    switch (role) {
      case Role.wardOfficer:
        return DataScope.ward;
      case Role.departmentHead:
        return DataScope.department;
      case Role.superAdmin:
        return DataScope.city;
      default:
        return DataScope.none;
    }
  }

  /// Whether an authority can see a given issue, based on their scope.
  /// `userWard` / `userDepartment` come from the AppUser record.
  static bool canViewIssue({
    required String role,
    required String? userWard,
    required String? userDepartment,
    required String issueWard,
    required String? issueDepartment,
  }) {
    switch (dataScopeFor(role)) {
      case DataScope.city:
        return true;
      case DataScope.department:
        return issueDepartment != null &&
            issueDepartment.toLowerCase() ==
                (userDepartment ?? '').toLowerCase();
      case DataScope.ward:
        return issueWard.toLowerCase() == (userWard ?? '').toLowerCase();
      case DataScope.none:
        return false;
    }
  }

  // =====================
  // Status Pipeline helpers
  // =====================

  /// The mandatory status pipeline (doc §5.1.11.3).
  static List<String> get statusPipeline => AppConfig.statusPipeline;

  /// The next status in the pipeline, or null if already at the end.
  static String? nextStatus(String current) {
    final i = statusPipeline.indexOf(current);
    if (i < 0 || i >= statusPipeline.length - 1) return null;
    return statusPipeline[i + 1];
  }

  /// Whether `from` → `to` is a valid forward transition.
  static bool isValidTransition(String from, String to) {
    if (from == to) return true;
    return nextStatus(from) == to;
  }

  /// Auto-escalation threshold (doc §5.1.11.3): 7 days of inactivity.
  static const Duration escalationThreshold = Duration(days: 7);
}

/// Role constants.
class Role {
  Role._();
  static const citizen = 'citizen';
  static const wardOfficer = 'ward_officer';
  static const departmentHead = 'department_head';
  static const superAdmin = 'super_admin';
}

/// Data-scope rules for authority visibility.
enum DataScope {
  /// No access (citizens use the public feed, not the authority app).
  none,
  /// Ward/zone scoped — field officer sees only their ward.
  ward,
  /// Department scoped — department head sees their whole department.
  department,
  /// City-wide — super admin sees everything.
  city,
}

/// A single permission descriptor, useful for building role-overview screens.
class PermissionInfo {
  final String key;
  final String label;
  final String description;

  const PermissionInfo(this.key, this.label, this.description);
}

/// The full catalogue of permissions, used by the role-overview screen.
class PermissionCatalog {
  PermissionCatalog._();

  static List<PermissionInfo> get all => const [
        PermissionInfo('access_authority_app', 'Access Authority App',
            'Open the authority command center.'),
        PermissionInfo('update_issue_status', 'Update Issue Status',
            'Move issues through the resolution pipeline.'),
        PermissionInfo('assign_issue', 'Assign Issue',
            'Assign issues to departments or ward officers.'),
        PermissionInfo('reroute_issue', 'Re-route Issue',
            'Override AI routing and move an issue to another department.'),
        PermissionInfo('upload_resolution', 'Upload Resolution Evidence',
            'Upload after-photo + note when marking an issue Resolved.'),
        PermissionInfo('escalate_issue', 'Escalate Issue',
            'Push an issue up the accountability chain.'),
        PermissionInfo('view_analytics', 'View Analytics',
            'See resolution score & performance dashboards.'),
        PermissionInfo('view_team_performance', 'View Team Performance',
            'See performance metrics of subordinate officers.'),
        PermissionInfo('view_city_analytics', 'View City Analytics',
            'City-wide analytics across all departments.'),
        PermissionInfo('download_reports', 'Download Reports',
            'Export governance reports.'),
        PermissionInfo('manage_authorities', 'Manage Authorities',
            'Onboard / assign authority accounts.'),
        PermissionInfo('manage_team', 'Manage Team',
            'Onboard field workers under your department.'),
      ];

  /// Which permissions each role holds.
  static Map<String, List<String>> get rolePermissions => {
        Role.citizen: [],
        Role.wardOfficer: [
          'access_authority_app',
          'update_issue_status',
          'upload_resolution',
          'escalate_issue',
          'view_analytics',
          'download_reports',
        ],
        Role.departmentHead: [
          'access_authority_app',
          'update_issue_status',
          'assign_issue',
          'reroute_issue',
          'upload_resolution',
          'escalate_issue',
          'view_analytics',
          'view_team_performance',
          'download_reports',
          'manage_team',
        ],
        Role.superAdmin: [
          'access_authority_app',
          'update_issue_status',
          'assign_issue',
          'reroute_issue',
          'upload_resolution',
          'escalate_issue',
          'view_analytics',
          'view_team_performance',
          'view_city_analytics',
          'download_reports',
          'manage_authorities',
          'manage_team',
        ],
      };

  /// Whether a role holds a given permission key.
  static bool has(String role, String key) {
    final list = rolePermissions[role] ?? [];
    return list.contains(key);
  }
}
