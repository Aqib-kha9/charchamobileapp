import 'dart:io';

import 'package:flutter/foundation.dart';

import '../config/permissions.dart';
import '../models/app_user.dart';
import '../models/issue.dart';
import 'api_service.dart';

/// State backbone for the authority command center.
///
/// Holds the live list of governance-enriched issues fetched from the backend
/// and exposes:
/// - role-scoped queries (what issues this authority may see)
/// - the AI priority queue (sorted by priority score)
/// - mutation methods that drive the resolution workflow:
///   [advanceStatus], [setStatus], [assignIssue], [rerouteIssue],
///   [escalateIssue], [uploadResolutionEvidence]
///
/// Every mutation calls the corresponding backend endpoint and then refreshes
/// the local cache so the public timeline stays transparent (doc §5.1.11.3).
class AuthorityIssueService extends ChangeNotifier {
  AuthorityIssueService._();
  static final AuthorityIssueService instance = AuthorityIssueService._();

  List<Issue> _issues = [];
  List<Issue> get issues => List.unmodifiable(_issues);

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  /// Fetches all issues from the backend (`GET /api/issues`).
  ///
  /// Optional [status] / [category] / [department] filters are forwarded as
  /// query params. The backend already returns governance-enriched issues
  /// (priorityScore, escalationLevel, dueAt, timeline, etc.).
  Future<void> load({
    String? status,
    String? category,
    String? department,
    bool force = false,
  }) async {
    if (!force && _issues.isNotEmpty && _error == null) return;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final query = <String, dynamic>{};
      if (status != null) query['status'] = status;
      if (category != null) query['category'] = category;
      if (department != null) query['department'] = department;

      final data = await ApiService.instance.get('/issues', query: query);
      final list = (data is Map<String, dynamic>)
          ? data['issues'] as List<dynamic>?
          : data as List<dynamic>?;
      _issues = (list ?? [])
          .map((e) => Issue.fromJson(e as Map<String, dynamic>))
          .toList();
    } on ApiException catch (e) {
      _error = e.message;
      if (kDebugMode) debugPrint('AuthorityIssueService.load error: ${e.message}');
    } catch (e) {
      _error = 'Failed to load issues';
      if (kDebugMode) debugPrint('AuthorityIssueService.load error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Issues visible to a given authority, scoped by the RBAC engine.
  List<Issue> scopedFor(AppUser user) {
    return _issues
        .where((i) => Permissions.canViewIssue(
              role: user.role,
              userWard: user.ward,
              userDepartment: user.department,
              issueWard: i.ward,
              issueDepartment: i.assignedDepartment ?? i.suggestedDepartment,
            ))
        .toList();
  }

  /// The AI priority queue — issues sorted by priority score (desc),
  /// with overdue/escalated items floated to the top.
  List<Issue> priorityQueue(AppUser user) {
    final scoped = scopedFor(user);
    scoped.sort((a, b) {
      // Overdue first, then by escalation level, then by priority score.
      final aOver = a.isOverdue ? 1 : 0;
      final bOver = b.isOverdue ? 1 : 0;
      if (aOver != bOver) return bOver - aOver;
      final aEsc = a.escalationLevel;
      final bEsc = b.escalationLevel;
      if (aEsc != bEsc) return bEsc - aEsc;
      return b.priorityScore.compareTo(a.priorityScore);
    });
    return scoped;
  }

  /// Quick stats for a given authority's scope.
  AuthorityStats statsFor(AppUser user) {
    final scoped = scopedFor(user);
    int active = 0, resolved = 0, highPriority = 0, overdue = 0, escalated = 0;
    for (final i in scoped) {
      final isResolved = i.status.toLowerCase() == 'resolved';
      if (isResolved) {
        resolved++;
      } else {
        active++;
      }
      if (i.priorityScore >= 70 && !isResolved) highPriority++;
      if (i.isOverdue) overdue++;
      if (i.escalationLevel > 0) escalated++;
    }
    return AuthorityStats(
      total: scoped.length,
      active: active,
      resolved: resolved,
      highPriority: highPriority,
      overdue: overdue,
      escalated: escalated,
    );
  }

  Issue? findById(String id) {
    for (final i in _issues) {
      if (i.id == id) return i;
    }
    return null;
  }

  // =====================
  // Mutations (resolution workflow)
  // =====================

  /// Moves an issue to the next valid status in the pipeline via
  /// `PATCH /api/issues/:id/status`. Returns the new status, or null on
  /// failure.
  Future<String?> advanceStatus(String issueId, AppUser by) async {
    final i = findById(issueId);
    if (i == null) return null;
    final next = Permissions.nextStatus(i.status);
    if (next == null) return null;
    final ok = await setStatus(issueId, next, by);
    return ok ? next : null;
  }

  /// Sets an arbitrary valid status via `PATCH /api/issues/:id/status`.
  Future<bool> setStatus(String issueId, String status, AppUser by) async {
    final i = findById(issueId);
    if (i == null) return false;
    if (!Permissions.isValidTransition(i.status, status)) return false;

    try {
      final data = await ApiService.instance.patch('/issues/$issueId/status', body: {
        'status': status,
      });
      _replaceIssue(issueId, data is Map<String, dynamic> ? data : null);
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      if (kDebugMode) debugPrint('setStatus error: ${e.message}');
      return false;
    }
  }

  /// Assigns an issue to a department / officer via
  /// `PATCH /api/issues/:id/assign` (Dept Head / Super Admin).
  Future<bool> assignIssue(
    String issueId, {
    String? department,
    String? officer,
    AppUser? by,
  }) async {
    final body = <String, dynamic>{};
    if (department != null) body['assignedDepartment'] = department;
    if (officer != null) body['assignedTo'] = officer;

    try {
      final data = await ApiService.instance.patch('/issues/$issueId/assign', body: body);
      _replaceIssue(issueId, data is Map<String, dynamic> ? data : null);
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      if (kDebugMode) debugPrint('assignIssue error: ${e.message}');
      return false;
    }
  }

  /// Re-routes an issue to a different department (manual override of AI)
  /// via `PATCH /api/issues/:id/assign`.
  Future<bool> rerouteIssue(String issueId, String newDepartment, AppUser by) async {
    return assignIssue(issueId, department: newDepartment, by: by);
  }

  /// Manually escalates an issue up the chain (doc §5.1.11.3).
  ///
  /// The backend's escalation scheduler handles automatic escalation; this
  /// method performs a manual status update that records the escalation in
  /// the timeline.
  Future<bool> escalateIssue(String issueId, AppUser by) async {
    final i = findById(issueId);
    if (i == null) return false;
    final newLevel = (i.escalationLevel + 1).clamp(0, 2).toInt();
    final target = newLevel >= 2 ? 'Super Admin' : 'Department Head';

    try {
      // Record the escalation as a status note via the status endpoint.
      final data = await ApiService.instance.patch('/issues/$issueId/status', body: {
        'status': i.status,
        'note': 'Escalated to $target',
      });
      _replaceIssue(issueId, data is Map<String, dynamic> ? data : null);
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      if (kDebugMode) debugPrint('escalateIssue error: ${e.message}');
      return false;
    }
  }

  /// Uploads resolution evidence + marks the issue Resolved via
  /// `PATCH /api/issues/:id/resolve` (multipart with resolutionImage).
  Future<bool> uploadResolutionEvidence(
    String issueId, {
    required File imageFile,
    required String note,
    required AppUser by,
  }) async {
    try {
      final data = await ApiService.instance.multipart(
        '/issues/$issueId/resolve',
        file: imageFile,
        fileField: 'resolutionImage',
        fields: {'resolutionNote': note},
        method: 'PATCH',
      );
      _replaceIssue(issueId, data is Map<String, dynamic> ? data : null);
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      if (kDebugMode) debugPrint('uploadResolutionEvidence error: ${e.message}');
      return false;
    }
  }

  // =====================
  // Internals
  // =====================

  void _replaceIssue(String id, Map<String, dynamic>? json) {
    if (json == null) return;
    final idx = _issues.indexWhere((e) => e.id == id);
    if (idx >= 0) {
      _issues[idx] = Issue.fromJson(json);
    }
  }
}

/// Aggregate stats for an authority's scoped issues.
class AuthorityStats {
  final int total;
  final int active;
  final int resolved;
  final int highPriority;
  final int overdue;
  final int escalated;

  const AuthorityStats({
    required this.total,
    required this.active,
    required this.resolved,
    required this.highPriority,
    required this.overdue,
    required this.escalated,
  });

  double get resolutionRate =>
      total == 0 ? 0 : (resolved / total) * 100;
}
