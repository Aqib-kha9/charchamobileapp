/// Represents a CHARCHA user (citizen or authority).
class AppUser {
  final String id;
  final String name;
  final String email;
  final String role; // 'citizen' | 'authority'
  final String? department;
  final String? phone;
  final int reportsSubmitted;
  final int issuesResolved;
  final String? avatarUrl;
  final String? areaName;

  // ── Phase 2: User Impact Score / Civic Reputation ──
  /// AI-calculated impact score (0–1000+). Higher = greater civic impact.
  final int impactScore;
  /// Number of resolution verifications the user has submitted.
  final int verificationsSubmitted;
  /// Number of community confirmations the user has submitted.
  final int confirmationsSubmitted;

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
    this.impactScore = 0,
    this.verificationsSubmitted = 0,
    this.confirmationsSubmitted = 0,
  });

  /// Display name for public feed (respects anonymity).
  String get displayName => role == 'authority' ? name : name;

  /// Whether this user is an authority.
  bool get isAuthority => role == 'authority';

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

  factory AppUser.fromJson(Map<String, dynamic> json) {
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
      areaName: json['areaName'],
      impactScore: json['impactScore'] ?? 0,
      verificationsSubmitted: json['verificationsSubmitted'] ?? 0,
      confirmationsSubmitted: json['confirmationsSubmitted'] ?? 0,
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
      'impactScore': impactScore,
      'verificationsSubmitted': verificationsSubmitted,
      'confirmationsSubmitted': confirmationsSubmitted,
    };
  }
}
