import 'package:flutter/material.dart';
import 'package:crypto_app/theme/app_colors.dart';
import 'package:crypto_app/theme/app_text_styles.dart';
import 'package:crypto_app/theme/app_spacing.dart';

/// İstatistik satırı bileşeni (label: value formatında)
///
/// Kullanım:
/// ```dart
/// StatRow(
///   label: 'Total Trades',
///   value: '42',
/// )
/// ```
class StatRow extends StatelessWidget {
  /// Sol taraftaki etiket
  final String label;

  /// Sağ taraftaki değer
  final String value;

  /// Değer rengi (opsiyonel)
  final Color? valueColor;

  /// İkon (opsiyonel)
  final IconData? icon;

  /// İkon rengi (opsiyonel)
  final Color? iconColor;

  /// Tıklama eventi (opsiyonel)
  final VoidCallback? onTap;

  /// Divider göster (varsayılan: true)
  final bool showDivider;

  const StatRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
    this.icon,
    this.iconColor,
    this.onTap,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveValueColor = valueColor ?? AppColors.textPrimary;
    final effectiveIconColor = iconColor ?? AppColors.textSecondary;

    final content = Padding(
      padding: AppSpacing.verticalSM,
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 20,
              color: effectiveIconColor,
            ),
            SizedBox(width: AppSpacing.sm),
          ],
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.body1.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Text(
            value,
            style: AppTextStyles.body1.copyWith(
              color: effectiveValueColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (onTap != null) ...[
            SizedBox(width: AppSpacing.xs),
            Icon(
              Icons.chevron_right,
              size: 16,
              color: AppColors.textHint,
            ),
          ],
        ],
      ),
    );

    return Column(
      children: [
        if (onTap != null)
          InkWell(
            onTap: onTap,
            child: content,
          )
        else
          content,
        if (showDivider)
          Divider(
            height: 1,
            color: AppColors.divider,
          ),
      ],
    );
  }
}

/// İstatistik satırlarını grup halinde gösterir
///
/// Kullanım:
/// ```dart
/// StatGroup(
///   title: 'Performance Metrics',
///   stats: [
///     StatRowData('Win Rate', '67.5%', color: AppColors.success),
///     StatRowData('Total Trades', '42'),
///     StatRowData('Avg Profit', '\$12.34', color: AppColors.success),
///   ],
/// )
/// ```
class StatGroup extends StatelessWidget {
  /// Grup başlığı (opsiyonel)
  final String? title;

  /// İstatistik satırları
  final List<StatRowData> stats;

  /// Kart içine al (varsayılan: true)
  final bool wrapped;

  const StatGroup({
    super.key,
    this.title,
    required this.stats,
    this.wrapped = true,
  });

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null) ...[
          Text(
            title!,
            style: AppTextStyles.h4.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: AppSpacing.sm),
        ],
        ...stats.asMap().entries.map((entry) {
          final index = entry.key;
          final stat = entry.value;
          return StatRow(
            label: stat.label,
            value: stat.value,
            valueColor: stat.valueColor,
            icon: stat.icon,
            iconColor: stat.iconColor,
            onTap: stat.onTap,
            showDivider: index < stats.length - 1,
          );
        }),
      ],
    );

    if (wrapped) {
      return Card(
        child: Padding(
          padding: AppSpacing.paddingMD,
          child: content,
        ),
      );
    }

    return content;
  }
}

/// İstatistik satırı için data class
class StatRowData {
  final String label;
  final String value;
  final Color? valueColor;
  final IconData? icon;
  final Color? iconColor;
  final VoidCallback? onTap;

  const StatRowData(
    this.label,
    this.value, {
    this.valueColor,
    this.icon,
    this.iconColor,
    this.onTap,
  });
}

/// Highlight edilmiş istatistik satırı (önemli metrikler için)
///
/// Kullanım:
/// ```dart
/// HighlightStatRow(
///   label: 'Net Profit',
///   value: '+\$1,234.56',
///   color: AppColors.success,
///   icon: Icons.trending_up,
/// )
/// ```
class HighlightStatRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  final VoidCallback? onTap;

  const HighlightStatRow({
    super.key,
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: AppSpacing.paddingMD,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: color.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: color,
                size: 24,
              ),
              SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    SizedBox(height: AppSpacing.xxs),
                    Text(
                      value,
                      style: AppTextStyles.h3.copyWith(
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null)
                Icon(
                  Icons.chevron_right,
                  color: AppColors.textHint,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Key-value pair gösterimi (inline)
///
/// Kullanım:
/// ```dart
/// KeyValuePair(
///   keyText: 'Status:',
///   valueText: 'Active',
///   valueColor: AppColors.success,
/// )
/// ```
class KeyValuePair extends StatelessWidget {
  final String keyText;
  final String valueText;
  final Color? valueColor;
  final bool inline;

  const KeyValuePair({
    super.key,
    required this.keyText,
    required this.valueText,
    this.valueColor,
    this.inline = true,
  });

  @override
  Widget build(BuildContext context) {
    if (inline) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            keyText,
            style: AppTextStyles.body2.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          SizedBox(width: AppSpacing.xs),
          Text(
            valueText,
            style: AppTextStyles.body2.copyWith(
              color: valueColor ?? AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          keyText,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        SizedBox(height: AppSpacing.xxs),
        Text(
          valueText,
          style: AppTextStyles.body1.copyWith(
            color: valueColor ?? AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
