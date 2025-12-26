import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'notification_service.dart';
import 'models.dart';
import 'strategy_engine.dart';
import 'error_handler.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:convert/convert.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'services/api_service_factory.dart';

@pragma('vm:entry-point')
void startCallback() {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterForegroundTask.setTaskHandler(BackgroundTaskHandler());
}

class BackgroundTaskHandler extends TaskHandler {
  NotificationService? _notificationService;
  Timer? _timer;
  Timer? _watchdogTimer; // 🆕 Servis sağlık kontrolü
  bool _isInitialized = false;
  DateTime? _lastActivityTime; // 🆕 Son aktivite zamanı
  int _consecutiveErrors = 0; // 🆕 Ardışık hata sayacı

  // ✅ YENİ: Çoklu strateji yönetimi
  List<ActiveStrategyConfig> _activeStrategies = [];
  final Map<String, List<CandleData>> _chartDataMap =
      {}; // Key: 'symbol-interval'
  final Map<String, int> _lastProcessedCandleTimestamps =
      {}; // Key: active strategy id
  final Map<String, int> _lastNotificationTimestamps =
      {}; // Key: active strategy id

  // Binance Trading değişkenleri (global ayarlar - fallback olarak kullanılır)
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  String? _apiKey;
  String? _secretKey;
  bool _isTestnet = true;
  bool _isTradingEnabled = false;

  // 🆕 DEPRECATED: Bu değerler artık strateji-spesifik TradingSettings'den okunacak
  // Sadece backward compatibility için tutulur
  double _globalTradeAmount = 100.0;
  String _globalTradingMode = 'long_only';

  // Symbol bilgileri cache (precision, min/max quantity vb.)
  final Map<String, Map<String, dynamic>> _symbolInfoCache = {};

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    print('[BackgroundTask] 🚀 Starting at ${timestamp.toIso8601String()}');

    try {
      // Notification service (critical olmayan, hata olursa devam et)
      try {
        _notificationService = NotificationService();
        await _notificationService!.initForBackground();
        print('[BackgroundTask] ✅ Notification service initialized');
      } catch (e, stackTrace) {
        print('[BackgroundTask] ⚠️ Notification service failed: $e');
        ErrorHandler.logError(
          'Notification service initialization failed',
          source: 'BackgroundTask.onStart',
          error: e,
          stackTrace: stackTrace,
        );
        // Notification olmadan devam et (kritik değil)
        _notificationService = null;
      }

      // Binance settings (critical olmayan)
      try {
        await _loadBinanceSettings();
      } catch (e, stackTrace) {
        print('[BackgroundTask] ⚠️ Binance settings load failed: $e');
        ErrorHandler.logError(
          'Binance settings load failed',
          source: 'BackgroundTask.onStart',
          error: e,
          stackTrace: stackTrace,
        );
        // Varsayılan ayarlarla devam et
      }

      // Active strategies (önemli ama kritik değil)
      try {
        await _loadActiveStrategies();
        if (_activeStrategies.isEmpty) {
          print('[BackgroundTask] ⚠️ No active strategies, service will wait');
        }
      } catch (e, stackTrace) {
        print('[BackgroundTask] ❌ Failed to load strategies: $e');
        ErrorHandler.logError(
          'Active strategies load failed',
          source: 'BackgroundTask.onStart',
          error: e,
          stackTrace: stackTrace,
        );
        _activeStrategies = [];
      }

      // Last processed timestamps
      try {
        await _loadLastProcessedTimestamps();
      } catch (e, stackTrace) {
        print('[BackgroundTask] ⚠️ Failed to load timestamps: $e');
        ErrorHandler.logError(
          'Timestamps load failed',
          source: 'BackgroundTask.onStart',
          error: e,
          stackTrace: stackTrace,
        );
        _lastProcessedCandleTimestamps.clear();
      }

      // Chart data initialization
      try {
        await _initializeAllChartData();
      } catch (e, stackTrace) {
        print('[BackgroundTask] ⚠️ Chart data init failed: $e');
        ErrorHandler.logError(
          'Chart data initialization failed',
          source: 'BackgroundTask.onStart',
          error: e,
          stackTrace: stackTrace,
        );
        // İlk iterasyonda tekrar denenecek
      }

      // Status info
      try {
        await _saveStatusInfo();
      } catch (e) {
        print('[BackgroundTask] ⚠️ Status save failed: $e');
        // Kritik değil, devam et
      }

      _isInitialized = true;
      _lastActivityTime = DateTime.now(); // 🆕 İlk aktivite zamanı
      print('[BackgroundTask] ✅ Service initialized successfully');

      // 🆕 Watchdog timer - Her 60 saniyede servis sağlığını kontrol et
      _watchdogTimer = Timer.periodic(const Duration(seconds: 60), (timer) async {
        _checkServiceHealth();
      });
      print('[BackgroundTask] 🐕 Watchdog timer started (60s interval)');

      // Periyodik kontrol - 30 saniye
      _timer = Timer.periodic(const Duration(seconds: 30), (timer) async {
        if (!_isInitialized) {
          print('[BackgroundTask] ⚠️ Not initialized, skipping');
          return;
        }

        // 🆕 Aktivite zamanını güncelle
        _lastActivityTime = DateTime.now();

        print(
          '[BackgroundTask] 🔍 Checking for signals for ${_activeStrategies.length} strategies...',
        );

        try {
          // 🆕 Başarılı işlem - hata sayacını sıfırla
          _consecutiveErrors = 0;
          // ✅ Eski strateji ID'lerini kaydet (temizleme için)
          final oldStrategyIds = _activeStrategies.map((s) => s.id).toSet();

          // Strateji listesini her döngüde yeniden yükle (dinamik değişiklikler için)
          await _loadActiveStrategies();

          // ✅ Yeni strateji ID'lerini al
          final newStrategyIds = _activeStrategies.map((s) => s.id).toSet();

          // ✅ Silinen stratejiler için temizlik yap
          final removedIds = oldStrategyIds.difference(newStrategyIds);
          for (final removedId in removedIds) {
            _lastProcessedCandleTimestamps.remove(removedId);
            _lastNotificationTimestamps.remove(removedId);
            print(
              '[BackgroundTask] 🧹 Cleaned up removed strategy: $removedId',
            );
          }

          // ✅ FIX: Eğer strateji silindiyse timestamp'leri de kaydet
          if (removedIds.isNotEmpty) {
            await _saveLastProcessedTimestamps();
          }

          // ✅ Kullanılmayan chart data'ları temizle
          // Sadece aktif stratejilerde kullanılan symbol-interval kombinasyonlarını tut
          final activeDataKeys = _activeStrategies
              .where((s) => s.isEnabled)
              .map((s) => '${s.symbol}-${s.interval}')
              .toSet();

          final keysToRemove = _chartDataMap.keys
              .where((key) => !activeDataKeys.contains(key))
              .toList();
          for (final key in keysToRemove) {
            _chartDataMap.remove(key);
            print('[BackgroundTask] 🧹 Removed unused chart data: $key');
          }

          // Tüm aktif stratejiler için döngü
          for (final strategyConfig in _activeStrategies) {
            if (!strategyConfig.isEnabled) {
              print(
                '[BackgroundTask] ⏩ Skipping disabled strategy: ${strategyConfig.name}',
              );
              continue;
            }

            print(
              '[BackgroundTask] 🔄 Processing strategy: ${strategyConfig.name}',
            );

            final dataKey =
                '${strategyConfig.symbol}-${strategyConfig.interval}';

            // Mum verilerini güncelle (safe wrapper ile)
            final fetchSuccess = await _fetchLatestCandlesSafe(
              strategyConfig.symbol,
              strategyConfig.interval,
            );

            if (!fetchSuccess) {
              print(
                '[BackgroundTask] ⚠️ Failed to fetch candles for $dataKey, skipping strategy',
              );
              continue; // Bu stratejiyi atla, bir sonraki iterasyonda tekrar dene
            }

            final chartData = _chartDataMap[dataKey];
            if (chartData == null || chartData.isEmpty) {
              print('[BackgroundTask] ⚠️ No chart data for $dataKey, skipping');
              continue;
            }

            // Stratejiyi çalıştır
            print(
              '[Background] 🔍 Strategy Type: ${strategyConfig.strategyType}',
            );
            print('[Background] 🔍 Parameters: ${strategyConfig.params}');
            print(
              '[Background] 🔍 User Code Length: ${strategyConfig.userStrategyCode?.length ?? 0}',
            );
            if (strategyConfig.userStrategyCode != null) {
              final codePreview = strategyConfig.userStrategyCode!.length > 100
                  ? strategyConfig.userStrategyCode!.substring(0, 100) + '...'
                  : strategyConfig.userStrategyCode!;
              print('[Background] 🔍 User Code Preview: $codePreview');
            }

            final config = StrategyConfig(
              strategyType: strategyConfig.strategyType,
              params: strategyConfig.params,
              customCode: strategyConfig.userStrategyCode, // 🔥 DSL kodunu ekle
            );

            // 🔧 FIX: Strateji tipine göre gerekli veri miktarını belirle
            // Karmaşık stratejiler (smart_adaptive, adaptive_trend) daha fazla veri gerektirir
            int requiredDataPoints =
                200; // Varsayılan (indikatör hesaplamaları için yeterli buffer)

            if (strategyConfig.strategyType == 'smart_adaptive' ||
                strategyConfig.strategyType == 'adaptive_trend' ||
                strategyConfig.strategyType == 'scalping_master') {
              requiredDataPoints =
                  300; // Çok sayıda indikatör kullanan stratejiler
            } else if (strategyConfig.strategyType == 'macd_rsi_adx' ||
                strategyConfig.strategyType == 'triple_ema' ||
                strategyConfig.strategyType == 'ema_ribbon') {
              requiredDataPoints = 200; // Orta seviye karmaşıklık
            } else if (strategyConfig.strategyType == 'test_super_fast_ema' ||
                strategyConfig.strategyType == 'test_price_change' ||
                strategyConfig.strategyType == 'test_every_candle') {
              // Test stratejileri için minimum veri (EMA için longPeriod + buffer)
              final longPeriod =
                  (strategyConfig.params['longPeriod'] as int?) ?? 7;
              requiredDataPoints = (longPeriod * 3).clamp(
                50,
                200,
              ); // EMA hesaplaması için yeterli
            }

            // ✅ FIX: Yeterli veri yoksa bu stratejiyi atla
            if (chartData.length < requiredDataPoints) {
              print(
                '[BackgroundTask] ⚠️ Yetersiz veri: ${chartData.length} < $requiredDataPoints (${strategyConfig.name}), atlanıyor',
              );
              continue;
            }

            // ✅ BASIT YAKLAŞIM: Tüm veriyi gönder, strateji kendi içinde filtreleme yapsın
            // İlk çalıştırma kontrolü sadece son mum timestamp'i için
            final lastProcessedTimestamp =
                _lastProcessedCandleTimestamps[strategyConfig.id];

            if (lastProcessedTimestamp != null) {
              // Yeni mum var mı kontrol et
              final lastCandleTimestamp = chartData.last.timestamp.millisecondsSinceEpoch;
              if (lastCandleTimestamp == lastProcessedTimestamp) {
                print(
                  '[BackgroundTask] ⏩ No new candles since last processing (${strategyConfig.name}), skipping',
                );
                continue; // Bu stratejiyi atla
              }
            }

            print(
              '[BackgroundTask] 📊 Strategy: ${strategyConfig.strategyType}, Total candles: ${chartData.length}',
            );

            List<StrategySignal> signals = [];
            try {
              signals = StrategyEngine.runStrategy(
                chartData,
                config,
              );
              print(
                '[BackgroundTask] 🔧 StrategyEngine.runStrategy returned ${signals.length} signals',
              );
              if (signals.isNotEmpty) {
                print(
                  '[BackgroundTask] 🔧 First signal: ${signals.first.type} @ ${signals.first.timestamp}, Last: ${signals.last.type} @ ${signals.last.timestamp}',
                );
              }
            } catch (e, stackTrace) {
              // Strateji çalıştırma hatası - logla
              ErrorHandler.logError(
                'Arkaplan strateji çalıştırma hatası: ${strategyConfig.name}',
                source: 'BackgroundTask',
                error: e,
                stackTrace: stackTrace,
                context: {
                  'strategyId': strategyConfig.id,
                  'strategyName': strategyConfig.name,
                  'strategyType': strategyConfig.strategyType,
                  'symbol': strategyConfig.symbol,
                  'interval': strategyConfig.interval,
                  'hasUserCode': strategyConfig.userStrategyCode != null,
                },
              );
              // Hata durumunda boş sinyal listesi ile devam et
              signals = [];
            }

            // 🚑 Fallback: test_every_candle sinyal üretmediyse son mum için BUY ekle
            if (signals.isEmpty &&
                strategyConfig.strategyType == 'test_every_candle' &&
                chartData.isNotEmpty) {
              final lastCandle = chartData.last;
              final slPercent =
                  (strategyConfig.params['slPercent'] as double?) ?? 1.0;
              final tpPercent =
                  (strategyConfig.params['tpPercent'] as double?) ?? 2.0;
              signals = [
                StrategySignal(
                  timestamp: lastCandle.timestamp.millisecondsSinceEpoch,
                  type: 'buy',
                  stopLoss: slPercent,
                  takeProfit: tpPercent,
                ),
              ];
              print(
                '[BackgroundTask] ⚙️ Fallback sinyal eklendi (test_every_candle)',
              );
            }

            if (signals.isNotEmpty) {
              // ✅ BASIT MANTIK: Son sinyal taze mi (son 1 dakika içinde) ve bildirilmemiş mi?
              final lastSignal = signals.last;
              final now = DateTime.now().millisecondsSinceEpoch;
              final signalAge = now - lastSignal.timestamp;
              final lastNotificationTimestamp =
                  _lastNotificationTimestamps[strategyConfig.id];

              // Log için son 2 mumun timestamp'ini hesapla
              final lastTwoCandlesForLog = chartData.length >= 2
                  ? chartData[chartData.length - 2].timestamp.millisecondsSinceEpoch
                  : chartData.last.timestamp.millisecondsSinceEpoch;

              print(
                '[BackgroundTask] 🔍 Signal check: signal=${lastSignal.timestamp}, age=${(signalAge / 1000 / 60).toStringAsFixed(1)}min, last2Candles=$lastTwoCandlesForLog, lastNotified=$lastNotificationTimestamp',
              );

              // ✅ Sinyal taze mi kontrol et
              // Servis ilk başladığında eski sinyalleri görmezden gel
              // Sadece son 2 MUM içindeki sinyalleri bildir
              final lastTwoCandlesTimestamp = chartData.length >= 2
                  ? chartData[chartData.length - 2].timestamp.millisecondsSinceEpoch
                  : chartData.last.timestamp.millisecondsSinceEpoch;

              final isFresh = lastSignal.timestamp >= lastTwoCandlesTimestamp;
              final notNotified = lastSignal.timestamp != lastNotificationTimestamp;

              if (isFresh && notNotified) {

                // Sinyalin ait olduğu mumu bul
                final signalCandleIndex = chartData.indexWhere(
                  (c) =>
                      c.timestamp.millisecondsSinceEpoch ==
                      lastSignal.timestamp,
                );

                // Eğer sinyalin mumu bulunamazsa, son mumu kullan
                final signalCandle = signalCandleIndex != -1
                    ? chartData[signalCandleIndex]
                    : chartData.last;

                final signalType = lastSignal.type.toUpperCase();
                final price = signalCandle.close;

                print(
                  '[BackgroundTask] 🚨 NEW SIGNAL: $signalType ${strategyConfig.symbol} @ \$${price.toStringAsFixed(2)} (${strategyConfig.name})',
                );

                if (_isTradingEnabled &&
                    _apiKey != null &&
                    _secretKey != null) {
                  print(
                    '[BackgroundTask] 💰 Trading enabled, executing order...',
                  );
                  try {
                    await _executeBinanceSignal(
                      signalType,
                      strategyConfig.symbol,
                      price,
                      strategyConfig:
                          strategyConfig, // 🆕 Strateji config'i gönder
                      stopLoss: lastSignal.stopLoss,
                      takeProfit: lastSignal.takeProfit,
                    );
                  } catch (e, stackTrace) {
                    // Trading hatası - logla
                    ErrorHandler.logError(
                      'Binance işlem hatası: $signalType ${strategyConfig.symbol}',
                      source: 'BackgroundTask',
                      error: e,
                      stackTrace: stackTrace,
                      context: {
                        'strategyId': strategyConfig.id,
                        'strategyName': strategyConfig.name,
                        'signalType': signalType,
                        'symbol': strategyConfig.symbol,
                        'price': price.toString(),
                      },
                    );
                  }
                }

                // ✅ FIX: Null-safe notification
                if (_notificationService != null) {
                  try {
                    await _notificationService!.showSignalNotification(
                      symbol: strategyConfig.symbol,
                      signalType: signalType,
                      price: price,
                      strategyName: strategyConfig.name,
                    );
                  } catch (e, stackTrace) {
                    print(
                      '[BackgroundTask] ⚠️ Failed to send notification: $e',
                    );
                    ErrorHandler.logError(
                      'Signal notification failed',
                      source: 'BackgroundTask',
                      error: e,
                      stackTrace: stackTrace,
                      context: {
                        'symbol': strategyConfig.symbol,
                        'signalType': signalType,
                      },
                    );
                  }
                } else {
                  print(
                    '[BackgroundTask] ⚠️ Notification service not available, skipping notification',
                  );
                }

                await _saveSignalToHistory(
                  signalType,
                  price,
                  strategyConfig.symbol,
                  strategyConfig.name,
                  strategyConfig.id, // Strateji ID'sini de kaydet
                );

                _lastNotificationTimestamps[strategyConfig.id] =
                    lastSignal.timestamp;
              } else {
                // Sinyal var ama bildirilmedi - neden?
                if (!isFresh) {
                  print(
                    '[BackgroundTask] ⏰ ${signals.length} signal(s) found but TOO OLD (${(signalAge / 1000 / 60).toStringAsFixed(1)}min ago) for ${strategyConfig.name}',
                  );
                } else if (!notNotified) {
                  print(
                    '[BackgroundTask] ℹ️ ${signals.length} signal(s) found but already notified for ${strategyConfig.name}',
                  );
                }
              }
            } else {
              print(
                '[BackgroundTask] ✓ No signals generated for ${strategyConfig.name}',
              );
            }

            // ✅ BASIT YAKLAŞIM: Her zaman son mumun timestamp'ini kaydet
            if (chartData.isNotEmpty) {
              _lastProcessedCandleTimestamps[strategyConfig.id] =
                  chartData.last.timestamp.millisecondsSinceEpoch;
              print(
                '[BackgroundTask] 📝 Updated last processed timestamp: ${chartData.last.timestamp.millisecondsSinceEpoch}',
              );
            }
          }

          // ✅ FIX: Timestamp'leri kaydet (servis yeniden başlatıldığında korunması için)
          await _saveLastProcessedTimestamps();

          // 🆕 Son aktivite zamanını kaydet (WorkManager watchdog için)
          try {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setInt('background_service_last_activity_time', DateTime.now().millisecondsSinceEpoch);
          } catch (e) {
            // Kritik değil, hata olursa es geç
          }

          // Her döngü sonunda genel durumu kaydet
          await _saveStatusInfo();
        } catch (e, stackTrace) {
          // 🆕 Ardışık hata sayacını artır
          _consecutiveErrors++;

          print('[BackgroundTask] ❌ Loop Error (consecutive: $_consecutiveErrors): $e');

          // Genel döngü hatası - kritik olarak logla
          ErrorHandler.logCritical(
            'Arkaplan servisi döngü hatası (ardışık: $_consecutiveErrors)',
            source: 'BackgroundTask',
            error: e,
            stackTrace: stackTrace,
          );

          // 🆕 Çok fazla ardışık hata varsa servisi yeniden başlat
          if (_consecutiveErrors >= 5) {
            print('[BackgroundTask] 💥 Too many consecutive errors ($_consecutiveErrors), triggering restart...');
            await _triggerServiceRestart('too_many_errors');
          }
          print('[BackgroundTask] ❌ Loop Error: $e');
          print(stackTrace);

          // ✅ FIX: Network hatası ise, servisi durdurma - bir sonraki döngüde tekrar deneyecek
          // Network hataları geçicidir ve UI'ı bloklamaz
          if (e.toString().contains('SocketException') ||
              e.toString().contains('TimeoutException') ||
              e.toString().contains('Unable to resolve host') ||
              e.toString().contains('Connection') ||
              e.toString().contains('Failed host lookup')) {
            print(
              '[BackgroundTask] ⚠️ Network hatası tespit edildi, bir sonraki döngüde tekrar denenecek',
            );
            // Kritik network hatası değil, servisi çalışır durumda tut
            // Kullanıcıya bildirim gönderme - çok fazla bildirim olmasın
          } else if (e.toString().contains('FormatException') ||
              e.toString().contains('TypeError') ||
              e.toString().contains('NoSuchMethodError')) {
            // ✅ FIX: Veri formatı hataları - servisi durdurma ama logla
            print(
              '[BackgroundTask] ⚠️ Veri formatı hatası, bir sonraki döngüde tekrar denenecek',
            );
            // Bu tür hatalar genellikle geçicidir (API yanıt formatı değişmiş olabilir)
          } else {
            // Diğer kritik hatalar - servisi durdurma ama logla
            print(
              '[BackgroundTask] ⚠️ Kritik hata, ancak servis çalışmaya devam edecek',
            );
            // ✅ FIX: Kritik hatalar için kullanıcıyı bilgilendir (sadece ilk sefer, rate limiting ile)
            // Rate limiting: Son 5 dakikada bildirim gönderilmediyse gönder
            try {
              final prefs = await SharedPreferences.getInstance();
              final lastErrorNotification =
                  prefs.getInt('last_error_notification_time') ?? 0;
              final now = DateTime.now().millisecondsSinceEpoch;
              if (now - lastErrorNotification > 300000) {
                // 5 dakika
                await _notificationService?.showErrorNotification(
                  title: '⚠️ Arkaplan Servisi Hatası',
                  message:
                      'Bir hata oluştu ancak servis çalışmaya devam ediyor.',
                  details: 'Lütfen hata loglarına bakın.',
                );
                await prefs.setInt('last_error_notification_time', now);
              }
            } catch (_) {
              // Notification gönderilemezse devam et
            }
          }
        }
      });

      print('[BackgroundTask] ✅ Timer started (30s interval)');
    } catch (e, stackTrace) {
      // Kritik başlangıç hatası - logla
      // Not: ErrorHandler burada çalışmayabilir (henüz initialize olmamış olabilir)
      print('[BackgroundTask] 💥 FATAL START ERROR: $e');
      print(stackTrace);
      _isInitialized = false;

      // ErrorHandler kullanmaya çalış (eğer initialize olmuşsa)
      try {
        ErrorHandler.logCritical(
          'Arkaplan servisi başlatma hatası',
          source: 'BackgroundTask',
          error: e,
          stackTrace: stackTrace,
        );

        // Kullanıcıyı bilgilendir (notification service varsa)
        try {
          await _notificationService?.showErrorNotification(
            title: '🚨 Arkaplan Servisi Hatası',
            message:
                'Arkaplan servisi başlatılamadı: ${e.toString().split('\n').first}',
            details: 'Servis yeniden başlatılmayı deneyecek.',
          );
        } catch (_) {
          // Notification gönderilemezse devam et
        }
      } catch (_) {
        // ErrorHandler çalışmıyorsa devam et
      }
    }
  }

  /// ✅ SharedPreferences'tan aktif strateji listesini yükle
  Future<void> _loadActiveStrategies() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final strategiesJson = prefs.getString('active_background_strategies');

      if (strategiesJson != null && strategiesJson.isNotEmpty) {
        final List<dynamic> decodedList = jsonDecode(strategiesJson);
        _activeStrategies = decodedList
            .map((json) => ActiveStrategyConfig.fromJson(json))
            .toList();
        print(
          '[BackgroundTask] 📋 Loaded ${_activeStrategies.length} active strategies.',
        );
      } else {
        _activeStrategies = [];
        print('[BackgroundTask] 📋 No active strategies found.');
      }
    } catch (e, stackTrace) {
      print('[BackgroundTask] ⚠️ Failed to load active strategies: $e');
      print(stackTrace);
      _activeStrategies = [];
    }
  }

  /// ✅ FIX: Son işlenen mum timestamp'lerini yükle
  Future<void> _loadLastProcessedTimestamps() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final timestampsJson = prefs.getString('last_processed_timestamps');

      if (timestampsJson != null && timestampsJson.isNotEmpty) {
        final Map<String, dynamic> decoded = jsonDecode(timestampsJson);
        _lastProcessedCandleTimestamps.clear();
        decoded.forEach((key, value) {
          if (value is int) {
            _lastProcessedCandleTimestamps[key] = value;
          }
        });
        print(
          '[BackgroundTask] 📋 Loaded ${_lastProcessedCandleTimestamps.length} timestamp entries.',
        );
      } else {
        print('[BackgroundTask] 📋 No saved timestamps found (first run).');
      }
    } catch (e, stackTrace) {
      print('[BackgroundTask] ⚠️ Failed to load timestamps: $e');
      print(stackTrace);
    }
  }

  /// ✅ FIX: Son işlenen mum timestamp'lerini kaydet
  Future<void> _saveLastProcessedTimestamps() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'last_processed_timestamps',
        jsonEncode(_lastProcessedCandleTimestamps),
      );
    } catch (e) {
      print('[BackgroundTask] ⚠️ Failed to save timestamps: $e');
    }
  }

  /// Tüm stratejiler için ilk mum verilerini çek
  Future<void> _initializeAllChartData() async {
    final uniqueDataKeys = _activeStrategies
        .where((s) => s.isEnabled)
        .map((s) => '${s.symbol}-${s.interval}')
        .toSet();

    for (final key in uniqueDataKeys) {
      final parts = key.split('-');
      final symbol = parts[0];
      final interval = parts[1];
      await _fetchChartData(symbol, interval);
    }
  }

  /// ✅ FIX: _fetchLatestCandles için güvenli wrapper
  /// Network veya diğer hatalar yakalanır, servis crash olmaz
  Future<bool> _fetchLatestCandlesSafe(String symbol, String interval) async {
    try {
      await _fetchLatestCandles(symbol, interval);
      return true;
    } catch (e, stackTrace) {
      print(
        '[BackgroundTask] ⚠️ Failed to fetch candles for $symbol-$interval: $e',
      );
      ErrorHandler.logError(
        'Failed to fetch latest candles',
        source: 'BackgroundTask._fetchLatestCandles',
        error: e,
        stackTrace: stackTrace,
        context: {'symbol': symbol, 'interval': interval},
      );
      return false;
    }
  }

  /// Arkaplan servisi durum bilgisini kaydet
  Future<void> _saveStatusInfo() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final statusList = _activeStrategies.map((strategy) {
        final dataKey = '${strategy.symbol}-${strategy.interval}';
        final chartData = _chartDataMap[dataKey];
        return {
          'id': strategy.id,
          'name': strategy.name,
          'strategyType': strategy.strategyType,
          'symbol': strategy.symbol,
          'interval': strategy.interval,
          'isEnabled': strategy.isEnabled,
          'params': strategy.params,
          'candleCount': chartData?.length ?? 0,
          'lastUpdate': DateTime.now().toIso8601String(),
          'lastCandleTime': (chartData?.isNotEmpty ?? false)
              ? chartData!.last.timestamp.toIso8601String()
              : null,
          'lastCandlePrice': (chartData?.isNotEmpty ?? false)
              ? chartData!.last.close.toStringAsFixed(2)
              : null,
        };
      }).toList();

      await prefs.setString(
        'background_status_info_list',
        jsonEncode(statusList),
      );
    } catch (e) {
      print('[BackgroundTask] ⚠️ Failed to save status info: $e');
    }
  }

  /// Binance'den ilk veriyi çek
  Future<void> _fetchChartData(String symbol, String interval) async {
    final dataKey = '$symbol-$interval';

    try {
      // ✅ API Service Factory kullan
      final apiService = await ApiServiceFactory.getService();
      // ✅ FIX: 500 mum yeterli (en kompleks stratejiler için bile)
      // Backtest ile tutarlı veri boyutu sağlar
      _chartDataMap[dataKey] = await apiService.fetchCandles(
        symbol,
        interval,
        500,
      );
      print(
        '[BackgroundTask] ✅ Initial data for $dataKey: ${_chartDataMap[dataKey]?.length} candles',
      );
    } catch (e, stackTrace) {
      // İlk veri çekme hatası - logla
      ErrorHandler.logError(
        'İlk mum verisi çekme hatası: $dataKey',
        source: 'BackgroundTask',
        error: e,
        stackTrace: stackTrace,
        context: {'symbol': symbol, 'interval': interval, 'dataKey': dataKey},
      );
      print('[BackgroundTask] ❌ Failed to fetch chart data for $dataKey: $e');
    }
  }

  /// Son mumları güncelle
  Future<void> _fetchLatestCandles(String symbol, String interval) async {
    // ✅ FIX: Smart adaptive gibi karmaşık stratejiler için daha fazla mum çek
    // 5 mum yeterli değil, özellikle veri gecikmesi veya gap olduğunda
    // 20 mum çekerek daha güvenli bir güncelleme sağla
    final dataKey = '$symbol-$interval';

    try {
      // ✅ API Service Factory kullan
      final apiService = await ApiServiceFactory.getService();
      final latestCandles = await apiService.fetchLatestCandles(
        symbol,
        interval,
        20,
      );

      final currentData = _chartDataMap[dataKey] ?? [];

      // ✅ FIX: Veri güncelleme mantığını iyileştir
      // Eğer currentData boşsa, tüm latestCandles'ı ekle
      if (currentData.isEmpty) {
        _chartDataMap[dataKey] = List<CandleData>.from(latestCandles);
      } else {
        // Mevcut veri varsa, yeni mumları ekle/güncelle
        for (var newCandle in latestCandles) {
          final index = currentData.indexWhere(
            (c) => c.timestamp == newCandle.timestamp,
          );
          if (index != -1) {
            // Mevcut mumu güncelle
            currentData[index] = newCandle;
          } else {
            // Yeni mum ekle
            currentData.add(newCandle);
          }
        }

        // Zaman sırasına göre sırala
        currentData.sort((a, b) => a.timestamp.compareTo(b.timestamp));

        // ✅ FIX: Duplicate timestamp'leri temizle (aynı timestamp'li mumlar olabilir)
        final uniqueCandles = <CandleData>[];
        int? lastTimestamp;
        for (var candle in currentData) {
          if (lastTimestamp == null ||
              candle.timestamp.millisecondsSinceEpoch != lastTimestamp) {
            uniqueCandles.add(candle);
            lastTimestamp = candle.timestamp.millisecondsSinceEpoch;
          }
        }

        // ✅ FIX: Gap kontrolü ve doldurma - Interval süresini hesapla ve gap'leri tespit et
        // Gap'leri basit interpolasyon ile doldur (indikatör hesaplamalarını korumak için)
        if (uniqueCandles.length > 1) {
          final intervalMs = BacktestTimeRange.parseIntervalToMilliseconds(
            interval,
          );
          final candlesWithGapsFilled = <CandleData>[];
          int gapCount = 0;
          int filledCount = 0;

          for (int i = 0; i < uniqueCandles.length; i++) {
            candlesWithGapsFilled.add(uniqueCandles[i]);

            // Son mum değilse, bir sonraki mumla arasındaki gap'i kontrol et
            if (i < uniqueCandles.length - 1) {
              final currentTimestamp =
                  uniqueCandles[i].timestamp.millisecondsSinceEpoch;
              final nextTimestamp =
                  uniqueCandles[i + 1].timestamp.millisecondsSinceEpoch;
              final expectedTimestamp = currentTimestamp + intervalMs;

              // Gap varsa (tolerans: interval'in %10'u)
              final tolerance = (intervalMs * 0.1).toInt();
              if ((nextTimestamp - expectedTimestamp).abs() > tolerance) {
                gapCount++;

                // Gap'i doldur (maksimum 10 mum boşluk doldurulur, daha fazlası veri sorunu işaretidir)
                final missingCandleCount =
                    ((nextTimestamp - expectedTimestamp) / intervalMs).floor();
                if (missingCandleCount > 0 && missingCandleCount <= 10) {
                  for (int j = 1; j <= missingCandleCount; j++) {
                    final fillTimestamp = DateTime.fromMillisecondsSinceEpoch(
                      currentTimestamp + (j * intervalMs),
                    );

                    // Basit interpolasyon: Önceki mumun close değerini kullan
                    final prevCandle = uniqueCandles[i];
                    final interpolatedCandle = CandleData(
                      fillTimestamp,
                      prevCandle.close, // open
                      prevCandle.close, // high
                      prevCandle.close, // low
                      prevCandle.close, // close (flat mum)
                    );

                    // Volume ve diğer indicators'ı kopyala (sıfır volume ile)
                    interpolatedCandle.indicators.addAll(prevCandle.indicators);
                    if (interpolatedCandle.indicators.containsKey('volume')) {
                      interpolatedCandle.indicators['volume'] =
                          0.0; // Gap mumunda volume yok
                    }

                    candlesWithGapsFilled.add(interpolatedCandle);
                    filledCount++;
                  }

                  if (gapCount <= 3) {
                    // İlk 3 gap'i detaylı logla
                    print(
                      '[BackgroundTask] 🔧 Gap dolduruldu: ${uniqueCandles[i].timestamp} -> ${uniqueCandles[i + 1].timestamp} ($missingCandleCount mum eklendi)',
                    );
                  }
                } else if (missingCandleCount > 10) {
                  // Çok fazla mum eksik, logla ama doldurma (veri sorunu olabilir)
                  print(
                    '[BackgroundTask] ⚠️ Büyük gap atlandı: ${uniqueCandles[i].timestamp} -> ${uniqueCandles[i + 1].timestamp} ($missingCandleCount mum eksik, maksimum 10 doldurulur)',
                  );
                }
              }
            }
          }

          if (gapCount > 0) {
            print(
              '[BackgroundTask] 📊 Gap analizi ($dataKey): $gapCount gap tespit edildi, $filledCount mum dolduruldu',
            );
          }

          // Gap-filled veriyi kullan
          uniqueCandles.clear();
          uniqueCandles.addAll(candlesWithGapsFilled);
        }

        // ✅ FIX: Maksimum 500 mum tut (stratejiler için yeterli, veri tutarsızlığını azaltır)
        // En kompleks stratejiler bile 200 mum yeterli, 500 güvenlik marjı ile
        if (uniqueCandles.length > 500) {
          _chartDataMap[dataKey] = uniqueCandles.sublist(
            uniqueCandles.length - 500,
          );
        } else {
          _chartDataMap[dataKey] = uniqueCandles;
        }
      }
    } catch (e, stackTrace) {
      // Güncel veri çekme hatası - logla (network hataları yaygın olabilir, warning)
      ErrorHandler.handleNetworkError(e, source: 'BackgroundTask');
      ErrorHandler.logWarning(
        'Güncel mum verisi çekme hatası: $dataKey',
        source: 'BackgroundTask',
        error: e,
      );
      print(
        '[BackgroundTask] ⚠️ Failed to fetch latest candles for $dataKey: $e',
      );
    }
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    // Kullanılmıyor
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isRetry) async {
    print(
      '[BackgroundTask] 🛑 Stopping at ${timestamp.toIso8601String()}, isRetry: $isRetry',
    );

    // ✅ Timer'ları durdur
    _timer?.cancel();
    _timer = null;
    _watchdogTimer?.cancel(); // 🆕 Watchdog timer'ı da durdur
    _watchdogTimer = null;
    _isInitialized = false;

    // ✅ Otomatik yeniden başlatma mekanizması
    // Eğer aktif stratejiler varsa ve servis beklenmedik şekilde durduysa, yeniden başlat
    if (!isRetry) {
      // Beklenmedik durma - otomatik restart dene
      try {
        final prefs = await SharedPreferences.getInstance();
        final strategiesJson = prefs.getString('active_background_strategies');

        if (strategiesJson != null && strategiesJson.isNotEmpty) {
          final List<dynamic> decodedList = jsonDecode(strategiesJson);
          final activeStrategies = decodedList
              .where((json) => json['isEnabled'] == true)
              .toList();

          if (activeStrategies.isNotEmpty) {
            // Aktif stratejiler var - otomatik restart zamanlaması kaydet
            final restartAttempts =
                prefs.getInt('background_service_restart_attempts') ?? 0;
            final lastRestartTime =
                prefs.getInt('background_service_last_restart_time') ?? 0;
            final now = DateTime.now().millisecondsSinceEpoch;

            // Rate limiting: Son 5 dakikada 3'ten fazla restart denemesi yapılmadıysa
            if (restartAttempts < 3 || (now - lastRestartTime) > 300000) {
              await prefs.setInt(
                'background_service_restart_attempts',
                restartAttempts + 1,
              );
              await prefs.setInt('background_service_last_restart_time', now);
              await prefs.setBool(
                'background_service_auto_restart_pending',
                true,
              );

              print(
                '[BackgroundTask] 🔄 Auto-restart scheduled (attempt ${restartAttempts + 1})',
              );

              // Servis durumu kaydet
              await prefs.setString(
                'background_service_status',
                'stopped_auto_restart_pending',
              );
            } else {
              print(
                '[BackgroundTask] ⚠️ Too many restart attempts, skipping auto-restart',
              );
              await prefs.setBool(
                'background_service_auto_restart_pending',
                false,
              );
              await prefs.setString(
                'background_service_status',
                'stopped_too_many_restarts',
              );
            }
          } else {
            // Aktif strateji yok - normal durma
            await prefs.setBool(
              'background_service_auto_restart_pending',
              false,
            );
            await prefs.setString(
              'background_service_status',
              'stopped_no_active_strategies',
            );
          }
        } else {
          // Aktif strateji yok - normal durma
          await prefs.setBool('background_service_auto_restart_pending', false);
          await prefs.setString(
            'background_service_status',
            'stopped_no_active_strategies',
          );
        }
      } catch (e) {
        print('[BackgroundTask] ⚠️ Failed to schedule auto-restart: $e');
      }
    }

    // ✅ Bellekteki verileri temizle
    _activeStrategies.clear();
    _chartDataMap.clear();
    // ✅ FIX: Timestamp'leri temizleme - servis yeniden başlatıldığında kullanılacak
    // _lastProcessedCandleTimestamps.clear();
    // _lastNotificationTimestamps.clear();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('background_status_info_list');
      // ✅ FIX: Timestamp'leri SADECE servis tamamen durduruluyorsa temizle
      // Not: Servis yeniden başlatılırken (isRetry=true) timestamp'leri korumak istiyoruz
      // ama burada isRetry kontrolü yok, çünkü timestamp'ler artık kalıcı olmalı
      // Sadece kullanıcı servisi manuel olarak durdurduğunda temizlenecek
      // await prefs.remove('last_processed_timestamps'); // Artık kalıcı olmalı
      print('[BackgroundTask] ✅ Status info cleared and memory cleaned');
    } catch (e) {
      print('[BackgroundTask] ⚠️ Failed to clear status info: $e');
    }
  }

  @override
  void onNotificationButtonPressed(String id) {
    print('[BackgroundTask] 🔘 Button pressed: $id');
  }

  @override
  void onNotificationPressed() {
    print('[BackgroundTask] 👆 Notification tapped');
    FlutterForegroundTask.launchApp("/");
  }

  // 🆕 Servis sağlık kontrolü (watchdog)
  Future<void> _checkServiceHealth() async {
    if (!_isInitialized) {
      print('[BackgroundTask] 🐕 Watchdog: Service not initialized, skipping health check');
      return;
    }

    try {
      final now = DateTime.now();
      final lastActivity = _lastActivityTime;

      if (lastActivity == null) {
        print('[BackgroundTask] 🐕 Watchdog: No activity recorded yet');
        return;
      }

      final inactiveDuration = now.difference(lastActivity);

      print('[BackgroundTask] 🐕 Watchdog: Last activity ${inactiveDuration.inSeconds}s ago, consecutive errors: $_consecutiveErrors');

      // Eğer 5 dakikadan fazla aktivite yoksa ve stratejiler varsa, sorun var demektir
      if (inactiveDuration.inMinutes > 5 && _activeStrategies.isNotEmpty) {
        print('[BackgroundTask] 🐕 Watchdog: Service appears frozen (${inactiveDuration.inMinutes} min inactive), triggering restart...');
        await _triggerServiceRestart('watchdog_timeout');
      }

      // Ardışık hata kontrolü
      if (_consecutiveErrors >= 3) {
        print('[BackgroundTask] 🐕 Watchdog: Too many consecutive errors ($_consecutiveErrors), service may be unhealthy');
      }

      // Strateji kontrolü
      if (_activeStrategies.isNotEmpty && _chartDataMap.isEmpty) {
        print('[BackgroundTask] 🐕 Watchdog: Active strategies but no chart data, possible initialization issue');
      }

    } catch (e) {
      print('[BackgroundTask] 🐕 Watchdog: Health check error: $e');
    }
  }

  // 🆕 Servisi yeniden başlatmayı tetikle
  Future<void> _triggerServiceRestart(String reason) async {
    print('[BackgroundTask] 🔄 Triggering service restart (reason: $reason)');

    try {
      final prefs = await SharedPreferences.getInstance();

      // Restart sebebini kaydet
      await prefs.setString('background_service_last_restart_reason', reason);
      await prefs.setInt('background_service_last_restart_time', DateTime.now().millisecondsSinceEpoch);

      // Restart pending flag
      await prefs.setBool('background_service_auto_restart_pending', true);

      // Servisi durdur - onDestroy'da otomatik restart olacak
      await FlutterForegroundTask.stopService();
    } catch (e) {
      print('[BackgroundTask] ❌ Failed to trigger restart: $e');
    }
  }

  /// Sinyali SharedPreferences'a kaydet
  Future<void> _saveSignalToHistory(
    String signalType,
    double price,
    String symbol,
    String strategyName,
    String activeStrategyId,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final signal = BackgroundSignal(
        timestamp: DateTime.now(),
        type: signalType,
        price: price,
        symbol: symbol,
        strategyName:
            strategyName, // UI'da kolay gösterim için ismi hala tutuyoruz
      );

      // Sinyal geçmişini strateji ID'sine göre ayır
      final historyKey = 'background_signals_$activeStrategyId';
      final signalsJson = prefs.getStringList(historyKey) ?? [];
      signalsJson.insert(0, jsonEncode(signal.toJson()));

      if (signalsJson.length > 50) {
        signalsJson.removeRange(50, signalsJson.length);
      }

      await prefs.setStringList(historyKey, signalsJson);
      print(
        '[BackgroundTask] ✅ Signal for $strategyName ($activeStrategyId) saved to history.',
      );
    } catch (e) {
      print('[BackgroundTask] ❌ Error saving signal: $e');
    }
  }

  // ... (Binance Trading Metodları aynı kalabilir, aşağıya kopyalanacak)
  // ... (Bu metodlar stratejiye özel değil, genel Binance hesabını kullanır)

  /// Binance ayarlarını yükle
  Future<void> _loadBinanceSettings() async {
    try {
      _apiKey = await _secureStorage.read(key: 'binance_api_key');
      _secretKey = await _secureStorage.read(key: 'binance_secret_key');

      final testnetStr = await _secureStorage.read(key: 'binance_testnet');
      if (testnetStr != null) {
        _isTestnet = testnetStr == 'true';
      }

      // 🆕 Global fallback değerler (eskiden kullanılıyordu, artık sadece backward compatibility)
      final tradeAmountStr = await _secureStorage.read(
        key: 'binance_trade_amount',
      );
      if (tradeAmountStr != null) {
        _globalTradeAmount = double.tryParse(tradeAmountStr) ?? 100.0;
      }

      final tradingModeStr = await _secureStorage.read(
        key: 'binance_trading_mode',
      );
      if (tradingModeStr != null) {
        _globalTradingMode = tradingModeStr;
      }

      final tradingEnabledStr = await _secureStorage.read(
        key: 'binance_trading_enabled',
      );
      if (tradingEnabledStr != null) {
        _isTradingEnabled = tradingEnabledStr == 'true';
      }

      print('[BackgroundTask] 💰 Binance Settings Loaded:');
      print('  - Trading Enabled: $_isTradingEnabled');
      print('  - API Configured: ${_apiKey != null && _secretKey != null}');
      print('  - Testnet: $_isTestnet');
      print('  - Global Trade Amount (fallback): $_globalTradeAmount USDT');
      print('  - Global Trading Mode (fallback): $_globalTradingMode');
      print(
        '  - NOTE: Strategies will use their own TradingSettings if configured',
      );
    } catch (e) {
      print('[BackgroundTask] ⚠️ Failed to load Binance settings: $e');
    }
  }

  /// Binance sinyalini çalıştır (BUY/SELL)
  Future<Map<String, dynamic>?> _executeBinanceSignal(
    String signalType,
    String symbol,
    double price, {
    required ActiveStrategyConfig strategyConfig, // 🆕 Strateji config zorunlu
    double? stopLoss,
    double? takeProfit,
  }) async {
    try {
      // 🆕 Strateji-spesifik trading ayarlarını al (yoksa fallback değerleri kullan)
      final tradingSettings = strategyConfig.tradingSettings;
      final tradeAmount = tradingSettings?.tradeAmount ?? _globalTradeAmount;
      final tradingMode = tradingSettings?.tradingMode ?? _globalTradingMode;
      final autoTrade = tradingSettings?.autoTrade ?? true;

      // Auto trade devre dışıysa göz ardı et
      if (!autoTrade) {
        print(
          '[BackgroundTask] ⚠️ Sinyal göz ardı edildi (${strategyConfig.name}: autoTrade=false)',
        );
        return null;
      }

      print('[BackgroundTask] 📊 Trading Settings for ${strategyConfig.name}:');
      print('  - Trade Amount: $tradeAmount USDT');
      print('  - Trading Mode: $tradingMode');
      print('  - Leverage: ${tradingSettings?.leverage ?? "None"}');

      // Trading mode kontrolü
      if (signalType == 'BUY' && tradingMode == 'short_only') {
        print(
          '[BackgroundTask] ⚠️ BUY sinyali göz ardı edildi (mode: short_only)',
        );
        return null;
      }
      if (signalType == 'SELL' && tradingMode == 'long_only') {
        print(
          '[BackgroundTask] ⚠️ SELL sinyali göz ardı edildi (mode: long_only)',
        );
        return null;
      }

      // 🆕 ÖNCE: Mevcut pozisyonları kontrol et
      final positions = await _getCurrentPositions(symbol);
      print('[BackgroundTask] 📊 Mevcut pozisyonlar: $positions');

      // Pozisyon yönlerini tespit et
      bool hasLongPosition =
          positions['long'] != null && positions['long']! > 0;
      bool hasShortPosition =
          positions['short'] != null && positions['short']! < 0;

      // 🆕 Hedge mode için positionSide belirle
      String positionSide;
      if (signalType == 'BUY') {
        positionSide = 'LONG'; // BUY = Long pozisyon

        // Zaten Long varsa göz ardı et
        if (hasLongPosition) {
          print(
            '[BackgroundTask] ⚠️ Zaten Long pozisyon var, yeni BUY sinyali göz ardı edildi',
          );
          return {'action': 'ignored', 'reason': 'already_long'};
        }

        // Short varsa önce kapat
        if (hasShortPosition) {
          print('[BackgroundTask] 🔄 Short pozisyon kapatılıyor...');
          await _closePosition(symbol, 'SHORT', positions['short']!);
          print('[BackgroundTask] ✅ Short pozisyon kapatıldı');
        }
      } else {
        positionSide = 'SHORT'; // SELL = Short pozisyon

        // Zaten Short varsa göz ardı et
        if (hasShortPosition) {
          print(
            '[BackgroundTask] ⚠️ Zaten Short pozisyon var, yeni SELL sinyali göz ardı edildi',
          );
          return {'action': 'ignored', 'reason': 'already_short'};
        }

        // Long varsa önce kapat
        if (hasLongPosition) {
          print('[BackgroundTask] 🔄 Long pozisyon kapatılıyor...');
          await _closePosition(symbol, 'LONG', positions['long']!);
          print('[BackgroundTask] ✅ Long pozisyon kapatıldı');
        }
      }

      // 🆕 Ana order gönder (artık temiz durum)
      print('[BackgroundTask] ✅ Yeni $positionSide pozisyon açılıyor...');
      final mainOrder = await _placeBinanceOrder(
        symbol: symbol,
        side: signalType,
        type: 'MARKET',
        positionSide: positionSide,
        tradeAmount: tradeAmount, // 🆕 Strateji-spesifik trade amount
        leverage: tradingSettings?.leverage?.toInt(), // 🆕 Leverage ayarı
      );

      if (mainOrder == null) {
        return null;
      }

      // 🆕 SL/TP varsa onları da koy
      if (stopLoss != null || takeProfit != null) {
        // DSL'den gelen SL/TP değerleri yüzde olarak geliyor; borsa emri için fiyat hesapla
        double? slPrice;
        double? tpPrice;

        if (stopLoss != null) {
          final slPercent = stopLoss;
          slPrice = positionSide == 'LONG'
              ? price * (1 - slPercent / 100)
              : price * (1 + slPercent / 100);
          if (slPrice <= 0) {
            slPrice = price * 0.99; // Güvenlik için minimum pozitif değer
          }
        }

        if (takeProfit != null) {
          final tpPercent = takeProfit;
          tpPrice = positionSide == 'LONG'
              ? price * (1 + tpPercent / 100)
              : price * (1 - tpPercent / 100);
          if (tpPrice <= 0) {
            tpPrice = price * 1.01; // Güvenlik için minimum pozitif değer
          }
        }

        await _placeStopLossTakeProfit(
          symbol: symbol,
          positionSide: positionSide,
          stopLoss: slPrice,
          takeProfit: tpPrice,
          isHedgeMode: tradingMode == 'both',
        );
      }

      return mainOrder;
    } catch (e) {
      print('[BackgroundTask] ❌ Binance signal execution failed: $e');
      return null;
    }
  }

  /// Binance order yerme
  Future<Map<String, dynamic>?> _placeBinanceOrder({
    required String symbol,
    required String side,
    required String type,
    String positionSide = 'LONG', // 🆕 Default LONG
    required double tradeAmount, // 🆕 Strateji-spesifik trade amount
    int? leverage, // 🆕 Kaldıraç (opsiyonel)
  }) async {
    try {
      final baseUrl = _isTestnet
          ? 'https://testnet.binancefuture.com'
          : 'https://fapi.binance.com';

      // ✅ Symbol bilgilerini al (precision, lot size vb.)
      final symbolInfo = await _getSymbolInfo(symbol, baseUrl);
      if (symbolInfo == null) {
        throw Exception('Symbol bilgisi alınamadı: $symbol');
      }

      // ✅ Leverage ayarla (eğer belirtilmişse)
      if (leverage != null && leverage > 0) {
        try {
          await _setLeverage(symbol, leverage, baseUrl);
          print('[BackgroundTask] ✅ Leverage ayarlandı: ${leverage}x');
        } catch (e) {
          print(
            '[BackgroundTask] ⚠️ Leverage ayarlama hatası (devam ediliyor): $e',
          );
          // Leverage hatası işlemi durdurmasın, devam et
        }
      }

      // Fiyat al
      final currentPrice = await _getCurrentPrice(symbol, baseUrl);
      if (currentPrice <= 0) {
        throw Exception('Geçersiz fiyat: $currentPrice');
      }

      // ✅ Quantity hesapla (leverage dahil!)
      final effectiveLeverage = leverage ?? 1;
      final totalNotional = tradeAmount * effectiveLeverage;

      // ⚠️ Binance minimum notional kontrolü (20 USDT)
      const minNotional = 20.0;
      if (totalNotional < minNotional) {
        throw Exception(
          'Binance Futures minimum işlem tutarı $minNotional USDT\'dir.\n'
          'Mevcut: ${totalNotional.toStringAsFixed(2)} USDT (Trade Amount: $tradeAmount × Leverage: ${effectiveLeverage}x)\n'
          'Lütfen Trade Amount değerini artırın veya kaldıracı yükseltin.',
        );
      }

      double quantity = totalNotional / currentPrice;

      // ✅ Quantity'yi dinamik olarak formatla (symbol kurallarına göre)
      final quantityStr = _formatQuantity(quantity, symbolInfo);

      print('[BackgroundTask] 📊 Order Details:');
      print('  - Symbol: $symbol');
      print('  - Side: $side');
      print('  - Type: $type');
      print('  - Position Side: $positionSide');
      print('  - Leverage: ${effectiveLeverage}x');
      print('  - Price: \$${currentPrice.toStringAsFixed(2)}');
      print(
        '  - Quantity: $quantityStr (original: ${quantity.toStringAsFixed(6)})',
      );
      print('  - Trade Amount: $tradeAmount USDT');
      print('  - Total Notional: ${totalNotional.toStringAsFixed(2)} USDT');
      print(
        '  - Precision: ${symbolInfo['quantityPrecision']}, MinQty: ${symbolInfo['minQty']}, StepSize: ${symbolInfo['stepSize']}',
      );

      // Parametreler
      final params = <String, String>{
        'symbol': symbol,
        'side': side,
        'type': type,
        'quantity': quantityStr,
        'positionSide': positionSide,
        'timestamp': DateTime.now().millisecondsSinceEpoch.toString(),
        'recvWindow': '5000',
      };

      // İmza oluştur
      final queryString = params.entries
          .map((e) => '${e.key}=${e.value}')
          .join('&');
      final signature = _generateSignature(queryString);
      final url = '$baseUrl/fapi/v1/order?$queryString&signature=$signature';

      // POST request
      final response = await http
          .post(
            Uri.parse(url),
            headers: {
              'X-MBX-APIKEY': _apiKey!,
              'Content-Type': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        print(
          '[BackgroundTask] ✅ Order placed successfully: ${result['orderId']}',
        );
        return result;
      } else {
        final error = jsonDecode(response.body);
        print('[BackgroundTask] ❌ Order failed: ${error['msg']}');
        return null;
      }
    } catch (e) {
      print('[BackgroundTask] ❌ Order error: $e');
      return null;
    }
  }

  /// Leverage ayarla
  Future<void> _setLeverage(String symbol, int leverage, String baseUrl) async {
    final params = <String, String>{
      'symbol': symbol,
      'leverage': leverage.toString(),
      'timestamp': DateTime.now().millisecondsSinceEpoch.toString(),
      'recvWindow': '5000',
    };

    final queryString = params.entries
        .map((e) => '${e.key}=${e.value}')
        .join('&');
    final signature = _generateSignature(queryString);
    final url = '$baseUrl/fapi/v1/leverage?$queryString&signature=$signature';

    final response = await http
        .post(
          Uri.parse(url),
          headers: {
            'X-MBX-APIKEY': _apiKey!,
            'Content-Type': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 5));

    if (response.statusCode != 200) {
      final error = jsonDecode(response.body);
      throw Exception('Leverage ayarlama hatası: ${error['msg']}');
    }
  }

  /// Mevcut fiyatı al
  Future<double> _getCurrentPrice(String symbol, String baseUrl) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/fapi/v1/ticker/price?symbol=$symbol'))
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return double.parse(data['price'].toString());
      }
      return 0.0;
    } catch (e) {
      print('[BackgroundTask] ⚠️ Price fetch error: $e');
      return 0.0;
    }
  }

  /// Symbol bilgilerini al (precision, lot size vb.)
  Future<Map<String, dynamic>?> _getSymbolInfo(
    String symbol,
    String baseUrl,
  ) async {
    // Cache'de varsa direkt döndür
    if (_symbolInfoCache.containsKey(symbol)) {
      return _symbolInfoCache[symbol];
    }

    try {
      // ✅ FIX: Tüm sembolleri çek, sonra filtrele
      // ?symbol=X parametresi bazen doğru çalışmıyor
      final response = await http
          .get(Uri.parse('$baseUrl/fapi/v1/exchangeInfo'))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final symbols = data['symbols'] as List;

        // ✅ İstenen sembolü bul
        final symbolData = symbols.firstWhere(
          (s) => s['symbol'] == symbol,
          orElse: () => null,
        );

        if (symbolData == null) {
          print('[BackgroundTask] ⚠️ Symbol bilgisi bulunamadı: $symbol');
          return null;
        }

        // LOT_SIZE filter'ını bul
        final filters = symbolData['filters'] as List;
        final lotSizeFilter = filters.firstWhere(
          (f) => f['filterType'] == 'LOT_SIZE',
          orElse: () => null,
        );

        // PRICE_FILTER'ı bul
        final priceFilter = filters.firstWhere(
          (f) => f['filterType'] == 'PRICE_FILTER',
          orElse: () => null,
        );

        final info = {
          'quantityPrecision': symbolData['quantityPrecision'] ?? 3,
          'pricePrecision': symbolData['pricePrecision'] ?? 2,
          'minQty': lotSizeFilter != null
              ? double.parse(lotSizeFilter['minQty'].toString())
              : 0.001,
          'maxQty': lotSizeFilter != null
              ? double.parse(lotSizeFilter['maxQty'].toString())
              : 1000000.0,
          'stepSize': lotSizeFilter != null
              ? double.parse(lotSizeFilter['stepSize'].toString())
              : 0.001,
          'minPrice': priceFilter != null
              ? double.parse(priceFilter['minPrice'].toString())
              : 0.01,
          'maxPrice': priceFilter != null
              ? double.parse(priceFilter['maxPrice'].toString())
              : 1000000.0,
          'tickSize': priceFilter != null
              ? double.parse(priceFilter['tickSize'].toString())
              : 0.01,
        };

        // Cache'e kaydet
        _symbolInfoCache[symbol] = info;

        print(
          '[BackgroundTask] 📋 Symbol info loaded: $symbol -> qtyPrecision: ${info['quantityPrecision']}, minQty: ${info['minQty']}, stepSize: ${info['stepSize']}',
        );

        return info;
      } else {
        print(
          '[BackgroundTask] ⚠️ Exchange info hatası: ${response.statusCode}',
        );
        return null;
      }
    } catch (e) {
      print('[BackgroundTask] ⚠️ Symbol info alma hatası: $e');
      return null;
    }
  }

  /// Quantity'yi symbol kurallarına göre düzenle
  String _formatQuantity(double quantity, Map<String, dynamic> symbolInfo) {
    final precision = symbolInfo['quantityPrecision'] as int;
    final stepSize = symbolInfo['stepSize'] as double;
    final minQty = symbolInfo['minQty'] as double;
    final maxQty = symbolInfo['maxQty'] as double;

    // Quantity'yi stepSize'a yuvarla
    double adjustedQty = (quantity / stepSize).floor() * stepSize;

    // Min/max kontrolü
    if (adjustedQty < minQty) {
      adjustedQty = minQty;
      print('[BackgroundTask] ⚠️ Quantity minQty\'ye ayarlandı: $adjustedQty');
    }

    if (adjustedQty > maxQty) {
      adjustedQty = maxQty;
      print('[BackgroundTask] ⚠️ Quantity maxQty\'ye ayarlandı: $adjustedQty');
    }

    // Precision'a göre formatla
    String formatted = adjustedQty.toStringAsFixed(precision);

    // Sondaki gereksiz sıfırları temizle
    if (formatted.contains('.')) {
      formatted = formatted.replaceAll(RegExp(r'0+$'), '');
      formatted = formatted.replaceAll(RegExp(r'\.$'), '');
    }

    // Eğer boş kaldıysa minQty kullan
    if (formatted.isEmpty ||
        formatted == '0' ||
        double.tryParse(formatted) == 0) {
      formatted = minQty.toString();
    }

    return formatted;
  }

  /// HMAC SHA256 imza oluştur
  String _generateSignature(String queryString) {
    final key = utf8.encode(_secretKey!);
    final bytes = utf8.encode(queryString);
    final hmac = Hmac(sha256, key);
    final digest = hmac.convert(bytes);
    return hex.encode(digest.bytes);
  }

  /// 🆕 Stop Loss ve Take Profit koy
  Future<void> _placeStopLossTakeProfit({
    required String symbol,
    required String positionSide,
    double? stopLoss,
    double? takeProfit,
    bool isHedgeMode = false,
  }) async {
    try {
      final baseUrl = _isTestnet
          ? 'https://testnet.binancefuture.com'
          : 'https://fapi.binance.com';

      // Mevcut pozisyon miktarını al (hedge/both mode için side'a göre)
      final positions = await _getCurrentPositions(symbol);
      final positionQty = positionSide == 'LONG'
          ? (positions['long'] ?? 0).abs()
          : (positions['short'] ?? 0).abs();

      if (positionQty <= 0) {
        print(
          '[BackgroundTask] ⚠️ SL/TP koyulmadı: pozisyon bulunamadı (${positionSide})',
        );
        return;
      }

      // Quantity'yi string formatla (Binance LOT kurallarına uygun olmalı)
      final symbolInfo = await _getSymbolInfo(symbol, baseUrl);
      if (symbolInfo == null) {
        throw Exception('Symbol info bulunamadı: $symbol');
      }
      final qtyStr = _formatQuantity(positionQty, symbolInfo);

      // Stop Loss koy (Algo Conditional STOP_MARKET)
      if (stopLoss != null) {
        // Fiyat precision'a göre formatla (triggerPrice)
        final pricePrecision = symbolInfo['pricePrecision'] as int;
        final triggerPriceStr = stopLoss.toStringAsFixed(pricePrecision);

        print('[BackgroundTask] 🛡️ Stop Loss koyuluyor: \$$triggerPriceStr');

        // Long pozisyon için SELL, Short için BUY
        final slSide = positionSide == 'LONG' ? 'SELL' : 'BUY';

        final slParams = <String, String>{
          'algoType': 'CONDITIONAL',
          'symbol': symbol,
          'side': slSide,
          'type': 'STOP_MARKET', // Market order when triggerPrice is hit
          'triggerPrice': triggerPriceStr,
          'workingType': 'MARK_PRICE',
          'quantity': qtyStr,
          'timestamp': DateTime.now().millisecondsSinceEpoch.toString(),
          'recvWindow': '5000',
        };
        if (isHedgeMode) {
          slParams['positionSide'] = positionSide;
        }

        final slQueryString = slParams.entries
            .map((e) => '${e.key}=${e.value}')
            .join('&');
        final slSignature = _generateSignature(slQueryString);
        final slUrl =
            '$baseUrl/fapi/v1/algoOrder?$slQueryString&signature=$slSignature';

        final slResponse = await http
            .post(
              Uri.parse(slUrl),
              headers: {
                'X-MBX-APIKEY': _apiKey!,
                'Content-Type': 'application/json',
              },
            )
            .timeout(const Duration(seconds: 10));

        if (slResponse.statusCode == 200) {
          final result = jsonDecode(slResponse.body);
          print(
            '[BackgroundTask] ✅ Stop Loss kondu: Order ID ${result['orderId']}',
          );
        } else {
          final error = jsonDecode(slResponse.body);
          print('[BackgroundTask] ⚠️ Stop Loss hatası: ${error['msg']}');
        }
      }

      // Take Profit koy (Algo Conditional TAKE_PROFIT_MARKET)
      if (takeProfit != null) {
        // Fiyat precision'a göre formatla (triggerPrice)
        final pricePrecision = symbolInfo['pricePrecision'] as int;
        final triggerPriceStr = takeProfit.toStringAsFixed(pricePrecision);

        print('[BackgroundTask] 🎯 Take Profit koyuluyor: \$$triggerPriceStr');

        // Long pozisyon için SELL, Short için BUY
        final tpSide = positionSide == 'LONG' ? 'SELL' : 'BUY';

        final tpParams = <String, String>{
          'algoType': 'CONDITIONAL',
          'symbol': symbol,
          'side': tpSide,
          'type': 'TAKE_PROFIT_MARKET', // Market order when triggerPrice is hit
          'triggerPrice': triggerPriceStr,
          'workingType': 'MARK_PRICE',
          'quantity': qtyStr,
          'timestamp': DateTime.now().millisecondsSinceEpoch.toString(),
          'recvWindow': '5000',
        };
        if (isHedgeMode) {
          tpParams['positionSide'] = positionSide;
        }

        final tpQueryString = tpParams.entries
            .map((e) => '${e.key}=${e.value}')
            .join('&');
        final tpSignature = _generateSignature(tpQueryString);
        final tpUrl =
            '$baseUrl/fapi/v1/algoOrder?$tpQueryString&signature=$tpSignature';

        final tpResponse = await http
            .post(
              Uri.parse(tpUrl),
              headers: {
                'X-MBX-APIKEY': _apiKey!,
                'Content-Type': 'application/json',
              },
            )
            .timeout(const Duration(seconds: 10));

        if (tpResponse.statusCode == 200) {
          final result = jsonDecode(tpResponse.body);
          print(
            '[BackgroundTask] ✅ Take Profit kondu: Order ID ${result['orderId']}',
          );
        } else {
          final error = jsonDecode(tpResponse.body);
          print('[BackgroundTask] ⚠️ Take Profit hatası: ${error['msg']}');
        }
      }
    } catch (e) {
      print('[BackgroundTask] ❌ SL/TP koyma hatası: $e');
    }
  }

  /// 🆕 Mevcut pozisyonları al (Hedge Mode için)
  Future<Map<String, double?>> _getCurrentPositions(String symbol) async {
    try {
      final baseUrl = _isTestnet
          ? 'https://testnet.binancefuture.com'
          : 'https://fapi.binance.com';

      final params = <String, String>{
        'timestamp': DateTime.now().millisecondsSinceEpoch.toString(),
        'recvWindow': '5000',
      };

      final queryString = params.entries
          .map((e) => '${e.key}=${e.value}')
          .join('&');
      final signature = _generateSignature(queryString);
      final url =
          '$baseUrl/fapi/v2/positionRisk?$queryString&signature=$signature';

      final response = await http
          .get(
            Uri.parse(url),
            headers: {
              'X-MBX-APIKEY': _apiKey!,
              'Content-Type': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> positions = jsonDecode(response.body);

        // Bu symbol için pozisyonları bul
        double? longPosition;
        double? shortPosition;

        for (var pos in positions) {
          if (pos['symbol'] == symbol) {
            final positionAmt = double.parse(pos['positionAmt'].toString());
            final positionSide = pos['positionSide'].toString();

            if (positionSide == 'LONG') {
              longPosition = positionAmt;
            } else if (positionSide == 'SHORT') {
              shortPosition = positionAmt;
            }
          }
        }

        return {'long': longPosition, 'short': shortPosition};
      } else {
        print(
          '[BackgroundTask] ⚠️ Pozisyon sorgulanamadı: ${response.statusCode}',
        );
        return {'long': null, 'short': null};
      }
    } catch (e) {
      print('[BackgroundTask] ❌ Pozisyon sorgulama hatası: $e');
      return {'long': null, 'short': null};
    }
  }

  /// 🆕 Pozisyonu kapat
  Future<void> _closePosition(
    String symbol,
    String positionSide,
    double positionAmount,
  ) async {
    try {
      final baseUrl = _isTestnet
          ? 'https://testnet.binancefuture.com'
          : 'https://fapi.binance.com';

      // ✅ Symbol bilgilerini al
      final symbolInfo = await _getSymbolInfo(symbol, baseUrl);
      if (symbolInfo == null) {
        throw Exception('Symbol bilgisi alınamadı: $symbol');
      }

      // Long pozisyon kapatmak için SELL, Short için BUY
      final side = positionSide == 'LONG' ? 'SELL' : 'BUY';

      // Pozisyon miktarını mutlak değere çevir (Short pozisyonlar negatif gelir)
      final absQuantity = positionAmount.abs();

      // ✅ Quantity'yi dinamik olarak formatla
      final quantityStr = _formatQuantity(absQuantity, symbolInfo);

      print('[BackgroundTask] 📊 Closing Position:');
      print('  - Symbol: $symbol');
      print('  - Position Side: $positionSide');
      print('  - Side: $side');
      print(
        '  - Quantity: $quantityStr (original: ${absQuantity.toStringAsFixed(6)})',
      );

      final params = <String, String>{
        'symbol': symbol,
        'side': side,
        'type': 'MARKET',
        'positionSide': positionSide,
        'quantity': quantityStr, // 🆕 closePosition yerine quantity kullan
        'timestamp': DateTime.now().millisecondsSinceEpoch.toString(),
        'recvWindow': '5000',
      };

      final queryString = params.entries
          .map((e) => '${e.key}=${e.value}')
          .join('&');
      final signature = _generateSignature(queryString);
      final url = '$baseUrl/fapi/v1/order?$queryString&signature=$signature';

      final response = await http
          .post(
            Uri.parse(url),
            headers: {
              'X-MBX-APIKEY': _apiKey!,
              'Content-Type': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        print(
          '[BackgroundTask] ✅ Pozisyon kapatıldı: Order ID ${result['orderId']}',
        );
      } else {
        final error = jsonDecode(response.body);
        print('[BackgroundTask] ❌ Pozisyon kapatma hatası: ${error['msg']}');
      }
    } catch (e) {
      print('[BackgroundTask] ❌ Pozisyon kapatma hatası: $e');
    }
  }
}
