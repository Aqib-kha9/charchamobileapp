import '../config/permissions.dart';

/// Represents a CHARCHA user (citizen or authority).
///
/// Authority users carry governance fields used by the RBAC engine:
/// - [role] is one of `Role.citizen`, `Role.wardOfficer`,
///   `Role.departmentHead`, `Role.superAdmin`.
/// - [ward] / [zone] scope a ward officer to a single area.
/// - [department] is the department name/id an authority belongs to.
/// - [designation] is the human title (e.g. "Chief Engineer, PWD").
/// - [escalationLevel] tracks how far an issue under them has escalated.
class AppUser {
  final String id;
  final String name;
  final String email;
  final String role; // citizen | ward_officer | department_head | super_admin
  final String? department;
  final String? phone;
  final int reportsSubmitted;
  final int issuesResolved;
  final String? avatarUrl;
  final String? areaName;

  /// User's latitude (parsed from GeoJSON location.coordinates[1]).
  final double latitude;
  /// User's longitude (parsed from GeoJSON location.coordinates[0]).
  final double longitude;

  // ── Phase 2: User Impact Score / Civic Reputation ──
  /// AI-calculated impact score (0–1000+). Higher = greater civic impact.
  final int impactScore;
  /// Number of resolution verifications the user has submitted.
  final int verificationsSubmitted;
  /// Number of community confirmations the user has submitted.
  final int confirmationsSubmitted;

  // ── Authority governance fields (RBAC) ──
  /// Ward/zone name this officer is responsible for (ward_officer only).
  final String? ward;
  /// Zone grouping (e.g. "Central Lucknow"). Optional finer scoping.
  final String? zone;
  /// Human-readable job title (e.g. "Chief Engineer, PWD Lucknow").
  final String? designation;
  /// Whether this authority account is officially verified (domain-based).
  final bool isVerifiedAuthority;
  /// Current escalation level for issues under this user (0 = none).
  final int escalationLevel;
  /// Authority's own resolution score (0–100). Used in analytics.
  final int resolutionScore;
  /// Average time-to-resolve (in days) for this authority.
  final double avgResolutionDays;
  /// Community satisfaction rating (0–5 stars).
  final double satisfactionRating;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.department,
    this.phone,
    this.reportsSubmitted = 0,
    this.issuesResolved = 0,
    this.avatarUrl,
    this.areaName,
    this.latitude = 0,
    this.longitude = 0,
    this.impactScore = 0,
    this.verificationsSubmitted = 0,
    this.confirmationsSubmitted = 0,
    this.ward,
    this.zone,
    this.designation,
    this.isVerifiedAuthority = false,
    this.escalationLevel = 0,
    this.resolutionScore = 0,
    this.avgResolutionDays = 0,
    this.satisfactionRating = 0,
  });

  /// Display name for public feed (respects anonymity).
  String get displayName => role == 'authority' ? name : name;

  /// Whether this user is an authority (any authority role).
  bool get isAuthority => Permissions.isAuthority(role);

  /// Whether this user is a citizen.
  bool get isCitizen => role == Role.citizen;

  /// Whether this user is a super admin.
  bool get isSuperAdmin => role == Role.superAdmin;

  /// Whether this user is a department head.
  bool get isDepartmentHead => role == Role.departmentHead;

  /// Whether this user is a ward officer.
  bool get isWardOfficer => role == Role.wardOfficer;

  /// Human-readable role label.
  String get roleLabel => Permissions.roleLabel(role);

  /// Emoji for the role.
  String get roleEmoji => Permissions.roleEmoji(role);

  /// Data scope for this authority (ward / department / city / none).
  DataScope get dataScope => Permissions.dataScopeFor(role);

  /// Civic reputation badge derived from the impact score.
  String get reputationBadge {
    if (impactScore >= 500) return 'Civic Champion';
    if (impactScore >= 250) return 'Community Leader';
    if (impactScore >= 100) return 'Active Citizen';
    if (impactScore >= 25) return 'Contributor';
    return 'Newcomer';
  }

  /// Emoji icon for the reputation badge.
  String get reputationEmoji {
    if (impactScore >= 500) return '🏆';
    if (impactScore >= 250) return '⭐';
    if (impactScore >= 100) return '🌟';
    if (impactScore >= 25) return '✨';
    return '🌱';
  }

  /// Progress (0.0–1.0) toward the next reputation tier.
  double get reputationProgress {
    if (impactScore >= 500) return 1.0;
    if (impactScore >= 250) return (impactScore - 250) / 250;
    if (impactScore >= 100) return (impactScore - 100) / 150;
    if (impactScore >= 25) return (impactScore - 25) / 75;
    return impactScore / 25;
  }

  /// Points needed to reach the next tier (0 if at max).
  int get pointsToNextTier {
    if (impactScore >= 500) return 0;
    if (impactScore >= 250) return 500 - impactScore;
    if (impactScore >= 100) return 250 - impactScore;
    if (impactScore >= 25) return 100 - impactScore;
    return 25 - impactScore;
  }

  /// Next reputation badge name (null if at max).
  String? get nextTierBadge {
    if (impactScore >= 500) return null;
    if (impactScore >= 250) return 'Civic Champion';
    if (impactScore >= 100) return 'Community Leader';
    if (impactScore >= 25) return 'Active Citizen';
    return 'Contributor';
  }

  /// Satisfaction rating formatted as a string (e.g. "4.6").
  String get satisfactionRatingLabel =>
      satisfactionRating.toStringAsFixed(1);

  /// Average resolution days formatted as a string (e.g. "3.2").
  String get avgResolutionDaysLabel =>
      avgResolutionDays.toStringAsFixed(1);

  AppUser copyWith({
    String? id,
    String? name,
    String? email,
    String? role,
    String? department,
    String? phone,
    int? reportsSubmitted,
    int? issuesResolved,
    String? avatarUrl,
    String? areaName,
    double? latitude,
    double? longitude,
    int? impactScore,
    int? verificationsSubmitted,
    int? confirmationsSubmitted,
    String? ward,
    String? zone,
    String? designation,
    bool? isVerifiedAuthority,
    int? escalationLevel,
    int? resolutionScore,
    double? avgResolutionDays,
    double? satisfactionRating,
  }) {
    return AppUser(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      department: department ?? this.department,
      phone: phone ?? this.phone,
      reportsSubmitted: reportsSubmitted ?? this.reportsSubmitted,
      issuesResolved: issuesResolved ?? this.issuesResolved,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      areaName: areaName ?? this.areaName,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      impactScore: impactScore ?? this.impactScore,
      verificationsSubmitted:
          verificationsSubmitted ?? this.verificationsSubmitted,
      confirmationsSubmitted:
          confirmationsSubmitted ?? this.confirmationsSubmitted,
      ward: ward ?? this.ward,
      zone: zone ?? this.zone,
      designation: designation ?? this.designation,
      isVerifiedAuthority:
          isVerifiedAuthority ?? this.isVerifiedAuthority,
      escalationLevel: escalationLevel ?? this.escalationLevel,
      resolutionScore: resolutionScore ?? this.resolutionScore,
      avgResolutionDays: avgResolutionDays ?? this.avgResolutionDays,
      satisfactionRating: satisfactionRating ?? this.satisfactionRating,
    );
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final loc = json['location'] as Map<String, dynamic>?;
    final coords = loc?['coordinates'] as List<dynamic>?;
    return AppUser(
      id: json['_id'] ?? json['id'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      role: json['role'] ?? 'citizen',
      department: json['department'],
      phone: json['phone'],
      reportsSubmitted: json['reportsSubmitted'] ?? 0,
      issuesResolved: json['issuesResolved'] ?? 0,
      avatarUrl: json['avatarUrl'],
      areaName: json['areaName'] ?? loc?['areaName'] as String?,
      latitude: coords != null && coords.length >= 2
          ? (coords[1] as num?)?.toDouble() ?? 0
          : 0,
      longitude: coords != null && coords.length >= 2
          ? (coords[0] as num?)?.toDouble() ?? 0
          : 0,
      impactScore: json['impactScore'] ?? 0,
      verificationsSubmitted: json['verificationsSubmitted'] ?? 0,
      confirmationsSubmitted: json['confirmationsSubmitted'] ?? 0,
      ward: json['ward'],
      zone: json['zone'],
      designation: json['designation'],
      isVerifiedAuthority: json['isVerifiedAuthority'] ?? false,
      escalationLevel: json['escalationLevel'] ?? 0,
      resolutionScore: json['resolutionScore'] ?? 0,
      avgResolutionDays: (json['avgResolutionDays'] ?? 0).toDouble(),
      satisfactionRating: (json['satisfactionRating'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'name': name,
      'email': email,
      'role': role,
      'department': department,
      'phone': phone,
      'reportsSubmitted': reportsSubmitted,
      'issuesResolved': issuesResolved,
      'avatarUrl': avatarUrl,
      'areaName': areaName,
      'latitude': latitude,
      'longitude': longitude,
      'impactScore': impactScore,
      'verificationsSubmitted': verificationsSubmitted,
      'confirmationsSubmitted': confirmationsSubmitted,
      'ward': ward,
      'zone': zone,
      'designation': designation,
      'isVerifiedAuthority': isVerifiedAuthority,
      'escalationLevel': escalationLevel,
      'resolutionScore': resolutionScore,
      'avgResolutionDays': avgResolutionDays,
      'satisfactionRating': satisfactionRating,
    };
  }
}
