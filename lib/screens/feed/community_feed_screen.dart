import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../config/theme.dart';
import '../../models/app_user.dart';
import '../../models/issue.dart';
import '../../services/mock_data_service.dart';
import '../../widgets/issue_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/shimmer_card.dart';
import '../issue/issue_detail_screen.dart';
import '../report/report_issue_screen.dart';

/// Community Feed screen redesigned to be simple, neat, and clean.
class CommunityFeedScreen extends StatefulWidget {
  final AppUser user;
  final VoidCallback? onAlertsTap;

  const CommunityFeedScreen({
    super.key,
    required this.user,
    this.onAlertsTap,
  });

  @override
  State<CommunityFeedScreen> createState() => _CommunityFeedScreenState();
}

class _CommunityFeedScreenState extends State<CommunityFeedScreen> {
  bool _isLoading = true;
  List<Issue> _issues = [];
  String? _selectedFilter;
  final List<String> _filters = [
    'All',
    'Reported',
    'Verified',
    'In Progress',
    'Resolved',
  ];
  bool _isHyperlocal = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 800));
    setState(() {
      _issues = MockDataService.issues;
      _isLoading = false;
    });
  }

  List<Issue> get _filteredIssues {
    var filtered = _issues;
    
    if (_isHyperlocal) {
      final userArea = widget.user.areaName?.split(',').first.trim() ?? 'Indiranagar';
      // For demo purposes, matching any issue that has the area name in it
      filtered = filtered.where((i) => i.areaName.contains(userArea) || i.areaName.contains('Gomti')).toList(); 
      // added Gomti just to ensure at least some mock issues show up if userArea has no matches
    }
    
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
            else if (_filteredIssues.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.inbox_outlined,
                  title: 'No issues found',
                  subtitle: 'Check back later or explore other filters.',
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

                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            widget.user.areaName?.split(',').first ?? 'Koramangala',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const Icon(Icons.keyboard_arrow_down, color: AppTheme.textPrimary, size: 22),
                        ],
                      ),
                      Text(
                        widget.user.areaName?.split(',').last.trim() ?? 'Bengaluru',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              // Profile & Notification
              Row(
                children: [
                  GestureDetector(
                    onTap: widget.onAlertsTap,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.4),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.notifications, color: AppTheme.textSecondary, size: 24),
                    ),
                  ),
                  const SizedBox(width: 12),
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: Colors.white.withValues(alpha: 0.8),
                    backgroundImage: widget.user.avatarUrl != null
                        ? NetworkImage(widget.user.avatarUrl!)
                        : null,
                    child: widget.user.avatarUrl == null
                        ? const Icon(Icons.person, color: AppTheme.textPrimary)
                        : null,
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
              onTap: () => setState(() => _isHyperlocal = false),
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
              onTap: () => setState(() => _isHyperlocal = true),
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
              setState(() {
                _selectedFilter = filter;
              });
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
                  : const NetworkImage('https://i.pravatar.cc/150?u=fake'),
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

