/// Represents a timeline event in an issue's lifecycle.
class TimelineEvent {
  final String status;
  final String note;
  final String? updatedByName;
  final DateTime timestamp;

  const TimelineEvent({
    required this.status,
    required this.note,
    this.updatedByName,
    required this.timestamp,
  });

  factory TimelineEvent.fromJson(Map<String, dynamic> json) {
    return TimelineEvent(
      status: json['status'] ?? '',
      note: json['note'] ?? '',
      updatedByName: json['updatedByName'],
      timestamp: DateTime.parse(json['timestamp'] ?? json['createdAt'] ?? DateTime.now().toIso8601String()),
    );
  }
}
