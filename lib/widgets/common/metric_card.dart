import 'package:flutter/material.dart';
import 'package:crypto_app/theme/app_colors.dart';
import 'package:crypto_app/theme/app_text_styles.dart';
import 'package:crypto_app/theme/app_spacing.dart';

/// Metric değerlerini görsel olarak göstermek için kullanılan kart bileşeni
///
/// Kullanım:
/// ```dart
/// MetricCard(
///   label: 'Win Rate',
///   value: '67.5%',
///   icon: Icons.check_circle,
///   color: AppColors.success,
/// )
/// ```
class MetricCard extends StatelessWidget {
  /// Metric etiketi (örn: "Win Rate", "Sharpe Ratio")
  final String label;

  /// Metric değeri (örn: "67.5%", "2.34")
  final String value;

  /// İkon (opsiyonel)
  final IconData? icon;

  /// Renk (opsiyonel, varsayılan: primary)
  final Color? color;

  /// Kart boyutu (compact veya normal)
  final bool compact;

  /// Trend göstergesi (opsiyonel: artış/azalış oku)
  final TrendIndicator? trend;

  const MetricCard({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.color,
    this.compact = false,
    this.trend,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? AppColors.primary;

    return Container(
      padding: compact ? AppSpacing.paddingSM : AppSpacing.paddingMD,
      decoration: BoxDecoration(
        color: effectiveColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: effectiveColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Icon (eğer varsa)
          if (icon != null) ...[
            Icon(
              icon,
              size: compact ? 16 : 20,
              color: effectiveColor,
            ),
            SizedBox(height: compact ? AppSpacing.xxs : AppSpacing.xs),
          ],

          // Value with trend indicator
          Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (trend != null) ...[
                Icon(
                  trend == TrendIndicator.up
                      ? Icons.arrow_upward
                      : Icons.arrow_downward,
                  size: compact ? 12 : 14,
                  color: trend == TrendIndicator.up
                      ? AppColors.success
                      : AppColors.error,
                ),
                SizedBox(width: AppSpacing.xxs),
              ],
              Flexible(
                child: Text(
                  value,
                  style: (compact ? AppTextStyles.body1 : AppTextStyles.h4)
                      .copyWith(
                    fontWeight: FontWeight.bold,
                    color: effectiveColor,
                  ),
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),

          SizedBox(height: compact ? AppSpacing.xxs : AppSpacing.xs),

          // Label
          Text(
            label,
            style: (compact ? AppTextStyles.small : AppTextStyles.caption)
                .copyWith(color: AppColors.textHint),
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// Metric kartlarını grid layout ile gösterir
///
/// Kullanım:
/// ```dart
/// MetricGrid(
///   metrics: [
///     MetricData('Win Rate', '67.5%', Icons.check_circle, AppColors.success),
///     MetricData('Trades', '42', Icons.swap_horiz, AppColors.info),
///   ],
/// )
/// ```
class MetricGrid extends StatelessWidget {
  final List<MetricData> metrics;
  final int columns;
  final bool compact;

  const MetricGrid({
    super.key,
    required this.metrics,
    this.columns = 3,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    // Split metrics into rows
    final rows = <List<MetricData>>[];
    for (var i = 0; i < metrics.length; i += columns) {
      rows.add(
        metrics.sublist(
          i,
          i + columns > metrics.length ? metrics.length : i + columns,
        ),
      );
    }

    return Column(
      children: rows.map((row) {
        return Padding(
          padding: EdgeInsets.only(bottom: AppSpacing.sm),
          child: Row(
            children: row.map((metric) {
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                  child: MetricCard(
                    label: metric.label,
                    value: metric.value,
                    icon: metric.icon,
                    color: metric.color,
                    compact: compact,
                    trend: metric.trend,
                  ),
                ),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }
}

/// Metric verisi için data class
class MetricData {
  final String label;
  final String value;
  final IconData? icon;
  final Color? color;
  final TrendIndicator? trend;

  const MetricData(
    this.label,
    this.value, {
    this.icon,
    this.color,
    this.trend,
  });
}

/// Trend yönü göstergesi
enum TrendIndicator {
  up,
  down,
}

/// Büyük metric kartı (ana metrikler için)
///
/// Kullanım:
/// ```dart
/// LargeMetricCard(
///   label: 'Total Profit',
///   value: '\$1,234.56',
///   subtitle: '+12.5%',
///   icon: Icons.attach_money,
///   color: AppColors.success,
/// )
/// ```
class LargeMetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const LargeMetricCard({
    super.key,
    required this.label,
    required this.value,
    this.subtitle,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: AppSpacing.paddingMD,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                color.withValues(alpha: 0.2),
                color.withValues(alpha: 0.05),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: color.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 32,
                color: color,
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
                      style: AppTextStyles.metricMedium.copyWith(
                        color: color,
                      ),
                    ),
                    if (subtitle != null) ...[
                      SizedBox(height: AppSpacing.xxs),
                      Text(
                        subtitle!,
                        style: AppTextStyles.body2.copyWith(
                          color: AppColors.textHint,
                        ),
                      ),
                    ],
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
