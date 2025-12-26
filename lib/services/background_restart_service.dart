import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'dart:io';
import '../background_task_handler.dart';

/// 🆕 Uygulama kapalıyken bile arkaplan servisini otomatik yeniden başlatan servis
class BackgroundRestartService {
  static const String _taskName = 'backgroundServiceWatchdog';
  static const String _uniqueName = 'backgroundServiceWatchdogTask';

  /// WorkManager'ı initialize et
  static Future<void> initialize() async {
    if (!Platform.isAndroid) {
      debugPrint('[BackgroundRestart] Skipping: Only Android supported');
      return;
    }

    try {
      await Workmanager().initialize(
        callbackDispatcher,
        isInDebugMode: kDebugMode,
      );
      debugPrint('[BackgroundRestart] ✅ WorkManager initialized');
    } catch (e) {
      debugPrint('[BackgroundRestart] ❌ Initialization error: $e');
    }
  }

  /// Watchdog task'ı başlat
  static Future<void> startWatchdog({bool testMode = false}) async {
    if (!Platform.isAndroid) {
      return;
    }

    try {
      if (testMode) {
        // 🧪 TEST MODE: 15 saniyede bir tekrarlayan one-time task chain
        await _scheduleTestWatchdog();
      } else {
        // 📅 PRODUCTION MODE: 15 dakikada bir periodic task
        await Workmanager().registerPeriodicTask(
          _uniqueName,
          _taskName,
          frequency: const Duration(minutes: 15),
          constraints: Constraints(
            networkType: NetworkType.connected,
          ),
        );
        debugPrint('[BackgroundRestart] 🐕 Watchdog task registered (15 min interval)');
      }
    } catch (e) {
      debugPrint('[BackgroundRestart] ❌ Failed to register watchdog: $e');
    }
  }

  /// 🧪 TEST MODE: 15 saniyede tekrarlayan watchdog
  static Future<void> _scheduleTestWatchdog() async {
    await Workmanager().registerOneOffTask(
      'test_watchdog_15s',
      _taskName,
      initialDelay: const Duration(seconds: 15),
      constraints: Constraints(
        networkType: NetworkType.connected,
      ),
      tag: 'test_mode', // Test mode için tag
    );
    debugPrint('[BackgroundRestart] 🧪 TEST Watchdog scheduled (15s interval)');
  }

  /// Watchdog task'ı durdur
  static Future<void> stopWatchdog() async {
    if (!Platform.isAndroid) {
      return;
    }

    try {
      await Workmanager().cancelByUniqueName(_uniqueName);
      debugPrint('[BackgroundRestart] 🛑 Watchdog task cancelled');
    } catch (e) {
      debugPrint('[BackgroundRestart] ⚠️ Failed to cancel watchdog: $e');
    }
  }

  /// 🧪 TEST ONLY: WorkManager'ı hemen test et (one-time task)
  /// Production'da kullanılmamalı!
  static Future<void> testWatchdogNow() async {
    if (!Platform.isAndroid) {
      debugPrint('[BackgroundRestart] ⚠️ Test only works on Android');
      return;
    }

    try {
      // One-time task ile hemen çalıştır
      await Workmanager().registerOneOffTask(
        'test_watchdog_immediate',
        _taskName,
        constraints: Constraints(
          networkType: NetworkType.connected,
        ),
        initialDelay: const Duration(seconds: 5), // 5 saniye sonra çalıştır
      );
      debugPrint('[BackgroundRestart] 🧪 TEST: Watchdog will run in 5 seconds');
    } catch (e) {
      debugPrint('[BackgroundRestart] ❌ Test failed: $e');
    }
  }
}

/// WorkManager callback dispatcher (uygulama kapalıyken çalışır)
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    debugPrint('[BackgroundRestart] 🔍 Watchdog task running: $task');

    try {
      final prefs = await SharedPreferences.getInstance();

      // 🧪 Test mode kontrolü - eğer test mode ise sonraki task'ı schedule et
      final isTestMode = (inputData?['tag'] == 'test_mode') || task.contains('test_watchdog');
      if (isTestMode) {
        debugPrint('[BackgroundRestart] 🧪 TEST MODE: Scheduling next watchdog in 15s');
      }

      // Aktif stratejiler var mı kontrol et
      final strategiesJson = prefs.getString('active_background_strategies');
      if (strategiesJson == null || strategiesJson.isEmpty) {
        debugPrint('[BackgroundRestart] ℹ️ No active strategies, skipping');
        return Future.value(true);
      }

      // Foreground service çalışıyor mu kontrol et
      final isRunning = await FlutterForegroundTask.isRunningService;

      if (!isRunning) {
        debugPrint('[BackgroundRestart] ⚠️ Service not running, checking restart flag...');

        // Auto restart pending kontrolü
        final autoRestartPending = prefs.getBool('background_service_auto_restart_pending') ?? false;
        final lastRestartTime = prefs.getInt('background_service_last_restart_time') ?? 0;
        final now = DateTime.now().millisecondsSinceEpoch;
        final timeSinceRestart = now - lastRestartTime;

        // Eğer auto restart pending değilse veya çok yakın zamanda restart edilmişse
        if (!autoRestartPending && timeSinceRestart > 60000) { // 1 dakikadan uzun süredir restart yok
          debugPrint('[BackgroundRestart] 🔄 Setting auto-restart flag...');

          // Restart flag'i ayarla
          await prefs.setBool('background_service_auto_restart_pending', true);
          await prefs.setString('background_service_last_restart_reason', 'workmanager_watchdog');
          await prefs.setInt('background_service_last_restart_time', now);

          // Servisi başlatmayı dene (uygulama kapalıyken çalışmaz, ama flag set edildi)
          // Uygulama açıldığında main.dart ve ActiveStrategiesScreen restart yapacak
          debugPrint('[BackgroundRestart] ✅ Auto-restart flag set, waiting for app to open');
        } else if (autoRestartPending) {
          debugPrint('[BackgroundRestart] ℹ️ Auto-restart already pending');
        } else {
          debugPrint('[BackgroundRestart] ℹ️ Recent restart detected (${timeSinceRestart}ms ago), skipping');
        }
      } else {
        debugPrint('[BackgroundRestart] ✅ Service is running properly');

        // Son aktivite zamanını kontrol et (eğer varsa)
        final lastActivity = prefs.getInt('background_service_last_activity_time') ?? 0;
        final now = DateTime.now().millisecondsSinceEpoch;
        final inactiveDuration = now - lastActivity;

        if (lastActivity > 0 && inactiveDuration > 600000) { // 10 dakikadan uzun süredir aktivite yok
          debugPrint('[BackgroundRestart] ⚠️ Service frozen? (${inactiveDuration}ms inactive), setting restart flag...');
          await prefs.setBool('background_service_auto_restart_pending', true);
          await prefs.setString('background_service_last_restart_reason', 'workmanager_frozen_detection');
          await prefs.setInt('background_service_last_restart_time', now);

          // Servisi durdur (restart için)
          await FlutterForegroundTask.stopService();
        }
      }

      // 🧪 Test mode ise kendini yeniden schedule et
      if (isTestMode) {
        await Workmanager().registerOneOffTask(
          'test_watchdog_15s_${DateTime.now().millisecondsSinceEpoch}', // Unique ID
          'backgroundServiceWatchdog', // Task name
          initialDelay: const Duration(seconds: 15),
          constraints: Constraints(
            networkType: NetworkType.connected,
          ),
          tag: 'test_mode',
          inputData: {'tag': 'test_mode'},
        );
        debugPrint('[BackgroundRestart] 🧪 Next test watchdog scheduled in 15s');
      }

      return Future.value(true);
    } catch (e) {
      debugPrint('[BackgroundRestart] ❌ Task error: $e');
      return Future.value(false);
    }
  });
}
