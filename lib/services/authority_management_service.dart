import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../config/permissions.dart';
import '../models/app_user.dart';
import '../models/department.dart';
import 'api_service.dart';

// Classes removed as they are no longer needed.

/// Dynamic authority management registry (doc §5.1.11).
///
/// Holds **mutable** lists of departments and authority users, fetched from
/// the backend (`GET /api/departments`, `GET /api/authorities`). This is the
/// single source of truth for authority accounts — the login screen and auth
/// service read from here so that dynamically created officers appear
/// immediately.
///
/// Flow:
///   1. Super Admin creates departments from predefined [departmentTemplates].
///   2. Super Admin assigns a department head from [departmentHeadTemplates].
///   3. Department Head onboards field workers from [fieldWorkerTemplates].
///
/// Everything is predefined and tap-to-assign — no free-text input required.
class AuthorityManagementService extends ChangeNotifier {
  AuthorityManagementService._();
  static final AuthorityManagementService instance =
      AuthorityManagementService._();

  // ── Mutable registries (fetched from backend) ──
  List<Department> _departments = [];
  List<AppUser> _authorities = [];

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  /// All departments (fetched from backend).
  List<Department> get departments => List.unmodifiable(_departments);

  /// All authority users (fetched from backend).
  List<AppUser> get authorities => List.unmodifiable(_authorities);

  /// Authority users filtered by role.
  List<AppUser> authoritiesByRole(String role) =>
      _authorities.where((u) => u.role == role).toList();

  // =====================
  // Data loading
  // =====================

  /// Fetches departments and authorities from the backend.
  /// Called when the authority management screens are opened.
  Future<void> load({bool force = false}) async {
    if (!force && (_departments.isNotEmpty || _authorities.isNotEmpty)) return;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _loadDepartments(),
        _loadAuthorities(),
      ]);
      _departments = results[0] as List<Department>;
      _authorities = results[1] as List<AppUser>;
    } on ApiException catch (e) {
      _error = e.message;
      if (kDebugMode) debugPrint('AuthorityManagementService.load error: ${e.message}');
    } catch (e) {
      _error = 'Failed to load authority data';
      if (kDebugMode) debugPrint('AuthorityManagementService.load error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<List<Department>> _loadDepartments() async {
    final data = await ApiService.instance.get('/departments');
    final list = (data is Map<String, dynamic>)
        ? data['departments'] as List<dynamic>?
        : data as List<dynamic>?;
    return (list ?? [])
        .map((e) => Department.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<AppUser>> _loadAuthorities() async {
    final data = await ApiService.instance.get('/users/authorities');
    final list = (data is Map<String, dynamic>)
        ? data['authorities'] as List<dynamic>?
        : data as List<dynamic>?;
    return (list ?? [])
        .map((e) => AppUser.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // =====================
  // Lookups
  // =====================

  /// Looks up an authority user by email (case-insensitive).
  AppUser? findAuthorityByEmail(String email) {
    final e = email.trim().toLowerCase();
    for (final u in _authorities) {
      if (u.email.toLowerCase() == e) return u;
    }
    return null;
  }

  /// Looks up a department by name (case-insensitive).
  Department? findDepartmentByName(String name) {
    for (final d in _departments) {
      if (d.name.toLowerCase() == name.toLowerCase()) return d;
    }
    return null;
  }

  /// Whether a department with the given name already exists.
  bool departmentExists(String name) => findDepartmentByName(name) != null;

  /// The department head assigned to a department (if any).
  AppUser? headOfDepartment(String departmentName) {
    for (final u in _authorities) {
      if (u.role == Role.departmentHead &&
          (u.department ?? '').toLowerCase() ==
              departmentName.toLowerCase()) {
        return u;
      }
    }
    return null;
  }

  /// All field workers (ward officers) under a department.
  List<AppUser> fieldWorkersOfDepartment(String departmentName) {
    return _authorities
        .where((u) =>
            u.role == Role.wardOfficer &&
            (u.department ?? '').toLowerCase() ==
                departmentName.toLowerCase())
        .toList();
  }

  /// All departments that a department head manages (by matching the head's
  /// `department` field).  Typically one, but supports multiple.
  List<Department> departmentsForHead(AppUser head) {
    if (head.department == null) return [];
    return _departments
        .where((d) => d.name.toLowerCase() == head.department!.toLowerCase())
        .toList();
  }

  // =====================
  // Mutations
  // =====================

  /// Creates a department from a raw form via `POST /api/departments`.
  /// Returns the created department, or `null` if it already exists or the
  /// request failed.
  Future<Department?> createDepartment({
    required String name,
    required String responsibilityArea,
    required String description,
    required List<String> handledCategories,
    required String serviceArea,
  }) async {
    if (departmentExists(name)) return null;
    try {
      final data = await ApiService.instance.post('/departments', body: {
        'name': name,
        'responsibilityArea': responsibilityArea,
        'description': description,
        'handledCategories': handledCategories,
        'serviceArea': serviceArea,
      });
      final deptJson = (data as Map<String, dynamic>)['department'] as Map<String, dynamic>;
      final dept = Department.fromJson(deptJson);
      _departments.add(dept);
      notifyListeners();
      return dept;
    } on ApiException catch (e) {
      if (kDebugMode) debugPrint('createDepartment error: ${e.message}');
      return null;
    }
  }

  /// Assigns an officer as the head of a department via
  /// `POST /api/authorities`. Returns the created `department_head` user, or
  /// `null` if the department already has a head assigned or the request
  /// failed.
  Future<AppUser?> assignDepartmentHead({
    required Department dept, 
    required String name,
    required String email,
    required String phone,
    required String designation,
  }) async {
    if (headOfDepartment(dept.name) != null) return null;
    try {
      final data = await ApiService.instance.post('/authorities', body: {
        'name': name,
        'email': email,
        'password': 'Charcha@123',
        'role': 'department_head',
        'department': dept.name,
        'phone': phone,
        'designation': '${designation}, ${dept.name}',
        'zone': 'Lucknow City',
      });
      final userJson = (data as Map<String, dynamic>)['authority'] as Map<String, dynamic>;
      final user = AppUser.fromJson(userJson);
      _authorities.add(user);
      notifyListeners();
      return user;
    } on ApiException catch (e) {
      if (kDebugMode) debugPrint('assignDepartmentHead error: ${e.message}');
      return null;
    }
  }

  /// Onboards an officer as a field worker (ward officer)
  /// under a department, scoped to a ward via `POST /api/authorities`.
  Future<AppUser?> onboardFieldWorker({
    required Department dept,
    required String name,
    required String email,
    required String phone,
    required String designation,
    required String ward,
  }) async {
    try {
      final data = await ApiService.instance.post('/authorities', body: {
        'name': name,
        'email': email,
        'password': 'Charcha@123',
        'role': 'ward_officer',
        'department': dept.name,
        'phone': phone,
        'designation': '${designation}, $ward',
        'ward': ward,
        'zone': 'Lucknow City',
      });
      final userJson = (data as Map<String, dynamic>)['authority'] as Map<String, dynamic>;
      final user = AppUser.fromJson(userJson);
      _authorities.add(user);
      notifyListeners();
      return user;
    } on ApiException catch (e) {
      if (kDebugMode) debugPrint('onboardFieldWorker error: ${e.message}');
      return null;
    }
  }

  // =====================
  // Helpers
  // =====================

  /// Converts a person's name into an email local-part
  /// (e.g. "Sunita Sharma" → "sunita.sharma").
  static String _emailLocal(String name) {
    return name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), '')
        .trim()
        .replaceAll(' ', '.');
  }
}
