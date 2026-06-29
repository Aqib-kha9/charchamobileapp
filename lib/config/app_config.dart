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
  static String apiBaseUrl = 'http://localhost:5000/api';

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
}
