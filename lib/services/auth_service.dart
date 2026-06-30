import 'package:flutter/foundation.dart';

import '../config/permissions.dart';
import '../models/app_user.dart';
import 'api_service.dart';

/// Central authentication & session state for CHARCHA.
///
/// Holds the currently logged-in [AppUser] and notifies listeners (the
/// MaterialApp, navigation shells, screens) whenever the user changes.
///
/// Backed by the real JWT-based REST API:
///   * `POST /api/auth/login`   → `{ token, user }`
///   * `POST /api/auth/register` → `{ token, user }`
///   * `GET  /api/auth/me`       → `{ user }`
///
/// The JWT token is persisted in SharedPreferences via [ApiService] so the
/// session survives app restarts.
class AuthService extends ChangeNotifier {
  AuthService._();
  static final AuthService instance = AuthService._();

  AppUser? _currentUser;
  AppUser? get currentUser => _currentUser;

  /// Whether a user is logged in.
  bool get isLoggedIn => _currentUser != null;

  /// Whether the current user is an authority (any authority role).
  bool get isAuthority => _currentUser?.isAuthority ?? false;

  /// Whether the current user is a citizen.
  bool get isCitizen => _currentUser?.isCitizen ?? false;

  /// Whether the current user may open the authority command center.
  bool get canAccessAuthorityApp =>
      _currentUser != null &&
      Permissions.canAccessAuthorityApp(_currentUser!.role);

  /// Convenience: the current user's role (or empty string).
  String get role => _currentUser?.role ?? '';

  /// Convenience: the current user's ward (or null).
  String? get ward => _currentUser?.ward;

  /// Convenience: the current user's department (or null).
  String? get department => _currentUser?.department;

  // =====================
  // Initialization
  // =====================

  /// Loads any persisted session from SharedPreferences.
  /// Called once at app startup.
  ///
  /// If a JWT token is present it calls `GET /api/auth/me` to rehydrate the
  /// user. If the token is invalid/expired the session is cleared silently.
  Future<void> init() async {
    try {
      await ApiService.instance.init();
      if (ApiService.instance.token == null) return;
      final data = await ApiService.instance.get('/auth/me');
      final userJson = (data is Map<String, dynamic>) ? data['user'] : data;
      if (userJson is Map<String, dynamic>) {
        _currentUser = AppUser.fromJson(userJson);
        notifyListeners();
      }
    } on ApiException catch (e) {
      // Token invalid/expired — clear it so the user is sent to login.
      if (kDebugMode) debugPrint('AuthService.init token invalid: ${e.message}');
      await ApiService.instance.clearToken();
    } catch (e) {
      if (kDebugMode) debugPrint('AuthService.init error: $e');
    }
  }

  // =====================
  // Login / Logout
  // =====================

  /// Logs in a citizen or authority with email + password via the backend.
  ///
  /// Returns the logged-in [AppUser] on success. Throws [ApiException] on
  /// failure (wrong credentials, network error, etc.).
  Future<AppUser> login({
    required String email,
    required String password,
  }) async {
    final data = await ApiService.instance.post('/auth/login', body: {
      'email': email.trim(),
      'password': password,
    });
    final token = data['token'] as String?;
    final userJson = data['user'] as Map<String, dynamic>;
    if (token != null) {
      await ApiService.instance.setToken(token);
    }
    final user = AppUser.fromJson(userJson);
    _currentUser = user;
    notifyListeners();
    return user;
  }

  /// Registers a new user (citizen or authority) via the backend.
  ///
  /// Returns the newly created [AppUser] on success. Throws [ApiException]
  /// on failure (duplicate email, weak password, etc.).
  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
    String role = 'citizen',
    String? phone,
    String? department,
    String? ward,
    String? zone,
    String? designation,
    double? latitude,
    double? longitude,
  }) async {
    final body = <String, dynamic>{
      'name': name.trim(),
      'email': email.trim(),
      'password': password,
      'role': role,
    };
    if (phone != null && phone.isNotEmpty) body['phone'] = phone;
    if (department != null && department.isNotEmpty) body['department'] = department;
    if (ward != null && ward.isNotEmpty) body['ward'] = ward;
    if (zone != null && zone.isNotEmpty) body['zone'] = zone;
    if (designation != null && designation.isNotEmpty) body['designation'] = designation;
    if (latitude != null && longitude != null) {
      body['latitude'] = latitude;
      body['longitude'] = longitude;
    }

    final data = await ApiService.instance.post('/auth/register', body: body);
    final token = data['token'] as String?;
    final userJson = data['user'] as Map<String, dynamic>;
    if (token != null) {
      await ApiService.instance.setToken(token);
    }
    final user = AppUser.fromJson(userJson);
    _currentUser = user;
    notifyListeners();
    return user;
  }

  /// Logs out the current user and clears the persisted session.
  Future<void> logout() async {
    _currentUser = null;
    await ApiService.instance.clearToken();
    notifyListeners();
  }

  // =====================
  // Profile
  // =====================

  /// Refreshes the current user's profile from the backend (`GET /auth/me`).
  Future<void> refreshProfile() async {
    try {
      final data = await ApiService.instance.get('/auth/me');
      final userJson = (data is Map<String, dynamic>) ? data['user'] : data;
      if (userJson is Map<String, dynamic>) {
        _currentUser = AppUser.fromJson(userJson);
        notifyListeners();
      }
    } catch (e) {
      if (kDebugMode) debugPrint('AuthService.refreshProfile error: $e');
    }
  }

  /// Updates the current user's profile via `PUT /auth/me`.
  Future<AppUser> updateProfile({
    String? name,
    String? phone,
    String? avatarUrl,
    double? latitude,
    double? longitude,
  }) async {
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (phone != null) body['phone'] = phone;
    if (avatarUrl != null) body['avatarUrl'] = avatarUrl;
    if (latitude != null && longitude != null) {
      body['latitude'] = latitude;
      body['longitude'] = longitude;
    }

    final data = await ApiService.instance.put('/auth/me', body: body);
    final userJson = (data is Map<String, dynamic>) ? data['user'] : data;
    final user = AppUser.fromJson(userJson as Map<String, dynamic>);
    _currentUser = user;
    notifyListeners();
    return user;
  }
}
