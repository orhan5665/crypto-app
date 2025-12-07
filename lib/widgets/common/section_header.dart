import 'package:flutter/material.dart';
import 'package:crypto_app/theme/app_colors.dart';
import 'package:crypto_app/theme/app_text_styles.dart';
import 'package:crypto_app/theme/app_spacing.dart';

/// Bölüm başlığı bileşeni
///
/// Kullanım:
/// ```dart
/// SectionHeader(
///   title: 'Performance Metrics',
///   subtitle: 'Last 30 days',
/// )
/// ```
class SectionHeader extends StatelessWidget {
  /// Başlık metni
  final String title;

  /// Alt başlık (opsiyonel)
  final String? subtitle;

  /// İkon (opsiyonel)
  final IconData? icon;

  /// Sağ tarafta action button (opsiyonel)
  final Widget? action;

  /// Divider göster (varsayılan: false)
  final bool showDivider;

  /// Padding (varsayılan: vertical medium)
  final EdgeInsets? padding;

  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.action,
    this.showDivider = false,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: padding ?? AppSpacing.verticalMD,
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 24,
                  color: AppColors.primary,
                ),
                SizedBox(width: AppSpacing.sm),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.h3.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (subtitle != null) ...[
                      SizedBox(height: AppSpacing.xxs),
                      Text(
                        subtitle!,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (action != null) action!,
            ],
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            color: AppColors.divider,
          ),
      ],
    );
  }
}

/// Collapsible section header (açılır/kapanır bölüm başlığı)
///
/// Kullanım:
/// ```dart
/// CollapsibleSectionHeader(
///   title: 'Advanced Settings',
///   isExpanded: _isExpanded,
///   onToggle: () => setState(() => _isExpanded = !_isExpanded),
///   child: Column(children: [...]),
/// )
/// ```
class CollapsibleSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final bool isExpanded;
  final VoidCallback onToggle;
  final Widget child;
  final EdgeInsets? padding;

  const CollapsibleSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    required this.isExpanded,
    required this.onToggle,
    required this.child,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onToggle,
          child: Padding(
            padding: padding ?? AppSpacing.verticalMD,
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 24,
                    color: AppColors.primary,
                  ),
                  SizedBox(width: AppSpacing.sm),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.h4.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (subtitle != null) ...[
                        SizedBox(height: AppSpacing.xxs),
                        Text(
                          subtitle!,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  isExpanded
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
        if (isExpanded) ...[
          Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.md),
            child: child,
          ),
        ],
      ],
    );
  }
}

/// Section header with badge (sayı göstergeli)
///
/// Kullanım:
/// ```dart
/// SectionHeaderWithBadge(
///   title: 'Active Strategies',
///   badgeCount: 5,
/// )
/// ```
class SectionHeaderWithBadge extends StatelessWidget {
  final String title;
  final int badgeCount;
  final IconData? icon;
  final Color? badgeColor;
  final Widget? action;

  const SectionHeaderWithBadge({
    super.key,
    required this.title,
    required this.badgeCount,
    this.icon,
    this.badgeColor,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveBadgeColor = badgeColor ?? AppColors.primary;

    return Padding(
      padding: AppSpacing.verticalMD,
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 24,
              color: AppColors.primary,
            ),
            SizedBox(width: AppSpacing.sm),
          ],
          Text(
            title,
            style: AppTextStyles.h3.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(width: AppSpacing.sm),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xxs,
            ),
            decoration: BoxDecoration(
              color: effectiveBadgeColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: effectiveBadgeColor.withValues(alpha: 0.4),
              ),
            ),
            child: Text(
              badgeCount.toString(),
              style: AppTextStyles.caption.copyWith(
                color: effectiveBadgeColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const Spacer(),
          if (action != null) action!,
        ],
      ),
    );
  }
}

/// Tab benzeri section header
///
/// Kullanım:
/// ```dart
/// TabSectionHeader(
///   tabs: ['All', 'Active', 'Inactive'],
///   selectedIndex: _selectedTab,
///   onTabSelected: (index) => setState(() => _selectedTab = index),
/// )
/// ```
class TabSectionHeader extends StatelessWidget {
  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final EdgeInsets? padding;

  const TabSectionHeader({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onTabSelected,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? AppSpacing.verticalMD,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: tabs.asMap().entries.map((entry) {
            final index = entry.key;
            final tab = entry.value;
            final isSelected = index == selectedIndex;

            return Padding(
              padding: EdgeInsets.only(right: AppSpacing.sm),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => onTabSelected(index),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary.withValues(alpha: 0.2)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.border,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Text(
                      tab,
                      style: AppTextStyles.button.copyWith(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
