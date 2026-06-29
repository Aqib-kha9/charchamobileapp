import 'package:flutter/material.dart';
import '../config/theme.dart';

/// A shimmer loading placeholder card used while content loads.
class ShimmerCard extends StatelessWidget {
  final double height;

  const ShimmerCard({super.key, this.height = 280});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image placeholder
          Expanded(
            flex: 5,
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.surfaceVariant,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
            ),
          ),
          // Content placeholder
          Expanded(
            flex: 4,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _shimmerLine(width: double.infinity, height: 14),
                  const SizedBox(height: 8),
                  _shimmerLine(width: 200, height: 14),
                  const Spacer(),
                  Row(
                    children: [
                      _shimmerLine(width: 24, height: 24, radius: 12),
                      const SizedBox(width: 8),
                      _shimmerLine(width: 120, height: 12),
                      const Spacer(),
                      _shimmerLine(width: 60, height: 20, radius: 10),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _shimmerLine(
      {required double width, required double height, double radius = 4}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// A list of shimmer cards for feed loading states.
class ShimmerList extends StatelessWidget {
  final int count;
  final double cardHeight;

  const ShimmerList({
    super.key,
    this.count = 3,
    this.cardHeight = 280,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: count,
      itemBuilder: (context, index) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: ShimmerCard(height: cardHeight),
      ),
    );
  }
}
