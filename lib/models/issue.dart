import 'timeline_event.dart';

/// Represents a civic issue reported by a citizen.
class Issue {
  final String id;
  final String title;
  final String description;
  final String category;
  final String severity;
  final String status;
  final String? imageUrl;
  final double latitude;
  final double longitude;
  final String areaName;
  final String? suggestedDepartment;
  final String? assignedDepartment;
  final bool isAnonymous;
  final String? reporterName;
  final int confirmationCount;
  final int supportCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<TimelineEvent> timeline;
  final bool hasConfirmed;
  final bool hasSupported;

  // ── Phase 2: AI Priority Scoring ──
  /// AI-calculated priority score (0–100). Higher = more urgent.
  final int priorityScore;

  // ── Phase 2: Resolution Evidence ──
  /// URL of the "After" photo uploaded by the authority on resolution.
  final String? resolutionImageUrl;
  /// Note added by the authority when marking resolved.
  final String? resolutionNote;
  /// Whether the current user has verified the resolution.
  final bool hasVerifiedResolution;
  /// Number of citizens who verified the resolution as truly fixed.
  final int resolutionVerifications;
  /// Number of citizens who flagged the resolution as still not fixed.
  final int resolutionDisputes;

  const Issue({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.severity,
    required this.status,
    this.imageUrl,
    required this.latitude,
    required this.longitude,
    required this.areaName,
    this.suggestedDepartment,
    this.assignedDepartment,
    this.isAnonymous = false,
    this.reporterName,
    this.confirmationCount = 0,
    this.supportCount = 0,
    required this.createdAt,
    required this.updatedAt,
    this.timeline = const [],
    this.hasConfirmed = false,
    this.hasSupported = false,
    this.priorityScore = 0,
    this.resolutionImageUrl,
    this.resolutionNote,
    this.hasVerifiedResolution = false,
    this.resolutionVerifications = 0,
    this.resolutionDisputes = 0,
  });

  /// Display name for the reporter (respects anonymity).
  String get reporterDisplayName {
    if (isAnonymous) return 'Community Member';
    return reporterName ?? 'Verified Citizen';
  }

  /// Whether this issue is resolved.
  bool get isResolved => status == 'Resolved';

  /// Whether this issue is in progress.
  bool get isInProgress => status == 'In Progress' || status == 'Assigned';

  /// Whether this issue has resolution evidence (an After photo).
  bool get hasResolutionEvidence => resolutionImageUrl != null;

  /// Priority label derived from the priority score.
  String get priorityLabel {
    if (priorityScore >= 75) return 'Critical';
    if (priorityScore >= 50) return 'High';
    if (priorityScore >= 25) return 'Medium';
    return 'Low';
  }

  /// Time ago string.
  String get timeAgo {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
  }

  Issue copyWith({
    String? status,
    int? confirmationCount,
    int? supportCount,
    bool? hasConfirmed,
    bool? hasSupported,
    List<TimelineEvent>? timeline,
    DateTime? updatedAt,
    int? priorityScore,
    String? resolutionImageUrl,
    String? resolutionNote,
    bool? hasVerifiedResolution,
    int? resolutionVerifications,
    int? resolutionDisputes,
  }) {
    return Issue(
      id: id,
      title: title,
      description: description,
      category: category,
      severity: severity,
      status: status ?? this.status,
      imageUrl: imageUrl,
      latitude: latitude,
      longitude: longitude,
      areaName: areaName,
      suggestedDepartment: suggestedDepartment,
      assignedDepartment: assignedDepartment,
      isAnonymous: isAnonymous,
      reporterName: reporterName,
      confirmationCount: confirmationCount ?? this.confirmationCount,
      supportCount: supportCount ?? this.supportCount,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      timeline: timeline ?? this.timeline,
      hasConfirmed: hasConfirmed ?? this.hasConfirmed,
      hasSupported: hasSupported ?? this.hasSupported,
      priorityScore: priorityScore ?? this.priorityScore,
      resolutionImageUrl: resolutionImageUrl ?? this.resolutionImageUrl,
      resolutionNote: resolutionNote ?? this.resolutionNote,
      hasVerifiedResolution:
          hasVerifiedResolution ?? this.hasVerifiedResolution,
      resolutionVerifications:
          resolutionVerifications ?? this.resolutionVerifications,
      resolutionDisputes: resolutionDisputes ?? this.resolutionDisputes,
    );
  }

  factory Issue.fromJson(Map<String, dynamic> json) {
    return Issue(
      id: json['_id'] ?? json['id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      category: json['category'] ?? 'Other',
      severity: json['severity'] ?? 'Medium',
      status: json['status'] ?? 'Reported',
      imageUrl: json['imageUrl'],
      latitude: (json['location']?['coordinates']?[1] ?? 0).toDouble(),
      longitude: (json['location']?['coordinates']?[0] ?? 0).toDouble(),
      areaName: json['location']?['areaName'] ?? '',
      suggestedDepartment: json['suggestedDepartment'],
      assignedDepartment: json['assignedDepartment'],
      isAnonymous: json['isAnonymous'] ?? false,
      reporterName: json['reporterName'],
      confirmationCount: json['confirmationCount'] ?? 0,
      supportCount: json['supportCount'] ?? 0,
      createdAt: DateTime.parse(json['createdAt'] ?? DateTime.now().toIso8601String()),
      updatedAt: DateTime.parse(json['updatedAt'] ?? DateTime.now().toIso8601String()),
      timeline: (json['timeline'] as List<dynamic>?)
              ?.map((e) => TimelineEvent.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      priorityScore: json['priorityScore'] ?? 0,
      resolutionImageUrl: json['resolutionImageUrl'],
      resolutionNote: json['resolutionNote'],
      hasVerifiedResolution: json['hasVerifiedResolution'] ?? false,
      resolutionVerifications: json['resolutionVerifications'] ?? 0,
      resolutionDisputes: json['resolutionDisputes'] ?? 0,
    );
  }
}
