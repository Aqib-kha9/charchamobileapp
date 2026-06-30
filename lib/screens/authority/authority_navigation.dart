import 'package:flutter/material.dart';

import '../../config/permissions.dart';
import '../../models/app_user.dart';
import '../../services/auth_service.dart';
import '../authority/authority_dashboard_screen.dart';
import '../authority/authority_issue_list_screen.dart';
import '../authority/authority_analytics_screen.dart';
import '../authority/authority_profile_screen.dart';
import '../authority/manage_authorities_screen.dart';
import '../authority/manage_team_screen.dart';

/// Authority command-center navigation shell.
///
/// Responsive layout (doc §5.1.11):
/// - Desktop / wide screens → [NavigationRail] (left side)
/// - Mobile / narrow screens → [NavigationBar] (bottom)
///
/// Hosts four destinations, each scoped by the current user's role via the
/// RBAC engine:
///   1. Dashboard   — stats + AI priority queue
///   2. Issues      — filterable, role-scoped issue list
///   3. Analytics    — resolution score & performance (permission-gated)
///   4. Profile      — account info, role switch, logout
class AuthorityNavigation extends StatefulWidget {
  final AppUser user;

  const AuthorityNavigation({super.key, required this.user});

  @override
  State<AuthorityNavigation> createState() => _AuthorityNavigationState();
}

class _AuthorityNavigationState extends State<AuthorityNavigation> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.currentUser ?? widget.user;
    final destinations = _buildDestinations(user);

    // Clamp index if a destination was hidden by permissions.
    final visible = destinations.where((d) => d.visible).toList();
    final activeIndex =
        _currentIndex.clamp(0, visible.length - 1).toInt();

    final pages = visible.map((d) => d.page).toList();

    final isWide = MediaQuery.sizeOf(context).width >= 900;

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            _buildRail(visible, activeIndex),
            const VerticalDivider(width: 1),
            Expanded(child: pages[activeIndex]),
          ],
        ),
      );
    }
    return Scaffold(
      body: IndexedStack(index: activeIndex, children: pages),
      bottomNavigationBar: _buildBottomBar(visible, activeIndex),
    );
  }

  // ── Destinations ──

  List<_Destination> _buildDestinations(AppUser user) {
    return [
      _Destination(
        label: 'Dashboard',
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard,
        visible: true,
        page: AuthorityDashboardScreen(user: user),
      ),
      _Destination(
        label: 'Issues',
        icon: Icons.assignment_outlined,
        selectedIcon: Icons.assignment,
        visible: true,
        page: AuthorityIssueListScreen(user: user),
      ),
      _Destination(
        label: 'Manage',
        icon: Icons.manage_accounts_outlined,
        selectedIcon: Icons.manage_accounts,
        visible: Permissions.canManageTeam(user.role),
        page: user.isSuperAdmin
            ? ManageAuthoritiesScreen(user: user)
            : ManageTeamScreen(user: user),
      ),
      _Destination(
        label: 'Analytics',
        icon: Icons.insights_outlined,
        selectedIcon: Icons.insights,
        visible: Permissions.canViewAnalytics(user.role),
        page: AuthorityAnalyticsScreen(user: user),
      ),
      _Destination(
        label: 'Profile',
        icon: Icons.person_outline,
        selectedIcon: Icons.person,
        visible: true,
        page: AuthorityProfileScreen(user: user),
      ),
    ];
  }

  // ── Desktop rail ──

  Widget _buildRail(List<_Destination> dests, int activeIndex) {
    return SafeArea(
      child: IntrinsicWidth(
        child: Column(
          children: [
            const SizedBox(height: 20),
            _buildHeader(),
            const SizedBox(height: 24),
            Expanded(
              child: NavigationRail(
                selectedIndex: activeIndex,
                onDestinationSelected: (i) =>
                    setState(() => _currentIndex = i),
                extended: MediaQuery.sizeOf(context).width >= 1200,
                labelType: MediaQuery.sizeOf(context).width >= 1200
                    ? NavigationRailLabelType.none
                    : NavigationRailLabelType.all,
                destinations: [
                  for (final d in dests)
                    NavigationRailDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.selectedIcon),
                      label: Text(d.label),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.account_balance,
                color: Colors.white, size: 20),
          ),
          if (MediaQuery.sizeOf(context).width >= 1200) ...[
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'CHARCHA',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      letterSpacing: 0.5,
                    ),
                  ),
                  Text(
                    'Authority Console',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Mobile bottom bar ──

  Widget _buildBottomBar(List<_Destination> dests, int activeIndex) {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        child: BottomNavigationBar(
          currentIndex: activeIndex,
          onTap: (i) => setState(() => _currentIndex = i),
          items: dests
              .map((d) => BottomNavigationBarItem(
                    icon: Icon(d.icon),
                    activeIcon: Icon(d.selectedIcon),
                    label: d.label,
                  ))
              .toList(),
        ),
      ),
    );
  }
}

class _Destination {
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool visible;
  final Widget page;

  const _Destination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.visible,
    required this.page,
  });
}
