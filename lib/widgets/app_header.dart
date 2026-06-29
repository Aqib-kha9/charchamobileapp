import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/theme.dart';

/// A reusable gradient header section used at the top of screens.
/// Displays a title, optional subtitle, and optional trailing widget.
///
/// The gradient extends behind the status bar (full-bleed to the top edge)
/// so that scrolling content never overlaps the status bar area. The status
/// bar icons are set to dark to contrast with the light gradient.
class AppHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Gradient? gradient;
  final EdgeInsets padding;

  const AppHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.gradient,
    this.padding = const EdgeInsets.fromLTRB(20, 16, 20, 24),
  });

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.darkStatusBar,
      child: Container(
        decoration: BoxDecoration(
          gradient: gradient ?? AppTheme.primaryGradient,
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(28),
            bottomRight: Radius.circular(28),
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.onPrimary,
                          height: 1.2,
                        ),
                      ),
                    ),
                    ?trailing,
                  ],
                ),
                if (subtitle case final subtitleValue?) ...[
                  const SizedBox(height: 6),
                  Text(
                    subtitleValue,
                    style: TextStyle(
                      fontSize: 14,
                      color: AppTheme.onPrimary.withValues(alpha: 0.85),
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A pinned sliver header for use inside [CustomScrollView].
///
/// The gradient extends behind the status bar. When the user scrolls, the
/// header collapses to just the status-bar height, keeping the gradient
/// visible behind the status bar so scrolling content never overlaps it.
/// Status bar icons are set to dark to contrast with the light gradient.
class PinnedAppHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Gradient? gradient;
  final EdgeInsets padding;

  /// Height of the header content below the status bar.
  /// Defaults to 105 which fits a 26px title + 14px subtitle + trailing icon.
  final double contentHeight;

  const PinnedAppHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.gradient,
    this.padding = const EdgeInsets.fromLTRB(20, 16, 20, 24),
    this.contentHeight = 105,
  });

  @override
  Widget build(BuildContext context) {
    final statusBarHeight = MediaQuery.of(context).padding.top;
    return SliverPersistentHeader(
      pinned: true,
      delegate: _PinnedHeaderDelegate(
        title: title,
        subtitle: subtitle,
        trailing: trailing,
        gradient: gradient,
        padding: padding,
        statusBarHeight: statusBarHeight,
        contentHeight: contentHeight,
      ),
    );
  }
}

class _PinnedHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Gradient? gradient;
  final EdgeInsets padding;
  final double statusBarHeight;
  final double contentHeight;

  _PinnedHeaderDelegate({
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.gradient,
    required this.padding,
    required this.statusBarHeight,
    required this.contentHeight,
  });

  @override
  double get minExtent => statusBarHeight;

  @override
  double get maxExtent => statusBarHeight + contentHeight;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final collapseProgress =
        (shrinkOffset / (maxExtent - minExtent)).clamp(0.0, 1.0);
    final radius = 28 * (1 - collapseProgress);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.darkStatusBar,
      child: ClipRect(
        child: Container(
          decoration: BoxDecoration(
            gradient: gradient ?? AppTheme.primaryGradient,
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(radius),
              bottomRight: Radius.circular(radius),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.only(top: statusBarHeight).add(padding),
            child: Opacity(
              opacity: 1 - collapseProgress,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.onPrimary,
                            height: 1.2,
                          ),
                        ),
                      ),
                      ?trailing,
                    ],
                  ),
                  if (subtitle case final subtitleValue?) ...[
                    const SizedBox(height: 6),
                    Text(
                      subtitleValue,
                      style: TextStyle(
                        fontSize: 14,
                        color: AppTheme.onPrimary.withValues(alpha: 0.85),
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_PinnedHeaderDelegate oldDelegate) {
    return title != oldDelegate.title ||
        subtitle != oldDelegate.subtitle ||
        trailing != oldDelegate.trailing ||
        gradient != oldDelegate.gradient ||
        padding != oldDelegate.padding ||
        statusBarHeight != oldDelegate.statusBarHeight ||
        contentHeight != oldDelegate.contentHeight;
  }
}
