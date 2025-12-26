import 'dart:io' show Platform;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
  FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  // Servisi başlatan metot (izin isteyerek)
  Future<void> init() async {
    // ✅ Try-catch ile hata yakalama
    try {
      const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('@mipmap/ic_launcher');

      const LinuxInitializationSettings initializationSettingsLinux =
      LinuxInitializationSettings(
        defaultActionName: 'Aç',
      );

      const InitializationSettings initializationSettings =
      InitializationSettings(
        android: initializationSettingsAndroid,
        linux: initializationSettingsLinux,
      );

      await _flutterLocalNotificationsPlugin.initialize(initializationSettings);

      // ✅ Android 13+ için bildirim izni (sadece ana context'te)
      if (Platform.isAndroid) {
        try {
          await _flutterLocalNotificationsPlugin
              .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
              ?.requestNotificationsPermission();
        } catch (e) {
          print('[NotificationService] ⚠️ Permission request failed (background isolate): $e');
          // Arka plan isolate'inde context null olabilir, devam et
        }
      }

      _isInitialized = true;
      print('[NotificationService] ✅ Initialized successfully');
    } catch (e, stackTrace) {
      print('[NotificationService] ❌ Initialization error: $e');
      print(stackTrace);
      // Hata olsa bile devam et
      _isInitialized = true;
    }
  }

  // Servisi izin istemeden başlatan metot (uygulama başlangıcı için)
  Future<void> initWithoutPermission() async {
    try {
      const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('@mipmap/ic_launcher');

      const LinuxInitializationSettings initializationSettingsLinux =
      LinuxInitializationSettings(
        defaultActionName: 'Aç',
      );

      const InitializationSettings initializationSettings =
      InitializationSettings(
        android: initializationSettingsAndroid,
        linux: initializationSettingsLinux,
      );

      await _flutterLocalNotificationsPlugin.initialize(initializationSettings);

      // İzin isteme - bu metod çağrıldığında izin istenmez
      _isInitialized = true;
      print('[NotificationService] ✅ Initialized without permission request');
    } catch (e, stackTrace) {
      print('[NotificationService] ❌ Initialization error: $e');
      print(stackTrace);
      _isInitialized = true;
    }
  }

  // Sinyal bildirimi gösteren metot
  Future<void> showSignalNotification({
    required String symbol,
    required String signalType,
    required double price,
    String? strategyName,
  }) async {
    print('[NotificationService] 📢 showSignalNotification called: $symbol $signalType @ $price (${strategyName ?? "no strategy"})');

    if (!_isInitialized) {
      print('[NotificationService] ⚠️ Not initialized, skipping notification');
      return;
    }

    try {
      const AndroidNotificationDetails androidPlatformChannelSpecifics =
      AndroidNotificationDetails(
        'trading_signals_channel',
        'Trading Signals',
        channelDescription: 'Channel for trading bot signals',
        importance: Importance.max,
        priority: Priority.high,
        showWhen: true,
        // ✅ Ses ve titreşim ekle
        playSound: true,
        enableVibration: true,
      );

      const LinuxNotificationDetails linuxPlatformChannelSpecifics =
      LinuxNotificationDetails();

      const NotificationDetails platformChannelSpecifics = NotificationDetails(
        android: androidPlatformChannelSpecifics,
        linux: linuxPlatformChannelSpecifics,
      );

      final title = '🚨 $symbol Sinyali';
      final strategyInfo = strategyName != null ? ' ($strategyName)' : '';
      final body = '$signalType @ \$${price.toStringAsFixed(2)}$strategyInfo';

      await _flutterLocalNotificationsPlugin.show(
        DateTime.now().millisecond,
        title,
        body,
        platformChannelSpecifics,
      );

      print('[NotificationService] ✅ Notification sent: $title - $body');
    } catch (e, stackTrace) {
      print('[NotificationService] ❌ Failed to show notification: $e');
      print(stackTrace);
    }
  }

  /// Hata bildirimi göster
  Future<void> showErrorNotification({
    required String title,
    required String message,
    String? details,
  }) async {
    if (!_isInitialized) {
      print('[NotificationService] ⚠️ Not initialized, skipping error notification');
      return;
    }

    try {
      const AndroidNotificationDetails androidPlatformChannelSpecifics =
          AndroidNotificationDetails(
        'error_notifications_channel',
        'Hata Bildirimleri',
        channelDescription: 'Sistem hataları ve uyarıları',
        importance: Importance.high,
        priority: Priority.high,
        showWhen: true,
        playSound: true,
        enableVibration: true,
      );

      const LinuxNotificationDetails linuxPlatformChannelSpecifics =
          LinuxNotificationDetails();

      const NotificationDetails platformChannelSpecifics = NotificationDetails(
        android: androidPlatformChannelSpecifics,
        linux: linuxPlatformChannelSpecifics,
      );

      await _flutterLocalNotificationsPlugin.show(
        DateTime.now().millisecond + 3000,
        title,
        message,
        platformChannelSpecifics,
      );

      print('[NotificationService] ✅ Error notification sent: $title - $message');
    } catch (e, stackTrace) {
      print('[NotificationService] ❌ Failed to show error notification: $e');
      print(stackTrace);
    }
  }


  Future<void> initForBackground() async {
    try {
      const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('@mipmap/ic_launcher');

      const InitializationSettings initializationSettings =
      InitializationSettings(android: initializationSettingsAndroid);

      // initialize işlemi sırasında callback verilmez
      // çünkü arka planda UI interaction olmaz
      await _flutterLocalNotificationsPlugin.initialize(initializationSettings);

      _isInitialized = true;
      print('[NotificationService] ✅ Background init successful');
    } catch (e) {
      print('[NotificationService] ⚠️ Background init error: $e');
      // Hata olsa bile devam et
      _isInitialized = true;
    }
  }
}