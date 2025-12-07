import 'package:flutter/material.dart';

/// Uygulama genelinde kullanılacak spacing (boşluk) değerleri
///
/// 8px bazlı spacing scale sistemi kullanılmaktadır.
///
/// Kullanım:
/// ```dart
/// Padding(padding: EdgeInsets.all(AppSpacing.md))
/// SizedBox(height: AppSpacing.lg)
/// margin: EdgeInsets.symmetric(horizontal: AppSpacing.sm)
/// ```
class AppSpacing {
  // Spacing values (8px scale)
  static const double xxs = 2.0; // Çok ince ayırıcılar için
  static const double xs = 4.0; // Minimum spacing
  static const double sm = 8.0; // Küçük spacing
  static const double md = 16.0; // Default spacing (en çok kullanılan)
  static const double lg = 24.0; // Büyük spacing
  static const double xl = 32.0; // Çok büyük spacing
  static const double xxl = 48.0; // Ekstra büyük spacing (section arası)
  static const double xxxl = 64.0; // Maksimum spacing

  // Özel durum spacings
  static const double cardPadding = 16.0; // Card içi padding
  static const double screenPadding = 16.0; // Ekran kenar boşluğu
  static const double sectionSpacing = 24.0; // Bölümler arası boşluk
  static const double itemSpacing = 8.0; // Liste itemları arası
  static const double iconTextSpacing = 8.0; // Icon-Text arası

  // EdgeInsets shortcuts (sık kullanılan kombinasyonlar)
  static const EdgeInsets paddingXS = EdgeInsets.all(xs);
  static const EdgeInsets paddingSM = EdgeInsets.all(sm);
  static const EdgeInsets paddingMD = EdgeInsets.all(md);
  static const EdgeInsets paddingLG = EdgeInsets.all(lg);
  static const EdgeInsets paddingXL = EdgeInsets.all(xl);

  static const EdgeInsets horizontalMD = EdgeInsets.symmetric(horizontal: md);
  static const EdgeInsets verticalMD = EdgeInsets.symmetric(vertical: md);

  static const EdgeInsets horizontalSM = EdgeInsets.symmetric(horizontal: sm);
  static const EdgeInsets verticalSM = EdgeInsets.symmetric(vertical: sm);

  // Screen padding (ekran kenarları için)
  static const EdgeInsets screen = EdgeInsets.all(screenPadding);
  static const EdgeInsets screenHorizontal =
      EdgeInsets.symmetric(horizontal: screenPadding);
  static const EdgeInsets screenVertical =
      EdgeInsets.symmetric(vertical: screenPadding);

  // Card padding
  static const EdgeInsets card = EdgeInsets.all(cardPadding);

  // List item padding
  static const EdgeInsets listItem = EdgeInsets.symmetric(
    horizontal: md,
    vertical: sm,
  );

  // Button padding
  static const EdgeInsets button = EdgeInsets.symmetric(
    horizontal: md,
    vertical: sm,
  );

  AppSpacing._(); // Private constructor
}
