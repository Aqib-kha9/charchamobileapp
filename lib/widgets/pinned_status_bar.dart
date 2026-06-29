import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/theme.dart';

/// A pinned sliver that paints a solid [color] (or [gradient]) behind the
/// status bar so that scrolling content never overlaps the status bar area.
///
/// Place this as the **first** sliver in a [CustomScrollView]. It occupies
/// exactly the status-bar height and stays pinned at the top while scrolling.
/// Status bar icons are set to dark to contrast with light backgrounds.
///
/// For screens whose first sliver is a full gradient header (e.g. profile),
/// use this to guarantee the gradient remains visible behind the status bar
/// even after the header scrolls away.
class PinnedStatusBar extends StatelessWidget {
  /// Solid background color. Ignored if [gradient] is provided.
  final Color? color;

  /// Optional gradient background.
  final Gradient? gradient;

  /// Status bar icon style. Defaults to dark icons for light backgrounds.
  final SystemUiOverlayStyle? systemUiOverlayStyle;

  const PinnedStatusBar({
    super.key,
    this.color,
    this.gradient,
    this.systemUiOverlayStyle,
  });

  @override
  Widget build(BuildContext context) {
    final statusBarHeight = MediaQuery.of(context).padding.top;
    return SliverPersistentHeader(
      pinned: true,
      delegate: _PinnedStatusBarDelegate(
        height: statusBarHeight,
        color: color ?? AppTheme.background,
        gradient: gradient,
        overlayStyle: systemUiOverlayStyle ?? AppTheme.darkStatusBar,
      ),
    );
  }
}

class _PinnedStatusBarDelegate extends SliverPersistentHeaderDelegate {
  final double height;
  final Color color;
  final Gradient? gradient;
  final SystemUiOverlayStyle overlayStyle;

  _PinnedStatusBarDelegate({
    required this.height,
    required this.color,
    required this.gradient,
    required this.overlayStyle,
  });

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Container(
        decoration: BoxDecoration(
          color: gradient == null ? color : null,
          gradient: gradient,
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_PinnedStatusBarDelegate oldDelegate) {
    return height != oldDelegate.height ||
        color != oldDelegate.color ||
        gradient != oldDelegate.gradient ||
        overlayStyle != oldDelegate.overlayStyle;
  }
}
