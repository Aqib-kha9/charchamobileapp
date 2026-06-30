import 'package:flutter/material.dart';
import '../../config/app_config.dart';
import '../../config/theme.dart';
import '../../models/app_user.dart';
import '../../services/api_service.dart';
import '../../widgets/empty_state.dart';

/// Authority Directory screen redesigned to perfectly match the Feed and Alerts screens.
/// Uses CustomScrollView, seamless gradient header, glassmorphic search, and flat border-based cards.
class AuthorityDirectoryScreen extends StatefulWidget {
  final AppUser user;
  const AuthorityDirectoryScreen({super.key, required this.user});

  @override
  State<AuthorityDirectoryScreen> createState() =>
      _AuthorityDirectoryScreenState();
}

class _AuthorityDirectoryScreenState extends State<AuthorityDirectoryScreen> {
  List<Map<String, dynamic>> _authorities = [];
  String _searchQuery = '';
  bool _isLoading = true;
  String? _error;

  /// Top citizen from the leaderboard (may be null if no data yet).
  Map<String, dynamic>? _topCitizen;

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      // Fetch authorities and the top citizen in parallel.
      final results = await Future.wait([
        ApiService.instance.get('/users/authorities', query: {'areaName': widget.user.areaName ?? ''}),
        ApiService.instance.get('/users/leaderboard', query: {'limit': '1', 'areaName': widget.user.areaName ?? ''}),
      ]);

      final authData = results[0];
      final authList =
          (authData is Map ? authData['authorities'] : null) as List<dynamic>? ??
              [];

      final lbData = results[1];
      final lbList =
          (lbData is Map ? lbData['leaderboard'] : null) as List<dynamic>? ?? [];

      if (!mounted) return;
      setState(() {
        _authorities = authList.map((a) => a as Map<String, dynamic>).toList();
        _topCitizen =
            lbList.isNotEmpty ? lbList[0] as Map<String, dynamic> : null;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filteredAuthorities {
    if (_searchQuery.isEmpty) return _authorities;
    return _authorities
        .where((a) {
          final name = (a['name'] as String?)?.toLowerCase() ?? '';
          final desig = (a['designation'] as String?)?.toLowerCase() ?? '';
          final dept = (a['department'] as String?)?.toLowerCase() ?? '';
          final q = _searchQuery.toLowerCase();
          return name.contains(q) || desig.contains(q) || dept.contains(q);
        })
        .toList();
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
                colors: [AppTheme.primaryDark, AppTheme.primary],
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
            // ── Gradient Header ──
            SliverToBoxAdapter(child: _buildHeader(context)),

            // ── Search Bar ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: _buildSearchBar(),
              ),
            ),

            // ── Top Citizen Card ──
            if (_topCitizen != null)
              SliverToBoxAdapter(child: _buildTopCitizenCard()),

            // ── Authority List ──
            if (_isLoading)
              const SliverFillRemaining(
                child: Center(
                    child: CircularProgressIndicator(color: AppTheme.primary)),
              )
            else if (_error != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Couldn\'t load directory',
                  subtitle: '$_error\n\nPull down to retry.',
                ),
              )
            else if (_filteredAuthorities.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'No authorities found',
                  subtitle: 'No authorities are onboarded in your area yet.',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(0, 16, 0, 100),
                sliver: SliverList.builder(
                  itemCount: _filteredAuthorities.length,
                  itemBuilder: (context, index) {
                    return _authorityCard(_filteredAuthorities[index]);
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
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppTheme.primary, AppTheme.background],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Authority Directory',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Contact your local government departments.',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border.withValues(alpha: 0.5)),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => _searchQuery = v),
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppTheme.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: 'Search authorities (e.g. Water, PWD)...',
          hintStyle: const TextStyle(color: AppTheme.textHint, fontSize: 14),
          prefixIcon: const Icon(Icons.search_rounded,
              color: AppTheme.textSecondary, size: 20),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear_rounded,
                      color: AppTheme.textSecondary, size: 20),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  Widget _buildTopCitizenCard() {
    final name = _topCitizen!['name'] as String? ?? 'Community Hero';
    final avatarUrl = _topCitizen!['avatarUrl'] as String?;
    final resolved = _topCitizen!['issuesResolved'] as int? ?? 0;
    final impact = _topCitizen!['impactScore'] as int? ?? 0;
    final resolvedAvatarUrl = AppConfig.resolveImageUrl(avatarUrl);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.border.withValues(alpha: 0.8)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryDark.withValues(alpha: 0.05),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // Top subtle banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.04),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(24),
              ),
              border: Border(
                bottom:
                    BorderSide(color: AppTheme.border.withValues(alpha: 0.5)),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.emoji_events_rounded,
                      color: Colors.amber, size: 16),
                ),
                const SizedBox(width: 8),
                Text(
                  'TOP CITIZEN • $impact IMPACT',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: Colors.amber.shade700,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        backgroundColor: AppTheme.surface,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                        title: const Row(
                          children: [
                            Icon(Icons.emoji_events_rounded, color: Colors.amber),
                            SizedBox(width: 8),
                            Text('Top Citizen'),
                          ],
                        ),
                        content: const Text(
                          'The Top Citizen is the community member in your area with the highest Impact Score. '
                          'This score is earned by reporting legitimate issues, verifying others\' reports, and actively contributing to a better neighborhood.',
                          style: TextStyle(color: AppTheme.textSecondary, height: 1.5),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Got it',
                                style: TextStyle(color: AppTheme.primary)),
                          ),
                        ],
                      ),
                    );
                  },
                  child: const Icon(Icons.info_outline_rounded,
                      color: AppTheme.textHint, size: 18),
                ),
              ],
            ),
          ),

          // Profile Details
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                // Avatar with simple clean border
                Stack(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: AppTheme.primary.withValues(alpha: 0.3),
                            width: 1.5),
                      ),
                      child: CircleAvatar(
                        radius: 28,
                        backgroundColor: AppTheme.surfaceVariant,
                        backgroundImage: resolvedAvatarUrl.isNotEmpty
                            ? NetworkImage(resolvedAvatarUrl)
                            : null,
                        child: resolvedAvatarUrl.isEmpty
                            ? Text(
                                name.isNotEmpty
                                    ? name[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.primary,
                                ),
                              )
                            : null,
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: const Icon(Icons.verified_rounded,
                            size: 14, color: AppTheme.primary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 16),

                // Name and Stats
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      // Stats Row
                      Row(
                        children: [
                          _buildStatBadge(Icons.check_circle_rounded,
                              '$resolved Resolved', AppTheme.success),
                          const SizedBox(width: 8),
                          _buildStatBadge(Icons.star_rounded,
                              '$impact pts', AppTheme.warning),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatBadge(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _authorityCard(Map<String, dynamic> auth) {
    final name = auth['name'] as String? ?? 'Unknown';
    final designation = auth['designation'] as String? ?? 'Authority';
    final dept = auth['department'] as String? ?? 'Civic Administration';
    final isVerified = auth['isVerifiedAuthority'] as bool? ?? false;
    final email = auth['email'] as String? ?? '';
    final avatarUrl = AppConfig.resolveImageUrl(auth['avatarUrl'] as String?);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header: Avatar, Name, Designation ──
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
                  backgroundImage: avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
                  child: avatarUrl.isEmpty
                      ? Text(
                          name.isNotEmpty ? name[0].toUpperCase() : '?',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primary,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isVerified) ...[
                            const SizedBox(width: 4),
                            const Icon(Icons.verified,
                                color: AppTheme.primary, size: 16),
                          ]
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        designation,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(Icons.business,
                              size: 12, color: AppTheme.textHint),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              dept,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textHint,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            
            if (email.isNotEmpty) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _actionButton(
                      icon: Icons.email_outlined,
                      label: email,
                      color: AppTheme.info,
                    ),
                  ),
                ],
              ),
            ]
          ],
        ),
      ),
    );
  }

  Widget _actionButton(
      {required IconData icon, required String label, required Color color}) {
    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
