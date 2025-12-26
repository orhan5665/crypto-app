import 'package:flutter/material.dart';

/// Uygulama genelinde kullanılacak renk paleti
///
/// Kullanım:
/// ```dart
/// Container(color: AppColors.surface)
/// Text('Başlık', style: TextStyle(color: AppColors.textPrimary))
/// ```
class AppColors {
  // Arka planlar
  static const Color surface = Color(0xFF1e222d);
  static const Color background = Color(0xFF131722);
  static const Color backgroundElevated = Color(0xFF252b3b);

  // Primary renk (Mavi tonları)
  static const Color primary = Color(0xFF2962FF);
  static const Color primaryLight = Color(0xFF768FFF);
  static const Color primaryDark = Color(0xFF0039CB);

  // Semantic renkler (Anlamsal)
  static const Color success = Color(0xFF26A69A);
  static const Color successLight = Color(0xFF64D8CB);
  static const Color error = Color(0xFFEF5350);
  static const Color errorLight = Color(0xFFFF867C);
  static const Color warning = Color(0xFFFFB74D);
  static const Color warningLight = Color(0xFFFFE97D);
  static const Color info = Color(0xFF29B6F6);

  // Text renkler (Opacity bazlı)
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xB3FFFFFF); // 70% opacity
  static const Color textSecondaryBright = Color(0xCCFFFFFF); // 80% opacity (for better readability)
  static const Color textHint = Color(0x80FFFFFF); // 50% opacity
  static const Color textDisabled = Color(0x61FFFFFF); // 38% opacity

  // Divider ve border renkler
  static const Color divider = Color(0x1FFFFFFF); // 12% opacity
  static const Color border = Color(0x3DFFFFFF); // 24% opacity

  // Chart özel renkleri
  static const Color chartGreen = Color(0xFF26A69A); // Bullish
  static const Color chartRed = Color(0xFFEF5350); // Bearish
  static const Color chartVolume = Color(0x4D2962FF); // Volume bars

  // Overlay renkler
  static const Color overlay = Color(0x40000000); // Modal backdrop
  static const Color scrim = Color(0x80000000); // Scrim overlay

  // Özel durum renkleri
  static const Color buy = Color(0xFF26A69A);
  static const Color sell = Color(0xFFEF5350);

  AppColors._(); // Private constructor - instantiation engellenir
}
