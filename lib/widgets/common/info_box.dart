import 'package:flutter/material.dart';
import 'package:crypto_app/theme/app_colors.dart';
import 'package:crypto_app/theme/app_text_styles.dart';
import 'package:crypto_app/theme/app_spacing.dart';

/// Bilgi kutusu bileşeni (info, warning, error, success)
///
/// Kullanım:
/// ```dart
/// InfoBox(
///   type: InfoBoxType.warning,
///   title: 'Risk Warning',
///   message: 'Trading involves risk of loss',
/// )
/// ```
class InfoBox extends StatelessWidget {
  /// Bilgi kutusu tipi
  final InfoBoxType type;

  /// Başlık (opsiyonel)
  final String? title;

  /// Mesaj
  final String message;

  /// İkon göster (varsayılan: true)
  final bool showIcon;

  /// Kapatma butonu göster (varsayılan: false)
  final bool dismissible;

  /// Kapatma callback (opsiyonel)
  final VoidCallback? onDismiss;

  /// Action button (opsiyonel)
  final Widget? action;

  /// Compact mode (daha az padding)
  final bool compact;

  const InfoBox({
    super.key,
    required this.type,
    this.title,
    required this.message,
    this.showIcon = true,
    this.dismissible = false,
    this.onDismiss,
    this.action,
    this.compact = false,
  });

  /// Info box factory constructors
  factory InfoBox.info({
    String? title,
    required String message,
    bool showIcon = true,
    bool dismissible = false,
    VoidCallback? onDismiss,
    Widget? action,
    bool compact = false,
  }) {
    return InfoBox(
      type: InfoBoxType.info,
      title: title,
      message: message,
      showIcon: showIcon,
      dismissible: dismissible,
      onDismiss: onDismiss,
      action: action,
      compact: compact,
    );
  }

  factory InfoBox.success({
    String? title,
    required String message,
    bool showIcon = true,
    bool dismissible = false,
    VoidCallback? onDismiss,
    Widget? action,
    bool compact = false,
  }) {
    return InfoBox(
      type: InfoBoxType.success,
      title: title,
      message: message,
      showIcon: showIcon,
      dismissible: dismissible,
      onDismiss: onDismiss,
      action: action,
      compact: compact,
    );
  }

  factory InfoBox.warning({
    String? title,
    required String message,
    bool showIcon = true,
    bool dismissible = false,
    VoidCallback? onDismiss,
    Widget? action,
    bool compact = false,
  }) {
    return InfoBox(
      type: InfoBoxType.warning,
      title: title,
      message: message,
      showIcon: showIcon,
      dismissible: dismissible,
      onDismiss: onDismiss,
      action: action,
      compact: compact,
    );
  }

  factory InfoBox.error({
    String? title,
    required String message,
    bool showIcon = true,
    bool dismissible = false,
    VoidCallback? onDismiss,
    Widget? action,
    bool compact = false,
  }) {
    return InfoBox(
      type: InfoBoxType.error,
      title: title,
      message: message,
      showIcon: showIcon,
      dismissible: dismissible,
      onDismiss: onDismiss,
      action: action,
      compact: compact,
    );
  }

  @override
  Widget build(BuildContext context) {
    final config = _getConfig(type);

    return Container(
      padding: compact ? AppSpacing.paddingSM : AppSpacing.paddingMD,
      decoration: BoxDecoration(
        color: config.color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: config.color.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showIcon) ...[
            Icon(
              config.icon,
              color: config.color,
              size: compact ? 20 : 24,
            ),
            SizedBox(width: compact ? AppSpacing.sm : AppSpacing.md),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: (compact
                            ? AppTextStyles.body2
                            : AppTextStyles.body1)
                        .copyWith(
                      fontWeight: FontWeight.bold,
                      color: config.color,
                    ),
                  ),
                  SizedBox(height: AppSpacing.xxs),
                ],
                Text(
                  message,
                  style: (compact
                          ? AppTextStyles.caption
                          : AppTextStyles.body2)
                      .copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                if (action != null) ...[
                  SizedBox(height: AppSpacing.sm),
                  action!,
                ],
              ],
            ),
          ),
          if (dismissible) ...[
            SizedBox(width: AppSpacing.sm),
            IconButton(
              icon: const Icon(Icons.close, size: 18),
              color: AppColors.textHint,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: onDismiss,
            ),
          ],
        ],
      ),
    );
  }

  _InfoBoxConfig _getConfig(InfoBoxType type) {
    switch (type) {
      case InfoBoxType.info:
        return _InfoBoxConfig(
          color: AppColors.info,
          icon: Icons.info_outline,
        );
      case InfoBoxType.success:
        return _InfoBoxConfig(
          color: AppColors.success,
          icon: Icons.check_circle_outline,
        );
      case InfoBoxType.warning:
        return _InfoBoxConfig(
          color: AppColors.warning,
          icon: Icons.warning_amber_outlined,
        );
      case InfoBoxType.error:
        return _InfoBoxConfig(
          color: AppColors.error,
          icon: Icons.error_outline,
        );
    }
  }
}

/// InfoBox tipi
enum InfoBoxType {
  info,
  success,
  warning,
  error,
}

/// InfoBox konfigürasyonu
class _InfoBoxConfig {
  final Color color;
  final IconData icon;

  _InfoBoxConfig({
    required this.color,
    required this.icon,
  });
}

/// Tip kutusu (ipucu gösterimi)
///
/// Kullanım:
/// ```dart
/// TipBox(
///   message: 'Pro Tip: Use stop loss to minimize risk',
/// )
/// ```
class TipBox extends StatelessWidget {
  final String message;
  final IconData icon;
  final bool dismissible;
  final VoidCallback? onDismiss;

  const TipBox({
    super.key,
    required this.message,
    this.icon = Icons.lightbulb_outline,
    this.dismissible = false,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppSpacing.paddingMD,
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: AppColors.primary,
            size: 20,
          ),
          SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.body2.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (dismissible) ...[
            SizedBox(width: AppSpacing.sm),
            IconButton(
              icon: const Icon(Icons.close, size: 16),
              color: AppColors.textHint,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: onDismiss,
            ),
          ],
        ],
      ),
    );
  }
}

/// Banner bilgi kutusu (tam genişlik)
///
/// Kullanım:
/// ```dart
/// BannerInfoBox(
///   type: InfoBoxType.warning,
///   message: 'Maintenance scheduled for tonight',
/// )
/// ```
class BannerInfoBox extends StatelessWidget {
  final InfoBoxType type;
  final String message;
  final bool dismissible;
  final VoidCallback? onDismiss;

  const BannerInfoBox({
    super.key,
    required this.type,
    required this.message,
    this.dismissible = false,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final config = _getConfig(type);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      color: config.color.withValues(alpha: 0.15),
      child: Row(
        children: [
          Icon(
            config.icon,
            color: config.color,
            size: 18,
          ),
          SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (dismissible) ...[
            IconButton(
              icon: const Icon(Icons.close, size: 16),
              color: AppColors.textHint,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: onDismiss,
            ),
          ],
        ],
      ),
    );
  }

  _InfoBoxConfig _getConfig(InfoBoxType type) {
    switch (type) {
      case InfoBoxType.info:
        return _InfoBoxConfig(
          color: AppColors.info,
          icon: Icons.info_outline,
        );
      case InfoBoxType.success:
        return _InfoBoxConfig(
          color: AppColors.success,
          icon: Icons.check_circle_outline,
        );
      case InfoBoxType.warning:
        return _InfoBoxConfig(
          color: AppColors.warning,
          icon: Icons.warning_amber_outlined,
        );
      case InfoBoxType.error:
        return _InfoBoxConfig(
          color: AppColors.error,
          icon: Icons.error_outline,
        );
    }
  }
}
