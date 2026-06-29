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

class MyReportsScreen extends StatefulWidget {
  final AppUser user;

  const MyReportsScreen({super.key, required this.user});

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  bool _isLoading = true;
  List<Issue> _myIssues = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 600));
    setState(() {
      // For mock purposes, if no issues match exactly, just show a subset
      // so the screen isn't completely empty for demo.
      final exactMatches = MockDataService.issues
          .where((issue) => issue.reporterName == widget.user.name)
          .toList();
      
      if (exactMatches.isNotEmpty) {
        _myIssues = exactMatches;
      } else {
        // Fallback for demo: show first 2 issues as "my issues"
        _myIssues = MockDataService.issues.take(2).toList();
      }
      
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.primary,
        elevation: 0,
        title: const Text(
          'My Reports',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        systemOverlayStyle: AppTheme.darkStatusBar,
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        color: AppTheme.primary,
        child: _isLoading
            ? ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: 3,
                itemBuilder: (context, index) => const Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: ShimmerCard(),
                ),
              )
            : _myIssues.isEmpty
                ? const SingleChildScrollView(
                    physics: AlwaysScrollableScrollPhysics(),
                    child: SizedBox(
                      height: 500,
                      child: EmptyState(
                        icon: Icons.history,
                        title: 'No reports yet',
                        subtitle: 'Issues you report will appear here.',
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(0, 16, 0, 100),
                    itemCount: _myIssues.length,
                    itemBuilder: (context, index) {
                      final issue = _myIssues[index];
                      return IssueCard(
                        issue: issue,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => IssueDetailScreen(
                                issue: issue,
                                user: widget.user,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
      ),
    );
  }
}
