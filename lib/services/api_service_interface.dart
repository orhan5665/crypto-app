import '../models.dart';

/// API Service Interface
/// Gerçek ve yapay API servisleri bu interface'i implement eder
abstract class ApiService {
  /// Mum verilerini çek
  /// 
  /// [symbol] Coin sembolü (örn: BTCUSDT)
  /// [interval] Zaman aralığı (1m, 5m, 15m, 1h, 4h, 1d)
  /// [limit] Çekilecek mum sayısı
  /// [endTime] Opsiyonel: Son zaman (milisaniye timestamp)
  /// 
  /// Returns: CandleData listesi
  Future<List<CandleData>> fetchCandles(
    String symbol,
    String interval,
    int limit, {
    int? endTime,
  });

  /// Son mumları güncelle
  /// 
  /// [symbol] Coin sembolü (örn: BTCUSDT)
  /// [interval] Zaman aralığı (1m, 5m, 15m, 1h, 4h, 1d)
  /// [limit] Çekilecek mum sayısı (genellikle 5-20)
  /// 
  /// Returns: CandleData listesi
  Future<List<CandleData>> fetchLatestCandles(
    String symbol,
    String interval,
    int limit,
  );
}

