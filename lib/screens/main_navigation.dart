import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import '../models/app_user.dart';
import '../services/api_service.dart';
import 'feed/community_feed_screen.dart';
import 'report/report_issue_screen.dart';
import 'profile/profile_screen.dart';
import 'alerts/notifications_screen.dart';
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
  late AppUser _currentUser;

  @override
  void initState() {
    super.initState();
    _currentUser = widget.user;
    _fetchGlobalLocation();
  }

  Future<void> _fetchGlobalLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
        final position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.high);
        final placemarks = await placemarkFromCoordinates(
            position.latitude, position.longitude);

        if (placemarks.isNotEmpty) {
          final place = placemarks.first;
          String? getValid(String? val) => (val != null && val.trim().isNotEmpty) ? val.trim() : null;
          
          final areaName = [
            getValid(place.subLocality),
            getValid(place.locality),
            getValid(place.administrativeArea),
          ].where((e) => e != null).join(', ');

          // Update backend
          final res = await ApiService.instance.put('/auth/me', body: {
            'latitude': position.latitude,
            'longitude': position.longitude,
            'areaName': areaName,
          });

          if (res != null && res['user'] != null && mounted) {
            setState(() {
              _currentUser = AppUser.fromJson(res['user'] as Map<String, dynamic>);
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Failed to fetch global location: $e');
    }
  }

  List<Widget> get _screens => [
      CommunityFeedScreen(
        user: _currentUser,
        onAlertsTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => NotificationsScreen(user: _currentUser),
          ),
        ),
        onProfileTap: () => setState(() => _currentIndex = 4),
      ),
      AuthorityDirectoryScreen(user: _currentUser),
      CommunityHeatmapScreen(user: _currentUser),
      ReportIssueScreen(
        user: _currentUser,
        onFeedTap: () => setState(() => _currentIndex = 0),
      ),
      ProfileScreen(user: _currentUser, onLogout: widget.onLogout),
    ];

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
