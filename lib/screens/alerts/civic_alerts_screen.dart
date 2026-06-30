import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../models/app_user.dart';
import '../../models/civic_alert.dart';
import '../../services/api_service.dart';
import '../../widgets/alert_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/shimmer_card.dart';

/// Civic Alerts screen redesigned to PERFECTLY match the Community Feed
/// native social media aesthetic (AppBar blending, square chips, typography).
class CivicAlertsScreen extends StatefulWidget {
  final AppUser user;

  const CivicAlertsScreen({super.key, required this.user});

  @override
  State<CivicAlertsScreen> createState() => _CivicAlertsScreenState();
}

class _CivicAlertsScreenState extends State<CivicAlertsScreen> {
  bool _isLoading = true;
  List<CivicAlert> _alerts = [];
  String _selectedFilter = 'All';
  String? _error;

  /// Alert type filters with high-quality icons.
  final List<Map<String, dynamic>> _filters = [
    {'type': 'All', 'label': 'All', 'icon': Icons.dashboard},
    {'type': 'outage', 'label': 'Outage', 'icon': Icons.power_off_rounded},
    {'type': 'advisory', 'label': 'Advisory', 'icon': Icons.campaign_rounded},
    {'type': 'update', 'label': 'Update', 'icon': Icons.update_rounded},
    {'type': 'achievement', 'label': 'Achievement', 'icon': Icons.emoji_events_rounded},
    {'type': 'warning', 'label': 'Warning', 'icon': Icons.report_problem_rounded},
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      // Pass user location so backend can filter by proximity.
      final query = <String, String>{};
      if (widget.user.latitude != 0 && widget.user.longitude != 0) {
        query['lat'] = widget.user.latitude.toString();
        query['lng'] = widget.user.longitude.toString();
      }
      if (widget.user.areaName != null && widget.user.areaName!.isNotEmpty) {
        query['areaName'] = widget.user.areaName!;
      }
      final data = await ApiService.instance.get('/alerts', query: query);
      final alertsList =
          (data is Map ? data['alerts'] : null) as List<dynamic>? ?? [];
      setState(() {
        _alerts = alertsList
            .map((a) => CivicAlert.fromJson(a as Map<String, dynamic>))
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  List<CivicAlert> get _filteredAlerts {
    if (_selectedFilter == 'All') return _alerts;
    return _alerts.where((a) => a.type == _selectedFilter).toList();
  }

  int get _activeCount => _alerts.where((a) => a.isActive).length;
  int get _unreadCount => _alerts.where((a) => !a.isRead).length;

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
                  AppTheme.primaryDark,
                  AppTheme.primary,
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
            // ── Neat & Clean Header ──
            SliverToBoxAdapter(child: _buildHeader(context)),

            // ── Alerts list ──
            if (_isLoading)
              SliverToBoxAdapter(
                child: SizedBox(
                  height: MediaQuery.of(context).size.height * 0.6,
                  child: const ShimmerList(count: 4),
                ),
              )
            else if (_error != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Couldn\'t load alerts',
                  subtitle: '$_error\n\nPull down to retry.',
                ),
              )
            else if (_filteredAlerts.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.notifications_off_outlined,
                  title: 'No alerts here',
                  subtitle:
                      'No ${_selectedFilter == 'All' ? '' : _selectedFilter} alerts '
                      'right now. You\'ll be the first to know when something happens.',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.only(bottom: 100),
                sliver: SliverList.separated(
                  itemCount: _filteredAlerts.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 4),
                  itemBuilder: (context, index) {
                    final alert = _filteredAlerts[index];
                    return AlertCard(
                      alert: alert,
                      onTap: () => _markAsRead(alert),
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
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Civic Alerts',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.notifications_active, color: AppTheme.textPrimary, size: 20),
                    ],
                  ),
                  Text(
                    widget.user.areaName ?? 'Your neighborhood',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              // Info Button
              GestureDetector(
                onTap: () => _showInfoSheet(context),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.4),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.info_outline, color: AppTheme.textSecondary, size: 24),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 24),
          
          // ── Summary Stats ──
          _buildSummaryStats(),
          
          const SizedBox(height: 20),
          
          // ── Square Filter Chips (Like Feed) ──
          _buildSquareFilterChips(),
        ],
      ),
    );
  }

  Widget _buildSummaryStats() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.8), width: 1.5),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _summaryItem(
            icon: Icons.bolt,
            value: '$_activeCount',
            label: 'Active',
            color: AppTheme.warning,
          ),
          Container(width: 1, height: 28, color: AppTheme.border.withValues(alpha: 0.5)),
          _summaryItem(
            icon: Icons.mark_email_unread_outlined,
            value: '$_unreadCount',
            label: 'Unread',
            color: AppTheme.primary,
          ),
          Container(width: 1, height: 28, color: AppTheme.border.withValues(alpha: 0.5)),
          _summaryItem(
            icon: Icons.check_circle_outline,
            value: '${_alerts.length}',
            label: 'Total',
            color: AppTheme.success,
          ),
        ],
      ),
    );
  }

  Widget _summaryItem({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSquareFilterChips() {
    return SizedBox(
      height: 60,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _filters.length,
        itemBuilder: (context, index) {
          final filter = _filters[index];
          final type = filter['type'] as String;
          final label = filter['label'] as String;
          final icon = filter['icon'] as IconData;
          final isSelected = _selectedFilter == type;
          
          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedFilter = type;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              width: 75,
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
                    label,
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

  void _markAsRead(CivicAlert alert) {
    if (alert.isRead) return;
    setState(() {
      final idx = _alerts.indexWhere((a) => a.id == alert.id);
      if (idx != -1) {
        _alerts[idx] = alert.copyWith(isRead: true);
      }
    });
  }

  void _showInfoSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          20, 
          20, 
          20, 
          MediaQuery.of(context).viewInsets.bottom + 32,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppTheme.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: const [
                Icon(Icons.notifications_active,
                    color: AppTheme.primary, size: 24),
                SizedBox(width: 10),
                Text(
                  'About Civic Alerts',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'Civic Alerts bring you real-time updates about your neighbourhood — '
              'water outages, road repairs, dengue advisories, community achievements, '
              'and urgent warnings.',
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondary,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 14),
            _infoRow(Icons.power_off_rounded, 'Outage', 'Service disruptions (water, power, etc.)', const Color(0xFFE53935)),
            _infoRow(Icons.campaign_rounded, 'Advisory', 'Health & safety advisories', const Color(0xFF1E88E5)),
            _infoRow(Icons.update_rounded, 'Update', 'Progress on civic issues', const Color(0xFF7B1FA2)),
            _infoRow(Icons.emoji_events_rounded, 'Achievement', 'Community milestones & wins', const Color(0xFF2E7D32)),
            _infoRow(Icons.report_problem_rounded, 'Warning', 'Urgent alerts needing attention', const Color(0xFFFB8C00)),
          ],
        ),
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String title, String desc, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                Text(
                  desc,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
