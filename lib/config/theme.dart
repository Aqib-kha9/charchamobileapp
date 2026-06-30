import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// CHARCHA Premium Design System
/// Defines colors, typography, gradients, shadows, and component themes.
class AppTheme {
  AppTheme._();

  // =====================
  // Brand Colors
  // =====================

  /// Primary brand color - ice blue
  static const Color primary = Color(0xFFD4F1F4);

  /// Primary light variant
  static const Color primaryLight = Color(0xFFE8F9FB);

  /// Primary dark variant
  static const Color primaryDark = Color(0xFFA8DDE3);

  /// Foreground color on primary (dark text for light primary)
  static const Color onPrimary = Color(0xFF0D3B45);

  /// Accent / secondary color - saffron (Indian civic identity)
  static const Color accent = Color(0xFFFF9933);

  /// Accent light
  static const Color accentLight = Color(0xFFFFB74D);

  /// Success / resolved status
  static const Color success = Color(0xFF2E7D32);

  /// Success light
  static const Color successLight = Color(0xFF66BB6A);

  /// Warning / in-progress status
  static const Color warning = Color(0xFFF9A825);

  /// Danger / critical status
  static const Color danger = Color(0xFFC62828);

  /// Info
  static const Color info = Color(0xFF0288D1);

  // =====================
  // Neutral Colors
  // =====================

  /// Background
  static const Color background = Color(0xFFF5F7FA);

  /// Surface
  static const Color surface = Colors.white;

  /// Surface variant
  static const Color surfaceVariant = Color(0xFFF1F3F6);

  /// Text primary
  static const Color textPrimary = Color(0xFF1A1A2E);

  /// Text secondary
  static const Color textSecondary = Color(0xFF6B7280);

  /// Text hint
  static const Color textHint = Color(0xFF9CA3AF);

  /// Divider
  static const Color divider = Color(0xFFE5E7EB);

  /// Border
  static const Color border = Color(0xFFE0E0E0);

  // =====================
  // Semantic Aliases
  // =====================

  /// Alias for [danger] — used by form error states and snackbars.
  static const Color error = danger;

  /// Alias for [accent] — the secondary brand color.
  static const Color secondary = accent;

  // =====================
  // Gradients
  // =====================

  /// Primary gradient (ice blue)
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFA8DDE3), Color(0xFFD4F1F4)],
  );

  /// Accent gradient (saffron)
  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF9933), Color(0xFFFFB74D)],
  );

  /// Hero gradient (ice blue, deep to light)
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6FBFC9), Color(0xFFA8DDE3), Color(0xFFD4F1F4)],
  );

  /// Success gradient
  static const LinearGradient successGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2E7D32), Color(0xFF66BB6A)],
  );

  /// Danger gradient
  static const LinearGradient dangerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFC62828), Color(0xFFEF5350)],
  );

  // =====================
  // Shadows
  // =====================

  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.06),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ];

  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ];

  // =====================
  // System UI Overlay
  // =====================

  /// Status bar style for light backgrounds — dark icons.
  static const SystemUiOverlayStyle darkStatusBar = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
  );

  /// Status bar style for dark backgrounds — light icons.
  static const SystemUiOverlayStyle lightStatusBar = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
  );

  static List<BoxShadow> get elevatedShadow => [
        BoxShadow(
          color: primary.withValues(alpha: 0.25),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ];

  // =====================
  // Status & Severity Colors
  // =====================

  /// Returns a color for a given issue status
  static Color statusColor(String status) {
    switch (status) {
      case 'Reported':
        return const Color(0xFF757575);
      case 'Verified':
        return const Color(0xFF1976D2);
      case 'Assigned':
        return const Color(0xFF7B1FA2);
      case 'In Progress':
        return warning;
      case 'Resolved':
        return success;
      default:
        return textSecondary;
    }
  }

  /// Returns a background color (light) for a given issue status
  static Color statusBgColor(String status) {
    switch (status) {
      case 'Reported':
        return const Color(0xFFECEFF1);
      case 'Verified':
        return const Color(0xFFE3F2FD);
      case 'Assigned':
        return const Color(0xFFF3E5F5);
      case 'In Progress':
        return const Color(0xFFFFF8E1);
      case 'Resolved':
        return const Color(0xFFE8F5E9);
      default:
        return surfaceVariant;
    }
  }

  /// Returns a color for a given severity level
  static Color severityColor(String severity) {
    switch (severity) {
      case 'Low':
        return const Color(0xFF66BB6A);
      case 'Medium':
        return const Color(0xFFFFA726);
      case 'High':
        return const Color(0xFFEF5350);
      case 'Critical':
        return const Color(0xFFC62828);
      default:
        return textSecondary;
    }
  }

  /// Returns a background color for a given severity level
  static Color severityBgColor(String severity) {
    switch (severity) {
      case 'Low':
        return const Color(0xFFE8F5E9);
      case 'Medium':
        return const Color(0xFFFFF3E0);
      case 'High':
        return const Color(0xFFFFEBEE);
      case 'Critical':
        return const Color(0xFFFFCDD2);
      default:
        return surfaceVariant;
    }
  }

  /// Returns an icon for a given issue category
  static IconData categoryIcon(String category) {
    switch (category) {
      case 'Pothole':
        return Icons.broken_image_outlined;
      case 'Garbage':
        return Icons.delete_outline;
      case 'Water Leakage':
        return Icons.water_drop_outlined;
      case 'Broken Streetlight':
        return Icons.lightbulb_outline;
      case 'Public Infrastructure Damage':
        return Icons.construction_outlined;
      default:
        return Icons.report_problem_outlined;
    }
  }

  /// Returns a color for a given issue category
  static Color categoryColor(String category) {
    switch (category) {
      case 'Pothole':
        return const Color(0xFF795548);
      case 'Garbage':
        return const Color(0xFF4CAF50);
      case 'Water Leakage':
        return const Color(0xFF2196F3);
      case 'Broken Streetlight':
        return const Color(0xFFFFC107);
      case 'Public Infrastructure Damage':
        return const Color(0xFF607D8B);
      default:
        return primary;
    }
  }

  // =====================
  // Phase 2: Priority Score Colors
  // =====================

  /// Returns a color for a given priority label (Critical/High/Medium/Low).
  static Color priorityColor(String label) {
    switch (label) {
      case 'Critical':
        return const Color(0xFFC62828);
      case 'High':
        return const Color(0xFFEF6C00);
      case 'Medium':
        return const Color(0xFFF9A825);
      case 'Low':
        return const Color(0xFF66BB6A);
      default:
        return textSecondary;
    }
  }

  /// Returns a background color (light) for a given priority label.
  static Color priorityBgColor(String label) {
    switch (label) {
      case 'Critical':
        return const Color(0xFFFFCDD2);
      case 'High':
        return const Color(0xFFFFE0B2);
      case 'Medium':
        return const Color(0xFFFFF8E1);
      case 'Low':
        return const Color(0xFFE8F5E9);
      default:
        return surfaceVariant;
    }
  }

  /// Returns a color for a heatmap zone status (red/yellow/green).
  static Color heatmapColor(String status) {
    switch (status) {
      case 'green':
        return const Color(0xFF43A047);
      case 'yellow':
        return const Color(0xFFFBC02D);
      case 'red':
        return const Color(0xFFE53935);
      default:
        return textSecondary;
    }
  }

  /// Returns a background color (light) for a heatmap zone status.
  static Color heatmapBgColor(String status) {
    switch (status) {
      case 'green':
        return const Color(0xFFE8F5E9);
      case 'yellow':
        return const Color(0xFFFFF9C4);
      case 'red':
        return const Color(0xFFFFEBEE);
      default:
        return surfaceVariant;
    }
  }

  // =====================
  // Light Theme
  // =====================
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: primary,
      scaffoldBackgroundColor: background,
      colorScheme: const ColorScheme.light(
        primary: primary,
        secondary: accent,
        surface: surface,
        error: danger,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: textPrimary,
        systemOverlayStyle: darkStatusBar,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          side: const BorderSide(color: primary, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: textPrimary,
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceVariant,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primaryDark, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: danger, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: danger, width: 2),
        ),
        hintStyle: const TextStyle(color: textHint),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: surface,
        shadowColor: Colors.black.withValues(alpha: 0.06),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: primary,
        unselectedItemColor: Color(0xFF9E9E9E),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        unselectedLabelStyle: TextStyle(fontSize: 12),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceVariant,
        selectedColor: primary.withValues(alpha: 0.1),
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: divider,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
