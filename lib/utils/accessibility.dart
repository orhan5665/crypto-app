import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

/// Accessibility Constants ve Utilities
///
/// Bu dosya uygulama genelinde accessibility standartlarını sağlar.
/// Web Content Accessibility Guidelines (WCAG) 2.1 standartlarına uygundur.
class AppAccessibility {
  // ============================================
  // TOUCH TARGET SIZES (WCAG 2.1 - 2.5.5)
  // ============================================

  /// Minimum touch target boyutu (48x48 dp)
  /// WCAG 2.1 AA standardı
  static const double minTouchTarget = 48.0;

  /// Önerilen touch target boyutu (56x56 dp)
  /// Material Design standardı
  static const double recommendedTouchTarget = 56.0;

  /// Küçük touch target boyutu (44x44 dp)
  /// iOS Human Interface Guidelines
  static const double minTouchTargetIOS = 44.0;

  // ============================================
  // SEMANTIC LABELS
  // ============================================

  /// Semantic label helper
  ///
  /// Widget'ları screen reader uyumlu hale getirir.
  /// ```dart
  /// AppAccessibility.semanticButton(
  ///   label: 'Run backtest',
  ///   hint: 'Runs strategy backtest with current parameters',
  ///   child: ElevatedButton(...),
  /// )
  /// ```
  static Widget semanticButton({
    required String label,
    String? hint,
    required Widget child,
    bool excludeSemantics = false,
  }) {
    return Semantics(
      label: label,
      hint: hint,
      button: true,
      enabled: true,
      excludeSemantics: excludeSemantics,
      child: child,
    );
  }

  /// Semantic label for interactive elements
  static Widget semanticInteractive({
    required String label,
    String? hint,
    String? value,
    required Widget child,
    bool excludeSemantics = false,
  }) {
    return Semantics(
      label: label,
      hint: hint,
      value: value,
      enabled: true,
      excludeSemantics: excludeSemantics,
      child: child,
    );
  }

  /// Semantic label for read-only text
  static Widget semanticText({
    required String label,
    String? value,
    required Widget child,
  }) {
    return Semantics(
      label: label,
      value: value,
      readOnly: true,
      child: child,
    );
  }

  /// Semantic label for images
  static Widget semanticImage({
    required String label,
    required Widget child,
  }) {
    return Semantics(
      label: label,
      image: true,
      child: child,
    );
  }

  // ============================================
  // TOUCH TARGET HELPERS
  // ============================================

  /// Minimum touch target wrapper
  ///
  /// Widget'ı minimum 48x48 boyutunda yapar.
  /// ```dart
  /// AppAccessibility.minTouchTargetWrapper(
  ///   child: Icon(Icons.close, size: 20),
  /// )
  /// ```
  static Widget minTouchTargetWrapper({
    required Widget child,
    double? customSize,
  }) {
    final size = customSize ?? minTouchTarget;
    return SizedBox(
      width: size,
      height: size,
      child: Center(child: child),
    );
  }

  // ============================================
  // FOCUS HELPERS
  // ============================================

  /// Focus node helper
  ///
  /// Keyboard navigation için focus node oluşturur.
  static FocusNode createFocusNode({
    String? debugLabel,
    bool skipTraversal = false,
  }) {
    return FocusNode(
      debugLabel: debugLabel,
      skipTraversal: skipTraversal,
    );
  }

  // ============================================
  // CONTRAST HELPERS
  // ============================================

  /// Contrast ratio hesaplama (WCAG 2.1)
  ///
  /// Minimum contrast ratios:
  /// - Normal text: 4.5:1 (AA), 7:1 (AAA)
  /// - Large text: 3:1 (AA), 4.5:1 (AAA)
  static double calculateContrastRatio(Color color1, Color color2) {
    final l1 = _relativeLuminance(color1);
    final l2 = _relativeLuminance(color2);

    final lighter = l1 > l2 ? l1 : l2;
    final darker = l1 > l2 ? l2 : l1;

    return (lighter + 0.05) / (darker + 0.05);
  }

  /// Relative luminance hesaplama
  static double _relativeLuminance(Color color) {
    final r = _linearize((color.r * 255.0).round().clamp(0, 255) / 255);
    final g = _linearize((color.g * 255.0).round().clamp(0, 255) / 255);
    final b = _linearize((color.b * 255.0).round().clamp(0, 255) / 255);

    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  }

  /// RGB değerini linearize et
  static double _linearize(double value) {
    if (value <= 0.03928) {
      return value / 12.92;
    }
    return math.pow((value + 0.055) / 1.055, 2.4).toDouble();
  }

  /// Contrast yeterli mi kontrolü (WCAG AA)
  static bool hasGoodContrast(Color foreground, Color background,
      {bool isLargeText = false}) {
    final ratio = calculateContrastRatio(foreground, background);
    final minRatio = isLargeText ? 3.0 : 4.5;
    return ratio >= minRatio;
  }

  // ============================================
  // ANNOUNCEMENTS
  // ============================================

  /// Screen reader announcement
  ///
  /// Ekran okuyucular için mesaj gönderir.
  /// ```dart
  /// AppAccessibility.announce(
  ///   context,
  ///   'Backtest completed successfully',
  /// );
  /// ```
  static void announce(BuildContext context, String message) {
    SemanticsService.announce(message, TextDirection.ltr);
  }

  /// Live region announcement (assertive)
  ///
  /// Önemli güncellemeler için kullanılır.
  static void announceAssertive(BuildContext context, String message) {
    SemanticsService.announce(
      message,
      TextDirection.ltr,
      // Assertiveness is handled by the platform
    );
  }
}

/// Accessibility-aware IconButton
///
/// Minimum 48x48 boyutunda IconButton.
/// ```dart
/// AccessibleIconButton(
///   icon: Icons.settings,
///   label: 'Settings',
///   onPressed: () => ...,
/// )
/// ```
class AccessibleIconButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? hint;
  final VoidCallback? onPressed;
  final Color? color;
  final double iconSize;

  const AccessibleIconButton({
    super.key,
    required this.icon,
    required this.label,
    this.hint,
    this.onPressed,
    this.color,
    this.iconSize = 24.0,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      hint: hint,
      button: true,
      enabled: onPressed != null,
      child: SizedBox(
        width: AppAccessibility.minTouchTarget,
        height: AppAccessibility.minTouchTarget,
        child: IconButton(
          icon: Icon(icon, size: iconSize),
          onPressed: onPressed,
          color: color,
          padding: EdgeInsets.zero,
        ),
      ),
    );
  }
}

/// Accessibility-aware TextButton
///
/// Minimum touch target boyutunda TextButton.
class AccessibleTextButton extends StatelessWidget {
  final String text;
  final String? semanticLabel;
  final String? hint;
  final VoidCallback? onPressed;
  final TextStyle? style;

  const AccessibleTextButton({
    super.key,
    required this.text,
    this.semanticLabel,
    this.hint,
    this.onPressed,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel ?? text,
      hint: hint,
      button: true,
      enabled: onPressed != null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppAccessibility.minTouchTarget,
          minHeight: AppAccessibility.minTouchTarget,
        ),
        child: TextButton(
          onPressed: onPressed,
          child: Text(text, style: style),
        ),
      ),
    );
  }
}
