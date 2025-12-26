import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Permission Helper - Centralized permission management
///
/// Handles notification and battery optimization permissions
/// for background service functionality
class PermissionHelper {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  /// Check and request all required permissions
  /// Returns true if all permissions are granted
  static Future<bool> checkAndRequestPermissions(
    BuildContext context, {
    bool showDialogs = true,
  }) async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return true; // No permissions needed for desktop
    }

    // 1. Check notification permission
    debugPrint('PermissionHelper: Checking notification permission...');
    final hasNotificationPermission = await _checkNotificationPermission();

    if (!hasNotificationPermission) {
      debugPrint('PermissionHelper: Notification permission NOT granted, requesting...');
      if (showDialogs) {
        final shouldRequest = await _showNotificationPermissionDialog(context);
        if (!shouldRequest) {
          debugPrint('PermissionHelper: User cancelled notification dialog');
          return false;
        }
      }

      final granted = await _requestNotificationPermission();
      if (!granted) {
        debugPrint('PermissionHelper: Notification permission DENIED by user');
        if (showDialogs && context.mounted) {
          _showPermissionDeniedSnackbar(
            context,
            'Bildirim izni reddedildi. Sinyaller için bildirim almak istiyorsanız ayarlardan izin verebilirsiniz.',
          );
        }
        return false;
      } else {
        debugPrint('PermissionHelper: Notification permission GRANTED ✅');
      }
    } else {
      debugPrint('PermissionHelper: Notification permission already granted ✅');
    }

    // 2. Check battery optimization permission (Android only)
    if (Platform.isAndroid) {
      debugPrint('PermissionHelper: Checking battery optimization permission...');
      final hasBatteryPermission = await _checkBatteryOptimizationPermission();

      if (!hasBatteryPermission) {
        debugPrint('PermissionHelper: Battery optimization NOT exempted, requesting...');
        if (showDialogs) {
          final shouldRequest = await _showBatteryOptimizationDialog(context);
          if (!shouldRequest) {
            debugPrint('PermissionHelper: User cancelled battery optimization dialog');
            return false;
          }
        }

        final granted = await _requestBatteryOptimizationPermission();
        if (!granted) {
          debugPrint('PermissionHelper: Battery optimization permission NOT granted');
          if (showDialogs && context.mounted) {
            _showPermissionDeniedSnackbar(
              context,
              'Pil optimizasyon muafiyeti reddedildi. Arkaplan servisi düzgün çalışmayabilir.',
            );
          }
          // Battery optimization is recommended but not critical
          // Continue anyway
        } else {
          debugPrint('PermissionHelper: Battery optimization permission GRANTED successfully');
        }
      } else {
        debugPrint('PermissionHelper: Battery optimization already exempted ✅');
      }
    }

    return true;
  }

  /// Check if notification permission is granted
  static Future<bool> _checkNotificationPermission() async {
    if (!Platform.isAndroid) return true;

    try {
      final androidPlugin = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      if (androidPlugin == null) return false;

      return await androidPlugin.areNotificationsEnabled() ?? false;
    } catch (e) {
      debugPrint('PermissionHelper: Notification check error: $e');
      return false;
    }
  }

  /// Request notification permission
  static Future<bool> _requestNotificationPermission() async {
    if (!Platform.isAndroid) return true;

    try {
      final androidPlugin = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      if (androidPlugin == null) return false;

      final result = await androidPlugin.requestNotificationsPermission();
      return result ?? false;
    } catch (e) {
      debugPrint('PermissionHelper: Notification request error: $e');
      return false;
    }
  }

  /// Check if battery optimization is disabled (permission granted)
  static Future<bool> _checkBatteryOptimizationPermission() async {
    if (!Platform.isAndroid) return true;

    try {
      return await FlutterForegroundTask.isIgnoringBatteryOptimizations;
    } catch (e) {
      debugPrint('PermissionHelper: Battery check error: $e');
      return false;
    }
  }

  /// Request battery optimization exemption
  /// This directly shows Android's system dialog for battery optimization
  static Future<bool> _requestBatteryOptimizationPermission() async {
    if (!Platform.isAndroid) return true;

    try {
      debugPrint('PermissionHelper: Requesting battery optimization exemption...');

      // This opens Android's native battery optimization dialog
      // User can grant exemption directly without going to settings
      final granted = await FlutterForegroundTask.requestIgnoreBatteryOptimization();

      if (granted) {
        debugPrint('PermissionHelper: ✅ Battery optimization exemption granted');
      } else {
        debugPrint('PermissionHelper: ❌ Battery optimization exemption denied by user');
      }

      return granted;
    } catch (e, stackTrace) {
      debugPrint('PermissionHelper: ❌ Battery request error: $e');
      debugPrint('StackTrace: $stackTrace');
      return false;
    }
  }

  /// Show notification permission explanation dialog
  static Future<bool> _showNotificationPermissionDialog(
    BuildContext context,
  ) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.notifications_active, color: Colors.orange, size: 32),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                '🔔 Bildirim İzni',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Strateji sinyallerini ve uyarıları alabilmek için bildirim izni gereklidir.',
              style: TextStyle(fontSize: 14),
            ),
            SizedBox(height: 16),
            Text(
              'Bildirimler şunlar için kullanılır:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            SizedBox(height: 8),
            _PermissionFeature('📊 Al/Sat sinyalleri'),
            _PermissionFeature('⚠️ Risk uyarıları'),
            _PermissionFeature('💰 Performans bildirimleri'),
            _PermissionFeature('🔄 Arkaplan servis durumu'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text('İzin Ver'),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  /// Show battery optimization exemption dialog
  static Future<bool> _showBatteryOptimizationDialog(
    BuildContext context,
  ) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.battery_charging_full, color: Colors.green, size: 32),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                '🔋 Pil Optimizasyonu',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Arkaplan servisinin kesintisiz çalışması için pil optimizasyon muafiyeti gereklidir.',
              style: TextStyle(fontSize: 14),
            ),
            SizedBox(height: 16),
            Text(
              'Bu muafiyet şunları sağlar:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            SizedBox(height: 8),
            _PermissionFeature('⏰ Kesintisiz arkaplan çalışma'),
            _PermissionFeature('📱 Uygulama minimizeyken sinyal takibi'),
            _PermissionFeature('🔔 Zamanında bildirim gönderimi'),
            SizedBox(height: 16),
            Text(
              'Sonraki adımda sistem bir dialog gösterecek. "İzin Ver" veya "Allow" seçeneğini seçin.',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.blue,
              ),
            ),
            SizedBox(height: 8),
            Text(
              '⚠️ Not: Pil kullanımı artabilir ancak strateji takibi için gereklidir.',
              style: TextStyle(fontSize: 11, color: Colors.orange),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: const Text('Devam Et'),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  /// Show permission denied snackbar
  static void _showPermissionDeniedSnackbar(
    BuildContext context,
    String message,
  ) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.orange,
        duration: const Duration(seconds: 4),
      ),
    );
  }
}

/// Permission feature item widget
class _PermissionFeature extends StatelessWidget {
  final String text;

  const _PermissionFeature(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle, size: 16, color: Colors.green),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
