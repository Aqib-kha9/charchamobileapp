import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../models/app_user.dart';
import '../../models/issue.dart';
import '../../services/authority_issue_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/priority_badge.dart';
import '../../widgets/severity_badge.dart';
import '../../widgets/status_badge.dart';
import 'authority_issue_detail_screen.dart';

/// Authority Issue List (doc §5.1.11.2).
///
/// Filterable, role-scoped list of issues. Filters: status, category,
/// ward, priority. The underlying data is already scoped by the RBAC
/// engine via [AuthorityIssueService.scopedFor].
class AuthorityIssueListScreen extends StatefulWidget {
  final AppUser user;
  const AuthorityIssueListScreen({super.key, required this.user});

  @override
  State<AuthorityIssueListScreen> createState() =>
      _AuthorityIssueListScreenState();
}

class _AuthorityIssueListScreenState
    extends State<AuthorityIssueListScreen> {
  String? _statusFilter;
  String? _categoryFilter;
  String? _wardFilter;
  String _priorityFilter = 'all'; // all | high | medium | low
  String _search = '';

  @override
  void initState() {
    super.initState();
    AuthorityIssueService.instance.load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Issues'),
        centerTitle: false,
      ),
      body: ListenableBuilder(
        listenable: AuthorityIssueService.instance,
        builder: (context, _) {
          final issues = _filtered();
          return Column(
            children: [
              _SearchBar(
                value: _search,
                onChanged: (v) => setState(() => _search = v),
              ),
              _FilterChips(
                status: _statusFilter,
                category: _categoryFilter,
                ward: _wardFilter,
                priority: _priorityFilter,
                user: widget.user,
                onStatus: (v) =>
                    setState(() => _statusFilter = v),
                onCategory: (v) =>
                    setState(() => _categoryFilter = v),
                onWard: (v) => setState(() => _wardFilter = v),
                onPriority: (v) =>
                    setState(() => _priorityFilter = v),
              ),
              Expanded(
                child: issues.isEmpty
                    ? const EmptyState(
                        icon: Icons.filter_alt_off,
                        title: 'No issues match',
                        subtitle:
                            'Try adjusting your filters or search query.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                            16, 4, 16, 24),
                        itemCount: issues.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: 10),
                        itemBuilder: (context, i) => _IssueRow(
                          issue: issues[i],
                          user: widget.user,
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<Issue> _filtered() {
    var list = AuthorityIssueService.instance.scopedFor(widget.user);

    if (_statusFilter != null) {
      list = list
          .where((i) => i.status == _statusFilter)
          .toList();
    }
    if (_categoryFilter != null) {
      list = list
          .where((i) => i.category == _categoryFilter)
          .toList();
    }
    if (_wardFilter != null) {
      list = list.where((i) => i.ward == _wardFilter).toList();
    }
    if (_priorityFilter == 'high') {
      list = list.where((i) => i.priorityScore >= 70).toList();
    } else if (_priorityFilter == 'medium') {
      list = list
          .where((i) =>
              i.priorityScore >= 40 && i.priorityScore < 70)
          .toList();
    } else if (_priorityFilter == 'low') {
      list = list.where((i) => i.priorityScore < 40).toList();
    }
    if (_search.trim().isNotEmpty) {
      final q = _search.toLowerCase();
      list = list
          .where((i) =>
              i.title.toLowerCase().contains(q) ||
              i.areaName.toLowerCase().contains(q) ||
              i.category.toLowerCase().contains(q))
          .toList();
    }
    // Sort: overdue first, then priority desc.
    list.sort((a, b) {
      final aOver = a.isOverdue ? 1 : 0;
      final bOver = b.isOverdue ? 1 : 0;
      if (aOver != bOver) return bOver - aOver;
      return b.priorityScore.compareTo(a.priorityScore);
    });
    return list;
  }
}

// ──────────────────────────────────────────────
// Search bar
// ──────────────────────────────────────────────
class _SearchBar extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const _SearchBar({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: TextField(
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: 'Search issues, areas, categories…',
          prefixIcon: const Icon(Icons.search, size: 20),
          suffixIcon: value.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 18),
                  onPressed: () => onChanged(''),
                )
              : null,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
              horizontal: 12, vertical: 10),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────
// Filter chips
// ──────────────────────────────────────────────
class _FilterChips extends StatelessWidget {
  final String? status;
  final String? category;
  final String? ward;
  final String priority;
  final AppUser user;
  final ValueChanged<String?> onStatus;
  final ValueChanged<String?> onCategory;
  final ValueChanged<String?> onWard;
  final ValueChanged<String> onPriority;

  const _FilterChips({
    required this.status,
    required this.category,
    required this.ward,
    required this.priority,
    required this.user,
    required this.onStatus,
    required this.onCategory,
    required this.onWard,
    required this.onPriority,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          _FilterButton(
            label: status ?? 'Status',
            selected: status != null,
            items: AppConfig.statusPipeline,
            value: status,
            onSelected: onStatus,
          ),
          _FilterButton(
            label: category ?? 'Category',
            selected: category != null,
            items: AppConfig.issueCategories,
            value: category,
            onSelected: onCategory,
          ),
          // Ward filter only meaningful for dept head / super admin.
          if (user.isDepartmentHead || user.isSuperAdmin)
            _FilterButton(
              label: ward ?? 'Ward',
              selected: ward != null,
              items: const [
                'Hazratganj',
                'Indiranagar',
                'Gomti Nagar',
                'Charbagh',
                'Aminabad',
                'Aliganj',
              ],
              value: ward,
              onSelected: onWard,
            ),
          _FilterButton(
            label: _priorityLabel(priority),
            selected: priority != 'all',
            items: const ['all', 'high', 'medium', 'low'],
            value: priority,
            onSelected: (v) => onPriority(v ?? 'all'),
            labelFor: _priorityLabel,
          ),
        ],
      ),
    );
  }

  String _priorityLabel(String p) => switch (p) {
        'high' => 'High Priority',
        'medium' => 'Medium Priority',
        'low' => 'Low Priority',
        _ => 'Priority',
      };
}

class _FilterButton extends StatelessWidget {
  final String label;
  final bool selected;
  final List<String> items;
  final String? value;
  final ValueChanged<String?> onSelected;
  final String Function(String)? labelFor;

  const _FilterButton({
    required this.label,
    required this.selected,
    required this.items,
    required this.value,
    required this.onSelected,
    this.labelFor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8, top: 6, bottom: 6),
      child: Material(
        color: selected
            ? const Color(0xFF1E3A8A)
            : Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _showMenu(context),
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected
                    ? const Color(0xFF1E3A8A)
                    : Colors.grey.shade300,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.expand_more,
                  size: 16,
                  color: selected ? Colors.white : Colors.grey.shade600,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showMenu(BuildContext context) async {
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null) return;
    final position =
        renderBox.localToGlobal(Offset.zero) & renderBox.size;
    final selected = await showMenu<String?>(
      context: context,
      position: RelativeRect.fromLTRB(
        position.left,
        position.bottom + 4,
        position.right,
        0,
      ),
      items: [
        PopupMenuItem<String?>(
          value: null,
          child: Text(labelFor != null ? 'All' : 'Clear'),
        ),
        ...items.map(
          (it) => PopupMenuItem<String?>(
            value: it,
            child: Text(labelFor != null ? labelFor!(it) : it),
          ),
        ),
      ],
    );
    onSelected(selected);
  }
}

// ──────────────────────────────────────────────
// Issue row
// ──────────────────────────────────────────────
class _IssueRow extends StatelessWidget {
  final Issue issue;
  final AppUser user;
  const _IssueRow({required this.issue, required this.user});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AuthorityIssueDetailScreen(
              issueId: issue.id,
              user: user,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: issue.imageUrl != null
                    ? Image.network(
                        issue.imageUrl!,
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          width: 56,
                          height: 56,
                          color: Colors.grey.shade200,
                          child: const Icon(Icons.broken_image, size: 20),
                        ),
                      )
                    : Container(
                        width: 56,
                        height: 56,
                        color: Colors.grey.shade200,
                        child: const Icon(Icons.image, size: 20),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (issue.isOverdue)
                      Container(
                        margin: const EdgeInsets.only(bottom: 4),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'OVERDUE',
                          style: TextStyle(
                            color: Color(0xFFEF4444),
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    Text(
                      issue.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        StatusBadge(status: issue.status, compact: true),
                        SeverityBadge(severity: issue.severity),
                        PriorityBadge(
                          score: issue.priorityScore,
                          label: issue.priorityLabel,
                          compact: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${issue.areaName} · ${issue.ward}',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}
