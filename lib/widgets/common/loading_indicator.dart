import 'package:flutter/material.dart';
import 'package:crypto_app/theme/app_colors.dart';
import 'package:crypto_app/theme/app_text_styles.dart';
import 'package:crypto_app/theme/app_spacing.dart';

/// Yükleme göstergesi bileşeni
///
/// Kullanım:
/// ```dart
/// LoadingIndicator(
///   message: 'Loading data...',
/// )
/// ```
class LoadingIndicator extends StatelessWidget {
  /// Yükleme mesajı (opsiyonel)
  final String? message;

  /// İndikatör boyutu (varsayılan: 40)
  final double size;

  /// İndikatör rengi (opsiyonel)
  final Color? color;

  /// Compact mode (daha az boşluk)
  final bool compact;

  const LoadingIndicator({
    super.key,
    this.message,
    this.size = 40,
    this.color,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? AppColors.primary;

    return Center(
      child: Padding(
        padding: compact ? AppSpacing.paddingMD : AppSpacing.paddingXL,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: size,
              height: size,
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(effectiveColor),
                strokeWidth: 3,
              ),
            ),
            if (message != null) ...[
              SizedBox(height: compact ? AppSpacing.md : AppSpacing.lg),
              Text(
                message!,
                style: AppTextStyles.body1.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Inline yükleme göstergesi (satır içi)
///
/// Kullanım:
/// ```dart
/// InlineLoadingIndicator(
///   message: 'Fetching...',
/// )
/// ```
class InlineLoadingIndicator extends StatelessWidget {
  final String? message;
  final double size;
  final Color? color;

  const InlineLoadingIndicator({
    super.key,
    this.message,
    this.size = 16,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? AppColors.primary;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(effectiveColor),
            strokeWidth: 2,
          ),
        ),
        if (message != null) ...[
          SizedBox(width: AppSpacing.sm),
          Text(
            message!,
            style: AppTextStyles.body2.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

/// Overlay yükleme göstergesi (tam ekran overlay)
///
/// Kullanım:
/// ```dart
/// LoadingOverlay(
///   isLoading: _isLoading,
///   message: 'Processing...',
///   child: MyWidget(),
/// )
/// ```
class LoadingOverlay extends StatelessWidget {
  /// Yükleme durumu
  final bool isLoading;

  /// Alt widget (içerik)
  final Widget child;

  /// Yükleme mesajı (opsiyonel)
  final String? message;

  /// Overlay rengi (varsayılan: yarı şeffaf siyah)
  final Color? overlayColor;

  const LoadingOverlay({
    super.key,
    required this.isLoading,
    required this.child,
    this.message,
    this.overlayColor,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        if (isLoading)
          Container(
            color: overlayColor ?? AppColors.overlay,
            child: LoadingIndicator(message: message),
          ),
      ],
    );
  }
}

/// Progress bar göstergesi (ilerleme çubuğu)
///
/// Kullanım:
/// ```dart
/// ProgressBar(
///   progress: 0.65,
///   message: '65% complete',
/// )
/// ```
class ProgressBar extends StatelessWidget {
  /// İlerleme değeri (0.0 - 1.0)
  final double progress;

  /// İlerleme mesajı (opsiyonel)
  final String? message;

  /// Yüzde göster (varsayılan: true)
  final bool showPercentage;

  /// Bar rengi (opsiyonel)
  final Color? color;

  /// Yükseklik (varsayılan: 8)
  final double height;

  const ProgressBar({
    super.key,
    required this.progress,
    this.message,
    this.showPercentage = true,
    this.color,
    this.height = 8,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? AppColors.primary;
    final percentage = (progress * 100).clamp(0, 100).toInt();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (message != null || showPercentage) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (message != null)
                Expanded(
                  child: Text(
                    message!,
                    style: AppTextStyles.body2.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              if (showPercentage)
                Text(
                  '$percentage%',
                  style: AppTextStyles.body2.copyWith(
                    color: effectiveColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
            ],
          ),
          SizedBox(height: AppSpacing.sm),
        ],
        ClipRRect(
          borderRadius: BorderRadius.circular(height / 2),
          child: LinearProgressIndicator(
            value: progress.clamp(0.0, 1.0),
            minHeight: height,
            backgroundColor: AppColors.border,
            valueColor: AlwaysStoppedAnimation<Color>(effectiveColor),
          ),
        ),
      ],
    );
  }
}

/// Skeleton loader (iskelet yükleyici)
///
/// Kullanım:
/// ```dart
/// SkeletonLoader(
///   width: 200,
///   height: 20,
/// )
/// ```
class SkeletonLoader extends StatefulWidget {
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  const SkeletonLoader({
    super.key,
    this.width,
    this.height,
    this.borderRadius,
  });

  @override
  State<SkeletonLoader> createState() => _SkeletonLoaderState();
}

class _SkeletonLoaderState extends State<SkeletonLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();

    _animation = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height ?? 20,
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius ?? BorderRadius.circular(4),
            gradient: LinearGradient(
              begin: Alignment(_animation.value - 1, 0),
              end: Alignment(_animation.value, 0),
              colors: [
                AppColors.surface,
                AppColors.backgroundElevated,
                AppColors.surface,
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Skeleton list (iskelet liste)
///
/// Kullanım:
/// ```dart
/// SkeletonList(
///   itemCount: 5,
/// )
/// ```
class SkeletonList extends StatelessWidget {
  final int itemCount;
  final double itemHeight;
  final EdgeInsets? padding;

  const SkeletonList({
    super.key,
    this.itemCount = 3,
    this.itemHeight = 80,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: padding ?? AppSpacing.paddingMD,
      itemCount: itemCount,
      separatorBuilder: (context, index) => SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        return SizedBox(
          height: itemHeight,
          child: Row(
            children: [
              SkeletonLoader(
                width: 60,
                height: 60,
                borderRadius: BorderRadius.circular(8),
              ),
              SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SkeletonLoader(
                      width: double.infinity,
                      height: 16,
                    ),
                    SizedBox(height: AppSpacing.sm),
                    SkeletonLoader(
                      width: 150,
                      height: 12,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Spinner with text (dönen gösterge + metin)
///
/// Kullanım:
/// ```dart
/// SpinnerWithText(
///   text: 'Loading...',
/// )
/// ```
class SpinnerWithText extends StatelessWidget {
  final String text;
  final double size;
  final Color? color;

  const SpinnerWithText({
    super.key,
    required this.text,
    this.size = 24,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? AppColors.primary;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(effectiveColor),
            strokeWidth: 2.5,
          ),
        ),
        SizedBox(width: AppSpacing.md),
        Text(
          text,
          style: AppTextStyles.body1.copyWith(
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
