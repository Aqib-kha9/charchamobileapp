import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import '../../config/theme.dart';
import '../../models/app_user.dart';
import '../../models/issue.dart';
import '../../services/api_service.dart';
import '../../widgets/issue_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/shimmer_card.dart';
import '../alerts/notifications_screen.dart';
import '../issue/issue_detail_screen.dart';
import '../report/report_issue_screen.dart';

/// Community Feed screen redesigned to be simple, neat, and clean.
class CommunityFeedScreen extends StatefulWidget {
  final AppUser user;
  final VoidCallback? onAlertsTap;
  final VoidCallback? onProfileTap;

  const CommunityFeedScreen({
    super.key,
    required this.user,
    this.onAlertsTap,
    this.onProfileTap,
  });

  @override
  State<CommunityFeedScreen> createState() => _CommunityFeedScreenState();
}

class _CommunityFeedScreenState extends State<CommunityFeedScreen> {
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';
  List<Issue> _issues = [];
  String? _selectedFilter;
  bool _isHyperlocal = false;
  int _unreadNotifications = 0;
  
  late String _currentArea;
  late String _currentCity;
  late double _currentLat;
  late double _currentLng;
  bool _isFetchingLocation = false;

  @override
  void initState() {
    super.initState();
    _currentArea = widget.user.areaName?.split(',').first ?? 'Koramangala';
    _currentCity = widget.user.areaName?.split(',').last.trim() ?? 'Bengaluru';
    _currentLat = widget.user.latitude;
    _currentLng = widget.user.longitude;
    _loadData();
    _fetchUnreadNotifications();
  }

  @override
  void didUpdateWidget(covariant CommunityFeedScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.latitude != widget.user.latitude ||
        oldWidget.user.longitude != widget.user.longitude) {
      _currentArea = widget.user.areaName?.split(',').first ?? _currentArea;
      _currentCity = widget.user.areaName?.split(',').last.trim() ?? _currentCity;
      _currentLat = widget.user.latitude;
      _currentLng = widget.user.longitude;
      _loadData(); // Reload feed with new precise location
    }
  }

  Future<void> _fetchRealLocation() async {
    setState(() => _isFetchingLocation = true);
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
        final position = await Geolocator.getCurrentPosition();
        final placemarks = await placemarkFromCoordinates(position.latitude, position.longitude);
        if (placemarks.isNotEmpty) {
          final place = placemarks.first;
          
          String? getValid(String? val) => (val != null && val.trim().isNotEmpty) ? val.trim() : null;
          
          setState(() {
            _currentArea = getValid(place.subLocality) ?? getValid(place.locality) ?? getValid(place.name) ?? _currentArea;
            if (_currentArea.isEmpty) _currentArea = 'Unknown Area';
            
            _currentCity = getValid(place.locality) ?? getValid(place.administrativeArea) ?? _currentCity;
            if (_currentCity.isEmpty) _currentCity = 'Unknown City';
            
            _currentLat = position.latitude;
            _currentLng = position.longitude;
          });
          
          _loadData(); // Refresh feed based on new location
          
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Location updated successfully'),
              backgroundColor: AppTheme.success,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permission denied')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not fetch location')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isFetchingLocation = false);
      }
    }
  }

  Future<void> _fetchUnreadNotifications() async {
    try {
      final data = await ApiService.instance.get('/notifications?limit=1');
      if (mounted) {
        setState(() {
          _unreadNotifications = (data['unreadCount'] ?? 0) as int;
        });
      }
    } catch (e) {
      debugPrint('Error fetching unread notifications: $e');
    }
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
      _errorMessage = '';
    });
    try {
      final query = <String, dynamic>{
        'limit': '50',
      };
      if (_isHyperlocal) {
        query['lat'] = _currentLat.toString();
        query['lng'] = _currentLng.toString();
        query['radius'] = '5000'; // 5km
      } else {
        if (_currentCity.isNotEmpty && _currentCity != 'Unknown City') {
          query['areaName'] = _currentCity;
        }
      }
      
      if (_selectedFilter != null && _selectedFilter != 'All') {
        query['status'] = _selectedFilter!;
      }
      final data = await ApiService.instance.get('/issues', query: query);
      final List<dynamic> issueList =
          (data is Map ? data['issues'] : data) as List<dynamic>? ?? [];
      if (mounted) {
        setState(() {
          _issues =
              issueList.map((e) => Issue.fromJson(e as Map<String, dynamic>)).toList();
          _isLoading = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
          _errorMessage = e.message;
        });
      }
    } catch (e, stacktrace) {
      debugPrint('Error loading issues: $e\\n$stacktrace');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
          _errorMessage = 'Failed to load issues: $e';
        });
      }
    }
  }

  Future<void> _toggleConfirm(Issue issue) async {
    final bool willConfirm = !issue.hasConfirmed;
    
    setState(() {
      final index = _issues.indexWhere((i) => i.id == issue.id);
      if (index != -1) {
        _issues[index] = issue.copyWith(
          hasConfirmed: willConfirm,
          confirmationCount: issue.confirmationCount + (willConfirm ? 1 : -1),
        );
      }
    });

    try {
      await ApiService.instance.post('/issues/${issue.id}/confirm');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(willConfirm ? 'Issue confirmed! Thank you for verifying.' : 'Confirmation removed.'),
            backgroundColor: willConfirm ? AppTheme.success : AppTheme.textSecondary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          final index = _issues.indexWhere((i) => i.id == issue.id);
          if (index != -1) {
            _issues[index] = issue;
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to confirm: $e')),
        );
      }
    }
  }

  Future<void> _toggleSupport(Issue issue) async {
    final bool willSupport = !issue.hasSupported;

    setState(() {
      final index = _issues.indexWhere((i) => i.id == issue.id);
      if (index != -1) {
        _issues[index] = issue.copyWith(
          hasSupported: willSupport,
          supportCount: issue.supportCount + (willSupport ? 1 : -1),
        );
      }
    });

    try {
      await ApiService.instance.post('/issues/${issue.id}/support');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(willSupport ? 'You supported this issue!' : 'Support removed.'),
            backgroundColor: willSupport ? AppTheme.accent : AppTheme.textSecondary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          final index = _issues.indexWhere((i) => i.id == issue.id);
          if (index != -1) {
            _issues[index] = issue;
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to support: $e')),
        );
      }
    }
  }

  Future<void> _shareIssue(Issue issue) async {
    final shareText = 'Check out this issue on Charcha: ${issue.title}\\nReported at: ${issue.areaName}';
    await Clipboard.setData(ClipboardData(text: shareText));

    // Optimistic UI update
    setState(() {
      final index = _issues.indexWhere((i) => i.id == issue.id);
      if (index != -1) {
        _issues[index] = issue.copyWith(
          shareCount: issue.shareCount + 1,
        );
      }
    });

    try {
      await ApiService.instance.post('/issues/${issue.id}/share');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Issue link copied to clipboard!'),
            backgroundColor: AppTheme.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          final index = _issues.indexWhere((i) => i.id == issue.id);
          if (index != -1) {
            _issues[index] = issue;
          }
        });
      }
    }
  }

  List<Issue> get _filteredIssues {
    var filtered = _issues;

    // Hyperlocal filtering is now done server-side via lat/lng query params
    // in [_loadData], so we only apply the status filter here.

    if (_selectedFilter != null && _selectedFilter != 'All') {
      filtered = filtered.where((i) => i.status == _selectedFilter).toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(0),
        child: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppTheme.primaryDark, // Stronger theme blue at the top
                  AppTheme.primary, // Lighter theme blue
                ],
              ),
            ),
          ),
          systemOverlayStyle: AppTheme.darkStatusBar,
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        color: AppTheme.primary,
        child: CustomScrollView(
          slivers: [
            // Neat & Clean Header
            SliverToBoxAdapter(child: _buildHeader(context)),

            // Create Post Box (Native Social Media Style)
            if (!widget.user.isAuthority)
              SliverToBoxAdapter(child: _buildCreatePostBox(context)),

            // Hyperlocal Feed Toggle
            SliverToBoxAdapter(child: _buildFeedToggle()),

            // Feed content
            if (_isLoading)
              SliverToBoxAdapter(
                child: SizedBox(
                  height: MediaQuery.of(context).size.height * 0.6,
                  child: const ShimmerList(count: 3),
                ),
              )
            else if (_hasError)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.cloud_off_outlined,
                  title: 'Something went wrong',
                  subtitle: _errorMessage.isNotEmpty
                      ? _errorMessage
                      : 'Pull to refresh and try again.',
                ),
              )
            else if (_filteredIssues.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.inbox_outlined,
                  title: 'No issues in ${_isHyperlocal ? _currentArea : _currentCity}',
                  subtitle: 'Be the first to report an issue in your ${_isHyperlocal ? 'area' : 'city'} and help improve your community.',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(0, 8, 0, 100),
                sliver: SliverList.builder(
                  itemCount: _filteredIssues.length,
                  itemBuilder: (context, index) {
                    final issue = _filteredIssues[index];
                    return IssueCard(
                      issue: issue,
                      onTap: () => _openIssueDetail(issue),
                      onConfirm: () => _toggleConfirm(issue),
                      onSupport: () => _toggleSupport(issue),
                      onShare: () => _shareIssue(issue),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppTheme.primary, // Continues from the app bar
            AppTheme.background, // Fades seamlessly into the scaffold background
          ],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Location & Profile Row ──
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Location
              Row(
                children: [

                  GestureDetector(
                    onTap: _fetchRealLocation,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              _isFetchingLocation ? 'Fetching...' : (_currentArea.isNotEmpty ? _currentArea : 'Unknown Area'),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const Icon(Icons.keyboard_arrow_down, color: AppTheme.textPrimary, size: 22),
                            if (_isFetchingLocation)
                              const Padding(
                                padding: EdgeInsets.only(left: 8.0),
                                child: SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              ),
                          ],
                        ),
                        Text(
                          _currentCity,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              // Profile & Notification
              Row(
                children: [
                  GestureDetector(
                    onTap: () async {
                      if (widget.onAlertsTap != null) {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => NotificationsScreen(user: widget.user),
                          ),
                        );
                        _fetchUnreadNotifications();
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.4),
                        shape: BoxShape.circle,
                      ),
                      child: Badge(
                        isLabelVisible: _unreadNotifications > 0,
                        label: Text('$_unreadNotifications'),
                        backgroundColor: AppTheme.danger,
                        child: const Icon(Icons.notifications, color: AppTheme.textSecondary, size: 24),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  GestureDetector(
                    onTap: widget.onProfileTap,
                    child: CircleAvatar(
                      radius: 22,
                      backgroundColor: Colors.white.withValues(alpha: 0.8),
                      backgroundImage: widget.user.avatarUrl != null
                          ? NetworkImage(widget.user.avatarUrl!)
                          : null,
                      child: widget.user.avatarUrl == null
                          ? const Icon(Icons.person, color: AppTheme.textPrimary)
                          : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          // We moved the filter chips inside the header to match the image background
          _buildSquareFilterChips(),
        ],
      ),
    );
  }

  Widget _buildFeedToggle() {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 0),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () {
                if (_isHyperlocal) {
                  setState(() => _isHyperlocal = false);
                  _loadData();
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: !_isHyperlocal ? AppTheme.primary.withValues(alpha: 0.1) : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Text(
                  'City Wide',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: !_isHyperlocal ? FontWeight.w800 : FontWeight.w600,
                    color: !_isHyperlocal ? AppTheme.primary : AppTheme.textSecondary,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () {
                if (!_isHyperlocal) {
                  setState(() => _isHyperlocal = true);
                  _loadData();
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _isHyperlocal ? AppTheme.primary.withValues(alpha: 0.1) : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Text(
                  'My Neighbourhood',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: _isHyperlocal ? FontWeight.w800 : FontWeight.w600,
                    color: _isHyperlocal ? AppTheme.primary : AppTheme.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSquareFilterChips() {
    final List<Map<String, dynamic>> filterItems = [
      {'name': 'All', 'icon': Icons.dashboard},
      {'name': 'Reported', 'icon': Icons.report_problem},
      {'name': 'Verified', 'icon': Icons.verified},
      {'name': 'In Progress', 'icon': Icons.autorenew},
      {'name': 'Resolved', 'icon': Icons.check_circle},
    ];

    return SizedBox(
      height: 60,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: filterItems.length,
        itemBuilder: (context, index) {
          final filter = filterItems[index]['name'] as String;
          final icon = filterItems[index]['icon'] as IconData;
          final isSelected = _selectedFilter == filter ||
              (_selectedFilter == null && filter == 'All');
          
          return GestureDetector(
            onTap: () {
              if (_selectedFilter != filter) {
                setState(() {
                  _selectedFilter = filter;
                });
                _loadData();
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              width: 60,
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.primary : Colors.white.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    color: isSelected ? AppTheme.onPrimary : AppTheme.textSecondary,
                    size: 20,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    filter,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                      color: isSelected ? AppTheme.onPrimary : AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // _buildFilterChips is now replaced by _buildSquareFilterChips inside the header

  // _buildFeedHeader removed

  Widget _buildCreatePostBox(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ReportIssueScreen(user: widget.user),
            fullscreenDialog: true,
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppTheme.primary.withValues(alpha: 0.2),
              backgroundImage: widget.user.avatarUrl != null
                  ? NetworkImage(widget.user.avatarUrl!)
                  : null,
              child: widget.user.avatarUrl == null
                  ? const Icon(Icons.person, color: AppTheme.primary, size: 20)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Report an issue in your area...',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textHint,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.image_outlined,
                color: AppTheme.primary,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openIssueDetail(Issue issue) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => IssueDetailScreen(issue: issue, user: widget.user),
      ),
    );
  }
}

