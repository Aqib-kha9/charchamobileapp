/// CHARCHA App Configuration
/// Central place for app-wide constants and configuration values.
class AppConfig {
  AppConfig._();

  /// App name
  static const String appName = 'CHARCHA';

  /// App tagline
  static const String tagline = 'Mohalle Se Mantralay Tak';

  /// App version
  static const String version = '1.0.0';

  /// Backend API base URL
  /// Loaded from .env file (see main.dart for initialization)
  static String apiBaseUrl = 'http://192.168.31.191:5000/api';

  /// Google Maps API key
  static String googleMapsApiKey = '';

  /// Duplicate detection radius in meters
  static const int duplicateRadiusMeters = 50;

  /// Issue categories supported by the AI
  static const List<String> issueCategories = [
    'Pothole',
    'Garbage',
    'Water Leakage',
    'Broken Streetlight',
    'Public Infrastructure Damage',
    'Other',
  ];

  /// Issue severity levels
  static const List<String> severityLevels = [
    'Low',
    'Medium',
    'High',
    'Critical',
  ];

  /// Issue status pipeline
  static const List<String> statusPipeline = [
    'Reported',
    'Verified',
    'Assigned',
    'In Progress',
    'Resolved',
  ];

  /// User roles
  static const List<String> userRoles = [
    'citizen',
    'authority',
  ];

  /// Departments used for AI routing & manual re-routing (doc §5.1.11.2).
  static const List<String> departments = [
    'PWD',
    'Nagar Nigam',
    'Jal Nigam',
    'Electricity Department',
    'Public Works Department (PWD)',
  ];

  /// Resolves a relative image path returned by the backend (e.g.
  /// `/uploads/issues/abc.jpg`) into a fully-qualified URL the frontend can
  /// load with `Image.network`.
  ///
  /// The backend serves static uploads from the server root (NOT under `/api`),
  /// so we strip the trailing `/api` segment from [apiBaseUrl].
  static String resolveImageUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    // Strip trailing "/api" (case-insensitive) to get the server origin.
    String origin = apiBaseUrl;
    if (origin.toLowerCase().endsWith('/api')) {
      origin = origin.substring(0, origin.length - 4);
    }
    // Ensure no double slash.
    if (path.startsWith('/')) {
      return '$origin$path';
    }
    return '$origin/$path';
  }
}
