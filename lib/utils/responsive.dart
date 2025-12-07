import 'package:flutter/material.dart';

/// Responsive Design Breakpoints
///
/// Bu sınıf uygulama genelinde tutarlı breakpoint'ler sağlar.
/// Kullanım:
/// - Mobile: < 600px (telefon)
/// - Tablet: 600-900px
/// - Desktop: > 900px
class AppBreakpoints {
  /// Mobile cihazlar için maksimum genişlik
  static const double mobile = 600.0;

  /// Tablet cihazlar için maksimum genişlik
  static const double tablet = 900.0;

  /// Desktop için minimum genişlik
  static const double desktop = 1200.0;
}

/// Responsive Layout Helper Extension
///
/// BuildContext üzerinde responsive helper metodları sağlar.
/// Kullanım:
/// ```dart
/// if (context.isMobile) {
///   return MobileLayout();
/// } else {
///   return DesktopLayout();
/// }
/// ```
extension ResponsiveContext on BuildContext {
  /// Ekran genişliğini döndürür
  double get width => MediaQuery.of(this).size.width;

  /// Ekran yüksekliğini döndürür
  double get height => MediaQuery.of(this).size.height;

  /// Mobile cihaz kontrolü (< 600px)
  bool get isMobile => width < AppBreakpoints.mobile;

  /// Tablet cihaz kontrolü (600-900px)
  bool get isTablet =>
      width >= AppBreakpoints.mobile && width < AppBreakpoints.tablet;

  /// Desktop cihaz kontrolü (> 900px)
  bool get isDesktop => width >= AppBreakpoints.tablet;

  /// Large desktop kontrolü (> 1200px)
  bool get isLargeDesktop => width >= AppBreakpoints.desktop;

  /// Responsive değer seçici
  ///
  /// Ekran boyutuna göre farklı değerler döndürür.
  /// ```dart
  /// final fontSize = context.responsive(
  ///   mobile: 12.0,
  ///   tablet: 14.0,
  ///   desktop: 16.0,
  /// );
  /// ```
  T responsive<T>({
    required T mobile,
    T? tablet,
    T? desktop,
  }) {
    if (isDesktop && desktop != null) return desktop;
    if (isTablet && tablet != null) return tablet;
    return mobile;
  }

  /// Responsive padding değeri
  ///
  /// Ekran boyutuna göre otomatik padding değeri döndürür.
  double get responsivePadding {
    if (isLargeDesktop) return 24.0;
    if (isDesktop) return 20.0;
    if (isTablet) return 16.0;
    return 12.0;
  }

  /// Responsive font ölçek faktörü
  ///
  /// Metin boyutlarını ekran boyutuna göre ölçeklendirir.
  double get fontScale {
    if (isLargeDesktop) return 1.2;
    if (isDesktop) return 1.1;
    if (isTablet) return 1.05;
    return 1.0;
  }
}

/// Responsive Layout Builder Widget
///
/// Ekran boyutuna göre farklı layout'lar döndürür.
/// Kullanım:
/// ```dart
/// ResponsiveLayout(
///   mobile: MobileLayout(),
///   tablet: TabletLayout(),
///   desktop: DesktopLayout(),
/// )
/// ```
class ResponsiveLayout extends StatelessWidget {
  final Widget mobile;
  final Widget? tablet;
  final Widget? desktop;

  const ResponsiveLayout({
    super.key,
    required this.mobile,
    this.tablet,
    this.desktop,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Desktop layout
        if (constraints.maxWidth >= AppBreakpoints.tablet && desktop != null) {
          return desktop!;
        }

        // Tablet layout
        if (constraints.maxWidth >= AppBreakpoints.mobile && tablet != null) {
          return tablet!;
        }

        // Mobile layout (default)
        return mobile;
      },
    );
  }
}

/// Responsive Grid Helper
///
/// Ekran boyutuna göre dinamik grid column sayısı döndürür.
class ResponsiveGrid {
  /// Ekran boyutuna göre grid column sayısı
  static int crossAxisCount(BuildContext context, {
    int mobile = 2,
    int tablet = 3,
    int desktop = 4,
  }) {
    if (context.isDesktop) return desktop;
    if (context.isTablet) return tablet;
    return mobile;
  }

  /// Ekran boyutuna göre grid aspect ratio
  static double childAspectRatio(BuildContext context, {
    double mobile = 1.0,
    double tablet = 1.2,
    double desktop = 1.5,
  }) {
    if (context.isDesktop) return desktop;
    if (context.isTablet) return tablet;
    return mobile;
  }
}

/// Responsive Spacing Helper
///
/// Ekran boyutuna göre dinamik spacing değerleri.
class ResponsiveSpacing {
  /// Horizontal padding
  static double horizontalPadding(BuildContext context) {
    if (context.isLargeDesktop) return 32.0;
    if (context.isDesktop) return 24.0;
    if (context.isTablet) return 20.0;
    return 16.0;
  }

  /// Vertical padding
  static double verticalPadding(BuildContext context) {
    if (context.isLargeDesktop) return 24.0;
    if (context.isDesktop) return 20.0;
    if (context.isTablet) return 16.0;
    return 12.0;
  }

  /// Card padding
  static double cardPadding(BuildContext context) {
    if (context.isDesktop) return 20.0;
    if (context.isTablet) return 16.0;
    return 12.0;
  }

  /// Spacing between sections
  static double sectionSpacing(BuildContext context) {
    if (context.isDesktop) return 32.0;
    if (context.isTablet) return 24.0;
    return 16.0;
  }
}
