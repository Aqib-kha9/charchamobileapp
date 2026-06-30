import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../models/app_user.dart';
import '../../models/heatmap_zone.dart';
import '../../services/api_service.dart';
import '../../widgets/heatmap_zone_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/shimmer_card.dart';

/// Community Heatmap screen redesigned to PERFECTLY match the Community Feed
/// native social media aesthetic (AppBar blending, square chips, typography).
class CommunityHeatmapScreen extends StatefulWidget {
  final AppUser user;

  const CommunityHeatmapScreen({super.key, required this.user});

  @override
  State<CommunityHeatmapScreen> createState() => _CommunityHeatmapScreenState();
}

class _CommunityHeatmapScreenState extends State<CommunityHeatmapScreen> {
  bool _isLoading = true;
  List<HeatmapZone> _zones = [];
  String _selectedFilter = 'All';
  String? _error;

  final List<Map<String, dynamic>> _filters = [
    {'type': 'All', 'label': 'All Zones', 'icon': Icons.map},
    {'type': 'red', 'label': 'Critical', 'icon': Icons.error_outline_rounded},
    {'type': 'yellow', 'label': 'Attention', 'icon': Icons.warning_amber_rounded},
    {'type': 'green', 'label': 'Healthy', 'icon': Icons.check_circle_outline_rounded},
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
      final data = await ApiService.instance.get('/heatmap', query: {'areaName': widget.user.areaName ?? ''});
      final zonesList =
          (data is Map ? data['zones'] : null) as List<dynamic>? ?? [];
      setState(() {
        _zones = zonesList
            .map((z) => HeatmapZone.fromJson(z as Map<String, dynamic>))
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

  List<HeatmapZone> get _filteredZones {
    if (_selectedFilter == 'All') return _zones;
    return _zones.where((z) => z.status == _selectedFilter).toList();
  }

  int get _cityScore {
    if (_zones.isEmpty) return 0;
    final total = _zones.fold<int>(0, (sum, z) => sum + z.healthScore);
    return (total / _zones.length).round();
  }

  int get _greenCount => _zones.where((z) => z.status == 'green').length;
  int get _yellowCount => _zones.where((z) => z.status == 'yellow').length;
  int get _redCount => _zones.where((z) => z.status == 'red').length;

  String get _cityStatusLabel {
    if (_cityScore >= 70) return 'Healthy';
    if (_cityScore >= 40) return 'Needs Attention';
    return 'Critical';
  }

  IconData get _cityStatusIcon {
    if (_cityScore >= 70) return Icons.check_circle_rounded;
    if (_cityScore >= 40) return Icons.warning_rounded;
    return Icons.error_rounded;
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

            // ── Zones list ──
            if (_isLoading)
              SliverToBoxAdapter(
                child: SizedBox(
                  height: MediaQuery.of(context).size.height * 0.5,
                  child: const ShimmerList(count: 3),
                ),
              )
            else if (_error != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Couldn\'t load heatmap',
                  subtitle: '$_error\n\nPull down to retry.',
                ),
              )
            else if (_filteredZones.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.map_outlined,
                  title: 'No zones found',
                  subtitle:
                      'No ${_selectedFilter == 'All' ? '' : _selectedFilter} zones '
                      'to display. Try a different filter.',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(0, 8, 0, 100),
                sliver: SliverList.builder(
                  itemCount: _filteredZones.length,
                  itemBuilder: (context, index) {
                    final zone = _filteredZones[index];
                    return HeatmapZoneCard(
                      zone: zone,
                      onTap: () => _showZoneDetail(context, zone),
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
            AppTheme.primary,
            AppTheme.background,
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
          // ── Title & Info Row ──
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Text(
                        'Civic Heatmap',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(Icons.map_outlined, color: AppTheme.textPrimary, size: 20),
                    ],
                  ),
                  const Text(
                    'Neighbourhood health at a glance',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () => _showLegendSheet(context),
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
          
          // ── City Health Overview (Glassmorphism inside gradient) ──
          _buildCityOverview(),
          
          const SizedBox(height: 16),
          
          // ── Zone Status Summary Pill ──
          _buildZoneSummary(),
          
          const SizedBox(height: 20),
          
          // ── Square Filter Chips ──
          _buildSquareFilterChips(),
        ],
      ),
    );
  }

  Widget _buildCityOverview() {
    final scoreColor = AppTheme.heatmapColor(
      _cityScore >= 70 ? 'green' : _cityScore >= 40 ? 'yellow' : 'red',
    );
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.6), // Glassmorphism look
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.8), width: 1.5),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'City Health Score',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '$_cityScore',
                        style: const TextStyle(
                          fontSize: 44,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.textPrimary,
                          height: 1,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Padding(
                        padding: EdgeInsets.only(bottom: 6),
                        child: Text(
                          '/ 100',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textHint,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: scoreColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: scoreColor.withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  children: [
                    Icon(_cityStatusIcon, color: scoreColor, size: 24),
                    const SizedBox(height: 4),
                    Text(
                      _cityStatusLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: scoreColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: _cityScore / 100,
              minHeight: 8,
              backgroundColor: AppTheme.surfaceVariant,
              valueColor: AlwaysStoppedAnimation<Color>(scoreColor),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Based on ${_zones.length} monitored neighbourhoods',
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildZoneSummary() {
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
            icon: Icons.check_circle_rounded,
            value: '$_greenCount',
            label: 'Healthy',
            color: AppTheme.success,
          ),
          Container(width: 1, height: 28, color: AppTheme.border.withValues(alpha: 0.5)),
          _summaryItem(
            icon: Icons.warning_rounded,
            value: '$_yellowCount',
            label: 'Attention',
            color: AppTheme.warning,
          ),
          Container(width: 1, height: 28, color: AppTheme.border.withValues(alpha: 0.5)),
          _summaryItem(
            icon: Icons.error_rounded,
            value: '$_redCount',
            label: 'Critical',
            color: AppTheme.danger,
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

  void _showZoneDetail(BuildContext context, HeatmapZone zone) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.85,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            child: Column(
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
                // Zone header
                Row(
                  children: [
                    Icon(
                      zone.status == 'green' ? Icons.check_circle_rounded :
                      zone.status == 'yellow' ? Icons.warning_rounded : Icons.error_rounded,
                      color: AppTheme.heatmapColor(zone.status),
                      size: 36,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            zone.areaName,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.heatmapBgColor(zone.status),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              zone.statusLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.heatmapColor(zone.status),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${zone.healthScore}',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.heatmapColor(zone.status),
                            height: 1,
                          ),
                        ),
                        const Text(
                          '/ 100',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                // Stats grid
                Row(
                  children: [
                    Expanded(
                        child: _detailStat('Total Issues', '${zone.totalIssues}',
                        Icons.report_problem_outlined)),
                    const SizedBox(width: 10),
                    Expanded(
                        child: _detailStat('Open', '${zone.openIssues}',
                        Icons.pending_actions_outlined)),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                        child: _detailStat('Resolved', '${zone.resolvedIssues}',
                        Icons.check_circle_outline)),
                    const SizedBox(width: 10),
                    Expanded(
                        child: _detailStat(
                        'Resolution Rate',
                        '${zone.resolutionRate.toStringAsFixed(0)}%',
                        Icons.trending_up)),
                  ],
                ),
                const SizedBox(height: 16),
                // Bottom info
                _detailInfoRow(
                    'Top Category', zone.topCategory, Icons.category_outlined),
                const SizedBox(height: 10),
                _detailInfoRow(
                  'Avg Resolution',
                  '${zone.avgResolutionDays} days',
                  Icons.schedule_outlined,
                ),
                const SizedBox(height: 10),
                _detailInfoRow(
                  'Coverage Radius',
                  '${zone.radiusKm} km',
                  Icons.radio_button_unchecked,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailStat(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppTheme.primary, size: 20),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailInfoRow(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.textSecondary, size: 18),
        const SizedBox(width: 10),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: AppTheme.textSecondary,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }

  void _showLegendSheet(BuildContext context) {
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
                  Icon(Icons.map, color: AppTheme.primary, size: 24),
                  SizedBox(width: 10),
                  Text(
                    'Heatmap Legend',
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
                'The Civic Heatmap visualizes the health of neighbourhoods '
                'based on issue volume, resolution rate, and response times.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppTheme.textSecondary,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 16),
              _legendItem(Icons.check_circle_rounded, AppTheme.success, 'Healthy (70-100)',
                  'Well-maintained area with fast resolution times.'),
              _legendItem(Icons.warning_rounded, AppTheme.warning, 'Needs Attention (40-69)',
                  'Moderate issue load; some delays in resolution.'),
              _legendItem(Icons.error_rounded, AppTheme.danger, 'Critical (0-39)',
                  'High volume of unresolved issues; needs urgent focus.'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _legendItem(IconData icon, Color color, String title, String desc) {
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
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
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
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                    height: 1.4,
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
