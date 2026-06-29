/// Represents a civic alert / local update shown in the neighbourhood news feed.
///
/// Phase 2 feature: Civic Alerts & Local Updates — a living neighbourhood
/// news feed (e.g. "Water outage reported in your locality").
class CivicAlert {
  final String id;
  final String title;
  final String message;
  final String type; // 'outage' | 'advisory' | 'update' | 'achievement' | 'warning'
  final String areaName;
  final String? source; // e.g. "Municipal Water Dept" or "CHARCHA AI"
  final DateTime createdAt;
  final DateTime? expiresAt;
  final bool isRead;
  final int affectedCount;

  const CivicAlert({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.areaName,
    this.source,
    required this.createdAt,
    this.expiresAt,
    this.isRead = false,
    this.affectedCount = 0,
  });

  /// Whether this alert is still active (not expired).
  bool get isActive =>
      expiresAt == null || expiresAt!.isAfter(DateTime.now());

  /// Time ago string.
  String get timeAgo {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
  }

  /// Emoji icon for the alert type.
  String get typeEmoji {
    switch (type) {
      case 'outage':
        return '🚱';
      case 'advisory':
        return '📢';
      case 'update':
        return '🔄';
      case 'achievement':
        return '🎉';
      case 'warning':
        return '⚠️';
      default:
        return '📍';
    }
  }

  CivicAlert copyWith({
    bool? isRead,
  }) {
    return CivicAlert(
      id: id,
      title: title,
      message: message,
      type: type,
      areaName: areaName,
      source: source,
      createdAt: createdAt,
      expiresAt: expiresAt,
      isRead: isRead ?? this.isRead,
      affectedCount: affectedCount,
    );
  }

  factory CivicAlert.fromJson(Map<String, dynamic> json) {
    return CivicAlert(
      id: json['_id'] ?? json['id'] ?? '',
      title: json['title'] ?? '',
      message: json['message'] ?? '',
      type: json['type'] ?? 'update',
      areaName: json['areaName'] ?? '',
      source: json['source'],
      createdAt: DateTime.parse(
          json['createdAt'] ?? DateTime.now().toIso8601String()),
      expiresAt: json['expiresAt'] != null
          ? DateTime.parse(json['expiresAt'])
          : null,
      isRead: json['isRead'] ?? false,
      affectedCount: json['affectedCount'] ?? 0,
    );
  }
}
