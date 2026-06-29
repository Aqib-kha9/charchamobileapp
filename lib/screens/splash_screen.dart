import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/app_config.dart';
import '../config/theme.dart';

/// Premium animated splash screen for CHARCHA.
///
/// Design philosophy: restrained, intentional motion. A staggered entrance
/// (logo → accent line → wordmark → tagline) replaces bouncy/elastic curves
/// with smooth easeOutCubic for a crafted, non-templated feel. A subtle radial
/// glow replaces random decorative circles, and a three-dot pulse replaces the
/// generic spinner.
class SplashScreen extends StatefulWidget {
  final VoidCallback onComplete;

  const SplashScreen({super.key, required this.onComplete});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _masterController;
  late AnimationController _pulseController;

  late Animation<double> _logoScale;
  late Animation<double> _logoFade;
  late Animation<double> _lineGrow;
  late Animation<double> _wordmarkFade;
  late Animation<Offset> _wordmarkSlide;
  late Animation<double> _taglineFade;

  @override
  void initState() {
    super.initState();

    // Single master controller drives the staggered entrance.
    _masterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    );

    // Logo — smooth scale + fade (easeOutCubic, never elastic).
    _logoScale = Tween<double>(begin: 0.72, end: 1.0).animate(
      CurvedAnimation(
        parent: _masterController,
        curve: const Interval(0.0, 0.45, curve: Curves.easeOutCubic),
      ),
    );
    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _masterController,
        curve: const Interval(0.0, 0.35, curve: Curves.easeIn),
      ),
    );

    // Accent line grows outward beneath the logo.
    _lineGrow = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _masterController,
        curve: const Interval(0.35, 0.68, curve: Curves.easeOutCubic),
      ),
    );

    // Wordmark — fade + gentle rise.
    _wordmarkFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _masterController,
        curve: const Interval(0.42, 0.72, curve: Curves.easeOut),
      ),
    );
    _wordmarkSlide =
        Tween<Offset>(begin: const Offset(0, 0.18), end: Offset.zero).animate(
      CurvedAnimation(
        parent: _masterController,
        curve: const Interval(0.42, 0.72, curve: Curves.easeOutCubic),
      ),
    );

    // Tagline — fades in last.
    _taglineFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _masterController,
        curve: const Interval(0.62, 0.92, curve: Curves.easeIn),
      ),
    );

    // Continuous pulse for the loading dots.
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat();

    _masterController.forward();

    Future.delayed(const Duration(milliseconds: 3100), () {
      if (mounted) widget.onComplete();
    });
  }

  @override
  void dispose() {
    _masterController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        // Dark status bar icons — the hero gradient is light ice blue.
        value: AppTheme.darkStatusBar,
        child: Container(
          decoration: const BoxDecoration(gradient: AppTheme.heroGradient),
          child: SafeArea(
          child: Stack(
            children: [
              // ── Subtle radial glow behind the logo ──
              Positioned.fill(child: CustomPaint(painter: _GlowPainter())),

              // ── Content (shifted toward the upper third) ──
              Align(
                alignment: const Alignment(0, -0.35),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Logo mark
                    AnimatedBuilder(
                      animation: _masterController,
                      builder: (context, child) {
                        return Transform.scale(
                          scale: _logoScale.value,
                          child: Opacity(
                            opacity: _logoFade.value,
                            child: child,
                          ),
                        );
                      },
                      child: _buildLogoMark(),
                    ),
                    const SizedBox(height: 30),

                    // Accent line
                    _buildAccentLine(),
                    const SizedBox(height: 22),

                    // Wordmark
                    SlideTransition(
                      position: _wordmarkSlide,
                      child: FadeTransition(
                        opacity: _wordmarkFade,
                        child: _buildWordmark(),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Tagline
                    FadeTransition(
                      opacity: _taglineFade,
                      child: _buildTagline(),
                    ),
                  ],
                ),
              ),

              // ── Bottom: pulsing dots + label ──
              Positioned(
                bottom: 54,
                left: 0,
                right: 0,
                child: Column(
                  children: [
                    _buildLoadingDots(),
                    const SizedBox(height: 18),
                    Text(
                      'AI-POWERED CIVIC INTELLIGENCE',
                      style: TextStyle(
                        fontSize: 10,
                        color: AppTheme.onPrimary.withValues(alpha: 0.5),
                        letterSpacing: 3,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      ), // closes AnnotatedRegion
    );
  }

  /// Refined logo mark — a squircle (rounded square) with the primary gradient,
  /// a thin inner border for depth, the forum icon, and a small accent dot.
  Widget _buildLogoMark() {
    return Container(
      width: 94,
      height: 94,
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.45),
          width: 1,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Icon(
            Icons.forum_rounded,
            size: 42,
            color: AppTheme.onPrimary,
          ),
          // Small accent dot — the "location" identity of CHARCHA.
          Positioned(
            bottom: 20,
            right: 20,
            child: Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                color: AppTheme.accent,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// A thin accent line that grows outward — a crafted transition detail.
  Widget _buildAccentLine() {
    return AnimatedBuilder(
      animation: _masterController,
      builder: (context, _) {
        return Container(
          width: 42 * _lineGrow.value,
          height: 2,
          decoration: BoxDecoration(
            color: AppTheme.onPrimary.withValues(alpha: 0.28),
            borderRadius: BorderRadius.circular(2),
          ),
        );
      },
    );
  }

  /// Wordmark with generous letter spacing for a branded feel.
  Widget _buildWordmark() {
    return Text(
      AppConfig.appName,
      style: const TextStyle(
        fontSize: 36,
        fontWeight: FontWeight.w800,
        color: AppTheme.onPrimary,
        letterSpacing: 7,
      ),
    );
  }

  /// Tagline — clean text, no pill container.
  Widget _buildTagline() {
    return Text(
      AppConfig.tagline,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: AppTheme.onPrimary.withValues(alpha: 0.68),
        letterSpacing: 2.5,
      ),
    );
  }

  /// Three pulsing dots in a wave — replaces the generic spinner.
  Widget _buildLoadingDots() {
    return SizedBox(
      width: 46,
      height: 8,
      child: AnimatedBuilder(
        animation: _pulseController,
        builder: (context, _) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(3, (i) {
              final t = (_pulseController.value + i * 0.18) % 1.0;
              final pulse = math.sin(t * math.pi);
              return Opacity(
                opacity: 0.3 + 0.7 * pulse,
                child: Transform.scale(
                  scale: 0.6 + 0.4 * pulse,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: AppTheme.onPrimary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}

/// Paints a single soft radial glow centered on the screen — an intentional,
/// restrained backdrop detail that replaces scattered decorative circles.
class _GlowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide * 0.42;

    final paint = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 1.0,
        colors: [
          Colors.white.withValues(alpha: 0.14),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
