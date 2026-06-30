/// Represents a color-coded zone on the Community Heatmap.
///
/// Phase 2 feature: Community Heatmap — color-coded map (Red/Yellow/Green
/// zones) visualizing civic health of neighbourhoods.
class HeatmapZone {
  final String id;
  final String areaName;
  final double latitude;
  final double longitude;
  final double radiusKm;

  /// Civic health score (0–100). Higher = healthier.
  final int healthScore;

  /// Total number of issues reported in this zone.
  final int totalIssues;

  /// Number of issues resolved in this zone.
  final int resolvedIssues;

  /// Number of issues currently open / in progress.
  final int openIssues;

  /// Average resolution time in days.
  final double avgResolutionDays;

  /// Top issue category in this zone.
  final String topCategory;

  const HeatmapZone({
    required this.id,
    required this.areaName,
    required this.latitude,
    required this.longitude,
    required this.radiusKm,
    required this.healthScore,
    required this.totalIssues,
    required this.resolvedIssues,
    required this.openIssues,
    required this.avgResolutionDays,
    required this.topCategory,
  });

  /// Zone status: 'red' | 'yellow' | 'green'
  String get status {
    if (healthScore >= 70) return 'green';
    if (healthScore >= 40) return 'yellow';
    return 'red';
  }

  /// Human-readable status label.
  String get statusLabel {
    switch (status) {
      case 'green':
        return 'Healthy';
      case 'yellow':
        return 'Needs Attention';
      case 'red':
        return 'Critical';
      default:
        return 'Unknown';
    }
  }

  /// Emoji for the zone status.
  String get statusEmoji {
    switch (status) {
      case 'green':
        return '🟢';
      case 'yellow':
        return '🟡';
      case 'red':
        return '🔴';
      default:
        return '⚪';
    }
  }

  /// Resolution rate as a percentage (0–100).
  double get resolutionRate =>
      totalIssues == 0 ? 0 : (resolvedIssues / totalIssues) * 100;

  factory HeatmapZone.fromJson(Map<String, dynamic> json) {
    // Backend stores location as GeoJSON Point:
    // { type: 'Point', coordinates: [longitude, latitude] }
    final location = json['location'] as Map<String, dynamic>?;
    final coordinates = location?['coordinates'] as List<dynamic>?;
    return HeatmapZone(
      id: json['_id'] ?? json['id'] ?? '',
      areaName: json['areaName'] ?? '',
      latitude: (coordinates != null && coordinates.length > 1
              ? coordinates[1]
              : 0)
          .toDouble(),
      longitude: (coordinates != null && coordinates.isNotEmpty
              ? coordinates[0]
              : 0)
          .toDouble(),
      radiusKm: (json['radiusKm'] ?? 1.0).toDouble(),
      healthScore: json['healthScore'] ?? 0,
      totalIssues: json['totalIssues'] ?? 0,
      resolvedIssues: json['resolvedIssues'] ?? 0,
      openIssues: json['openIssues'] ?? 0,
      avgResolutionDays: (json['avgResolutionDays'] ?? 0).toDouble(),
      topCategory: json['topCategory'] ?? 'Other',
    );
  }
}
