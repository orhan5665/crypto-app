import 'package:flutter/material.dart';
import 'package:crypto_app/theme/app_colors.dart';
import 'package:crypto_app/theme/app_text_styles.dart';

/// Modern gradient app title widget with logo icon
///
/// Features:
/// - Gradient text effect (Primary Blue → Info Cyan)
/// - Logo icon with gradient background
/// - Responsive sizing
/// - Premium look with letter spacing
class GradientAppTitle extends StatelessWidget {
  final String title;
  final double? fontSize;
  final IconData? icon;

  const GradientAppTitle({
    super.key,
    this.title = 'CryptoStrategy',
    this.fontSize,
    this.icon = Icons.trending_up,
  });

  @override
  Widget build(BuildContext context) {
    // Responsive font size based on screen width
    final screenWidth = MediaQuery.of(context).size.width;
    final responsiveFontSize = fontSize ?? (screenWidth < 600 ? 18.0 : 22.0);
    final iconSize = screenWidth < 600 ? 22.0 : 26.0;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Logo Icon with Gradient Background
        if (icon != null) ...[
          Container(
            padding: EdgeInsets.all(screenWidth < 600 ? 6 : 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primary,
                  AppColors.info,
                ],
              ),
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              icon,
              size: iconSize,
              color: Colors.white,
            ),
          ),
          SizedBox(width: screenWidth < 600 ? 10 : 12),
        ],

        // Gradient Text
        ShaderMask(
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.primary,
              AppColors.info,
            ],
          ).createShader(bounds),
          child: Text(
            title,
            style: AppTextStyles.h2.copyWith(
              fontSize: responsiveFontSize,
              color: Colors.white,
              letterSpacing: 0.5,
              fontWeight: FontWeight.w700,
              shadows: [
                Shadow(
                  color: AppColors.primary.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
