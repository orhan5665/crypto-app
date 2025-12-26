import 'package:flutter/material.dart';
import 'package:crypto_app/theme/app_colors.dart';
import 'package:crypto_app/theme/app_text_styles.dart';

/// Modern pill/capsule style TabBar with smooth animations
///
/// Features:
/// - Rounded pill-shaped tabs
/// - Gradient background for active tab
/// - Smooth transition animations
/// - Hover effects
/// - Responsive design
class ModernPillTabBar extends StatelessWidget implements PreferredSizeWidget {
  final TabController controller;
  final List<Tab> tabs;
  final double height;
  final EdgeInsets? margin;
  final EdgeInsets? padding;

  const ModernPillTabBar({
    super.key,
    required this.controller,
    required this.tabs,
    this.height = 59,
    this.margin,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 600;

    final topMargin = isCompact ? 6.0 : 8.0;
    final bottomMargin = isCompact ? 10.0 : 12.0; // Extra space for separation
    final horizontalMargin = isCompact ? 12.0 : 16.0;

    final defaultMargin = EdgeInsets.only(
      left: horizontalMargin,
      right: horizontalMargin,
      top: topMargin,
      bottom: bottomMargin,
    );

    final defaultPadding = EdgeInsets.all(isCompact ? 5 : 6);

    return Container(
      height: height,
      margin: margin ?? defaultMargin,
      padding: padding ?? defaultPadding,
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(isCompact ? 10 : 12),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.1),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Theme(
        data: ThemeData(
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
        ),
        child: TabBar(
          controller: controller,
          indicator: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.primary, AppColors.info],
            ),
            borderRadius: BorderRadius.circular(isCompact ? 8 : 10),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          labelColor: Colors.white,
          unselectedLabelColor: AppColors.textSecondaryBright,
          labelStyle: AppTextStyles.button.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: isCompact ? 12 : 14,
          ),
          unselectedLabelStyle: AppTextStyles.button.copyWith(
            fontWeight: FontWeight.w500,
            fontSize: isCompact ? 12 : 14,
          ),
          tabs: tabs,
        ),
      ),
    );
  }

  @override
  Size get preferredSize {
    // Dynamic calculation based on height parameter
    // height + top margin (8) + bottom margin (12) = height + 20
    return Size.fromHeight(height + 20);
  }
}

/// Individual pill tab with hover effect
class PillTab extends StatefulWidget {
  final IconData icon;
  final String label;
  final double? iconSize;

  const PillTab({
    super.key,
    required this.icon,
    required this.label,
    this.iconSize,
  });

  @override
  State<PillTab> createState() => _PillTabState();
}

class _PillTabState extends State<PillTab> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 600;
    final iconSize = widget.iconSize ?? (isCompact ? 18.0 : 20.0);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        scale: _isHovered ? 1.02 : 1.0,
        child: Tab(
          icon: Icon(widget.icon, size: iconSize),
          text: widget.label,
        ),
      ),
    );
  }
}
