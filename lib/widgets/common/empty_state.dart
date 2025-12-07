import 'package:flutter/material.dart';
import 'package:crypto_app/theme/app_colors.dart';
import 'package:crypto_app/theme/app_text_styles.dart';
import 'package:crypto_app/theme/app_spacing.dart';

/// Boş durum göstergesi (empty state)
///
/// Kullanım:
/// ```dart
/// EmptyState(
///   icon: Icons.inbox_outlined,
///   title: 'No trades yet',
///   message: 'Start trading to see your history here',
///   actionLabel: 'Start Trading',
///   onAction: () => _startTrading(),
/// )
/// ```
class EmptyState extends StatelessWidget {
  /// İkon
  final IconData icon;

  /// Başlık
  final String title;

  /// Açıklama mesajı (opsiyonel)
  final String? message;

  /// Action button etiketi (opsiyonel)
  final String? actionLabel;

  /// Action button callback (opsiyonel)
  final VoidCallback? onAction;

  /// İkon boyutu (varsayılan: 64)
  final double iconSize;

  /// İkon rengi (opsiyonel)
  final Color? iconColor;

  /// Compact mode (daha az boşluk)
  final bool compact;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.iconSize = 64,
    this.iconColor,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveIconColor = iconColor ?? AppColors.textHint;

    return Center(
      child: Padding(
        padding: compact ? AppSpacing.paddingMD : AppSpacing.paddingXL,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: compact ? iconSize * 0.75 : iconSize,
              color: effectiveIconColor,
            ),
            SizedBox(height: compact ? AppSpacing.md : AppSpacing.lg),
            Text(
              title,
              style: (compact ? AppTextStyles.h4 : AppTextStyles.h3).copyWith(
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              SizedBox(height: AppSpacing.sm),
              Text(
                message!,
                style: AppTextStyles.body1.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: compact ? AppSpacing.lg : AppSpacing.xl),
              ElevatedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Hata durumu göstergesi
///
/// Kullanım:
/// ```dart
/// ErrorState(
///   title: 'Connection Failed',
///   message: 'Unable to connect to server',
///   onRetry: () => _retry(),
/// )
/// ```
class ErrorState extends StatelessWidget {
  /// Başlık
  final String title;

  /// Hata mesajı (opsiyonel)
  final String? message;

  /// Retry callback (opsiyonel)
  final VoidCallback? onRetry;

  /// İkon (varsayılan: error_outline)
  final IconData icon;

  /// Compact mode
  final bool compact;

  const ErrorState({
    super.key,
    required this.title,
    this.message,
    this.onRetry,
    this.icon = Icons.error_outline,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: compact ? AppSpacing.paddingMD : AppSpacing.paddingXL,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: compact ? 48 : 64,
              color: AppColors.error,
            ),
            SizedBox(height: compact ? AppSpacing.md : AppSpacing.lg),
            Text(
              title,
              style: (compact ? AppTextStyles.h4 : AppTextStyles.h3).copyWith(
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              SizedBox(height: AppSpacing.sm),
              Text(
                message!,
                style: AppTextStyles.body1.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (onRetry != null) ...[
              SizedBox(height: compact ? AppSpacing.lg : AppSpacing.xl),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Arama sonucu bulunamadı göstergesi
///
/// Kullanım:
/// ```dart
/// NoSearchResults(
///   searchQuery: 'BTC',
///   onClear: () => _clearSearch(),
/// )
/// ```
class NoSearchResults extends StatelessWidget {
  /// Arama sorgusu
  final String searchQuery;

  /// Clear button callback (opsiyonel)
  final VoidCallback? onClear;

  const NoSearchResults({
    super.key,
    required this.searchQuery,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: AppSpacing.paddingXL,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off,
              size: 64,
              color: AppColors.textHint,
            ),
            SizedBox(height: AppSpacing.lg),
            Text(
              'No results found',
              style: AppTextStyles.h3.copyWith(
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: AppSpacing.sm),
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: AppTextStyles.body1.copyWith(
                  color: AppColors.textSecondary,
                ),
                children: [
                  const TextSpan(text: 'No results for '),
                  TextSpan(
                    text: '"$searchQuery"',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            if (onClear != null) ...[
              SizedBox(height: AppSpacing.xl),
              TextButton.icon(
                onPressed: onClear,
                icon: const Icon(Icons.clear),
                label: const Text('Clear Search'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Placeholder state (içerik yüklenirken veya hazır olmadığında)
///
/// Kullanım:
/// ```dart
/// PlaceholderState(
///   icon: Icons.settings,
///   title: 'Setup Required',
///   message: 'Please configure your API keys',
///   actionLabel: 'Go to Settings',
///   onAction: () => _openSettings(),
/// )
/// ```
class PlaceholderState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color? iconColor;

  const PlaceholderState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveIconColor = iconColor ?? AppColors.warning;

    return Center(
      child: Padding(
        padding: AppSpacing.paddingXL,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: AppSpacing.paddingLG,
              decoration: BoxDecoration(
                color: effectiveIconColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
                border: Border.all(
                  color: effectiveIconColor.withValues(alpha: 0.3),
                  width: 2,
                ),
              ),
              child: Icon(
                icon,
                size: 48,
                color: effectiveIconColor,
              ),
            ),
            SizedBox(height: AppSpacing.lg),
            Text(
              title,
              style: AppTextStyles.h3.copyWith(
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              SizedBox(height: AppSpacing.sm),
              Text(
                message!,
                style: AppTextStyles.body1.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: AppSpacing.xl),
              ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: effectiveIconColor,
                ),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
