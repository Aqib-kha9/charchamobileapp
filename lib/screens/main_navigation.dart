import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/app_user.dart';
import 'feed/community_feed_screen.dart';
import 'report/report_issue_screen.dart';
import 'profile/profile_screen.dart';
import 'dashboard/authority_dashboard_screen.dart';
import 'alerts/civic_alerts_screen.dart';
import 'directory/authority_directory_screen.dart';
import 'heatmap/community_heatmap_screen.dart';

/// Main navigation shell with a premium bottom navigation bar.
/// Shows tabs for citizens.
class MainNavigation extends StatefulWidget {
  final AppUser user;
  final VoidCallback onLogout;

  const MainNavigation({
    super.key,
    required this.user,
    required this.onLogout,
  });

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;

  late final List<Widget> _citizenScreens;

  @override
  void initState() {
    super.initState();
    _citizenScreens = [
      CommunityFeedScreen(
        user: widget.user,
        onAlertsTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CivicAlertsScreen(user: widget.user),
          ),
        ),
      ),
      const AuthorityDirectoryScreen(),
      CommunityHeatmapScreen(user: widget.user),
      ReportIssueScreen(user: widget.user),
      ProfileScreen(user: widget.user, onLogout: widget.onLogout),
    ];
  }

  List<Widget> get _screens => _citizenScreens;

  List<_NavItem> get _items => const [
        _NavItem(icon: Icons.dynamic_feed_outlined, activeIcon: Icons.dynamic_feed, label: 'Feed'),
        _NavItem(icon: Icons.account_balance_outlined, activeIcon: Icons.account_balance, label: 'Authorities'),
        _NavItem(icon: Icons.map_outlined, activeIcon: Icons.map, label: 'Heatmap'),
        _NavItem(icon: Icons.add_circle_outline, activeIcon: Icons.add_circle, label: 'Report'),
        _NavItem(icon: Icons.person_outline, activeIcon: Icons.person, label: 'Profile'),
      ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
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
            currentIndex: _currentIndex,
            onTap: (i) => setState(() => _currentIndex = i),
            items: _items
                .map((item) => BottomNavigationBarItem(
                      icon: Icon(item.icon),
                      activeIcon: Icon(item.activeIcon),
                      label: item.label,
                    ))
                .toList(),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}
