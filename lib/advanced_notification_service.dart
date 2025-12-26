import 'dart:io' show Platform;
import 'dart:ui';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'models.dart';

/// Gelişmiş Bildirim Servisi
class AdvancedNotificationService {
  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
  FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;
  NotificationSettings _settings = NotificationSettings();

  // Bildirim kanalları
  static const String channelSignals = 'trading_signals';
  static const String channelPerformance = 'performance_alerts';
  static const String channelRisk = 'risk_alerts';
  static const String channelDaily = 'daily_summary';

  Future<void> init() async {
    try {
      const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('@mipmap/ic_launcher');

      const LinuxInitializationSettings initializationSettingsLinux =
      LinuxInitializationSettings(defaultActionName: 'Aç');

      const InitializationSettings initializationSettings = InitializationSettings(
        android: initializationSettingsAndroid,
        linux: initializationSettingsLinux,
      );

      await _flutterLocalNotificationsPlugin.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: _onNotificationTap,
      );

      if (Platform.isAndroid) {
        await _createNotificationChannels();

        try {
          await _flutterLocalNotificationsPlugin
              .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
              ?.requestNotificationsPermission();
        } catch (e) {
          print('[AdvancedNotification] Permission request failed: $e');
        }
      }

      await _loadSettings();
      _isInitialized = true;
      print('[AdvancedNotification] ✅ Initialized successfully');
    } catch (e, stackTrace) {
      print('[AdvancedNotification] ❌ Initialization error: $e');
      print(stackTrace);
      _isInitialized = true;
    }
  }

  // Initialize without requesting permissions (for app startup)
  Future<void> initWithoutPermission() async {
    try {
      const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('@mipmap/ic_launcher');

      const LinuxInitializationSettings initializationSettingsLinux =
      LinuxInitializationSettings(defaultActionName: 'Aç');

      const InitializationSettings initializationSettings = InitializationSettings(
        android: initializationSettingsAndroid,
        linux: initializationSettingsLinux,
      );

      await _flutterLocalNotificationsPlugin.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: _onNotificationTap,
      );

      if (Platform.isAndroid) {
        await _createNotificationChannels();
        // Skip permission request
      }

      await _loadSettings();
      _isInitialized = true;
      print('[AdvancedNotification] ✅ Initialized without permission request');
    } catch (e, stackTrace) {
      print('[AdvancedNotification] ❌ Initialization error: $e');
      print(stackTrace);
      _isInitialized = true;
    }
  }

  /// Bildirim kanallarını oluştur
  Future<void> _createNotificationChannels() async {
    if (!Platform.isAndroid) return;

    final androidPlugin = _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin == null) return;

    // Sinyal bildirimleri
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        channelSignals,
        'Trading Sinyalleri',
        description: 'Al/Sat sinyali bildirimleri',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      ),
    );

    // Performans bildirimleri
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        channelPerformance,
        'Performans Uyarıları',
        description: 'Kâr/Zarar ve performans bildirimleri',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      ),
    );

    // Risk bildirimleri
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        channelRisk,
        'Risk Uyarıları',
        description: 'Drawdown ve risk limit bildirimleri',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        enableLights: true,
      ),
    );

    // Günlük özet
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        channelDaily,
        'Günlük Özet',
        description: 'Günlük performans raporu',
        importance: Importance.defaultImportance,
        playSound: false,
      ),
    );
  }

  /// Bildirim ayarlarını yükle
  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final settingsJson = prefs.getString('notification_settings');

      if (settingsJson != null) {
        _settings = NotificationSettings.fromJson(jsonDecode(settingsJson));
      }
    } catch (e) {
      print('[AdvancedNotification] Settings load error: $e');
    }
  }

  /// Bildirim ayarlarını kaydet
  Future<void> saveSettings(NotificationSettings settings) async {
    try {
      _settings = settings;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('notification_settings', jsonEncode(settings.toJson()));
    } catch (e) {
      print('[AdvancedNotification] Settings save error: $e');
    }
  }

  NotificationSettings get settings => _settings;

  /// Sinyal bildirimi
  Future<void> showSignalNotification({
    required String symbol,
    required String signalType,
    required double price,
    String? strategyName,
  }) async {
    if (!_isInitialized || !_settings.enableSignalNotifications) return;

    try {
      final emoji = signalType.toUpperCase() == 'BUY' ? '🟢' : '🔴';
      final title = '$emoji $symbol ${signalType.toUpperCase()} Sinyali';
      final body = '${strategyName ?? 'Strateji'}: \$${price.toStringAsFixed(2)}';

      await _flutterLocalNotificationsPlugin.show(
        DateTime.now().millisecond,
        title,
        body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            channelSignals,
            'Trading Sinyalleri',
            channelDescription: 'Al/Sat sinyali bildirimleri',
            importance: Importance.max,
            priority: Priority.high,
            showWhen: true,
            playSound: true,
            enableVibration: true,
            color: signalType.toUpperCase() == 'BUY'
                ? const Color(0xFF00FF00)
                : const Color(0xFFFF0000),
          ),
          linux: const LinuxNotificationDetails(),
        ),
      );

      print('[AdvancedNotification] ✅ Signal notification sent: $title');
    } catch (e) {
      print('[AdvancedNotification] ❌ Signal notification error: $e');
    }
  }

  /// Performans uyarısı
  Future<void> showPerformanceAlert({
    required String title,
    required String message,
    required double changePercent,
  }) async {
    if (!_isInitialized || !_settings.enablePerformanceAlerts) return;
    if (changePercent.abs() < _settings.performanceAlertThreshold) return;

    try {
      final emoji = changePercent > 0 ? '📈' : '📉';
      final color = changePercent > 0 ? const Color(0xFF00FF00) : const Color(0xFFFF0000);

      await _flutterLocalNotificationsPlugin.show(
        DateTime.now().millisecond + 1000,
        '$emoji $title',
        message,
        NotificationDetails(
          android: AndroidNotificationDetails(
            channelPerformance,
            'Performans Uyarıları',
            channelDescription: 'Kâr/Zarar bildirimleri',
            importance: Importance.high,
            priority: Priority.high,
            showWhen: true,
            playSound: true,
            enableVibration: true,
            color: color,
          ),
          linux: const LinuxNotificationDetails(),
        ),
      );

      print('[AdvancedNotification] ✅ Performance alert sent: $title');
    } catch (e) {
      print('[AdvancedNotification] ❌ Performance alert error: $e');
    }
  }

  /// Risk uyarısı
  Future<void> showRiskAlert({
    required String title,
    required String message,
    required double riskPercent,
  }) async {
    if (!_isInitialized || !_settings.enableRiskAlerts) return;
    if (riskPercent < _settings.riskAlertThreshold) return;

    try {
      await _flutterLocalNotificationsPlugin.show(
        DateTime.now().millisecond + 2000,
        '⚠️ $title',
        message,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            channelRisk,
            'Risk Uyarıları',
            channelDescription: 'Risk ve drawdown bildirimleri',
            importance: Importance.max,
            priority: Priority.max,
            showWhen: true,
            playSound: true,
            enableVibration: true,
            enableLights: true,
            color: Color(0xFFFF5722),
          ),
          linux: LinuxNotificationDetails(),
        ),
      );

      print('[AdvancedNotification] ✅ Risk alert sent: $title');
    } catch (e) {
      print('[AdvancedNotification] ❌ Risk alert error: $e');
    }
  }

  /// Günlük özet bildirimi
  Future<void> showDailySummary({
    required int totalTrades,
    required double totalReturn,
    required double winRate,
    required double currentCapital,
  }) async {
    if (!_isInitialized) return;

    try {
      final emoji = totalReturn > 0 ? '✅' : totalReturn < 0 ? '❌' : 'ℹ️';
      final title = '$emoji Günlük Performans Özeti';
      final body = '''
📊 İşlemler: $totalTrades
${totalReturn > 0 ? '💰' : '📉'} Getiri: ${totalReturn.toStringAsFixed(2)}%
🎯 Kazanma Oranı: ${winRate.toStringAsFixed(1)}%
💵 Sermaye: \$${currentCapital.toStringAsFixed(2)}
''';

      await _flutterLocalNotificationsPlugin.show(
        DateTime.now().millisecond + 3000,
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            channelDaily,
            'Günlük Özet',
            channelDescription: 'Günlük performans raporu',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            showWhen: true,
            styleInformation: BigTextStyleInformation(''),
          ),
          linux: LinuxNotificationDetails(),
        ),
      );

      print('[AdvancedNotification] ✅ Daily summary sent');
    } catch (e) {
      print('[AdvancedNotification] ❌ Daily summary error: $e');
    }
  }

  /// Haftalık rapor bildirimi
  Future<void> showWeeklyReport({
    required int totalTrades,
    required double totalReturn,
    required double winRate,
    required double maxDrawdown,
    required double currentCapital,
  }) async {
    if (!_isInitialized) return;

    try {
      final emoji = totalReturn > 0 ? '🌟' : totalReturn < 0 ? '⚡' : '📊';
      final title = '$emoji Haftalık Performans Raporu';
      final body = '''
📊 Toplam İşlem: $totalTrades
${totalReturn > 0 ? '💰' : '📉'} Haftalık Getiri: ${totalReturn.toStringAsFixed(2)}%
🎯 Kazanma Oranı: ${winRate.toStringAsFixed(1)}%
📉 Max Drawdown: ${maxDrawdown.toStringAsFixed(2)}%
💵 Mevcut Sermaye: \$${currentCapital.toStringAsFixed(2)}
''';

      await _flutterLocalNotificationsPlugin.show(
        DateTime.now().millisecond + 4000,
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            channelDaily,
            'Haftalık Rapor',
            channelDescription: 'Haftalık performans raporu',
            importance: Importance.high,
            priority: Priority.high,
            showWhen: true,
            styleInformation: BigTextStyleInformation(''),
          ),
          linux: LinuxNotificationDetails(),
        ),
      );

      print('[AdvancedNotification] ✅ Weekly report sent');
    } catch (e) {
      print('[AdvancedNotification] ❌ Weekly report error: $e');
    }
  }

  /// Bildirime tıklanma eventi
  void _onNotificationTap(NotificationResponse response) {
    print('[AdvancedNotification] 👆 Notification tapped: ${response.payload}');
    // Burada navigation yapılabilir
  }

  /// Bildirim izni kontrolü
  Future<bool> areNotificationsEnabled() async {
    if (!Platform.isAndroid) return true;

    try {
      final androidPlugin = _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

      if (androidPlugin == null) return false;

      return await androidPlugin.areNotificationsEnabled() ?? false;
    } catch (e) {
      print('[AdvancedNotification] Permission check error: $e');
      return false;
    }
  }

  /// Tüm bildirimleri iptal et
  Future<void> cancelAll() async {
    await _flutterLocalNotificationsPlugin.cancelAll();
  }
}