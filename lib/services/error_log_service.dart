import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../error_handler.dart';

// Background isolate'de kullanım için
// ErrorLogService background isolate'de initialize edilemezse
// ErrorHandler sadece memory'de tutar ve main isolate'e aktarılmaz

/// Hata log modeli - günlük olarak biriktirilir
class ErrorLog {
  final String id;
  final ErrorLevel level;
  final String message;
  final String? source;
  final String? details; // StackTrace veya error detayları
  final DateTime timestamp;
  final Map<String, dynamic>? context; // Ek bilgiler (strateji ID, sembol, vb.)

  ErrorLog({
    required this.id,
    required this.level,
    required this.message,
    this.source,
    this.details,
    required this.timestamp,
    this.context,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'level': level.name,
        'message': message,
        'source': source,
        'details': details,
        'timestamp': timestamp.toIso8601String(),
        'context': context,
      };

  factory ErrorLog.fromJson(Map<String, dynamic> json) {
    return ErrorLog(
      id: json['id'],
      level: ErrorLevel.values.firstWhere(
        (e) => e.name == json['level'],
        orElse: () => ErrorLevel.error,
      ),
      message: json['message'],
      source: json['source'],
      details: json['details'],
      timestamp: DateTime.parse(json['timestamp']),
      context: json['context'] != null
          ? Map<String, dynamic>.from(json['context'])
          : null,
    );
  }

  /// Günlük tarih anahtarı (YYYY-MM-DD formatında)
  String get dateKey => '${timestamp.year}-${timestamp.month.toString().padLeft(2, '0')}-${timestamp.day.toString().padLeft(2, '0')}';

  /// Kullanıcı dostu seviye adı
  String get levelLabel {
    switch (level) {
      case ErrorLevel.info:
        return 'Bilgi';
      case ErrorLevel.warning:
        return 'Uyarı';
      case ErrorLevel.error:
        return 'Hata';
      case ErrorLevel.critical:
        return 'Kritik';
    }
  }

  /// Seviye için ikon
  String get levelIcon {
    switch (level) {
      case ErrorLevel.info:
        return 'ℹ️';
      case ErrorLevel.warning:
        return '⚠️';
      case ErrorLevel.error:
        return '❌';
      case ErrorLevel.critical:
        return '🚨';
    }
  }
}

/// Günlük hata loglama servisi
/// Hataları tarih bazlı olarak kaydeder ve kullanıcıya bildirim gönderir
class ErrorLogService extends ChangeNotifier {
  static const String _storagePrefix = 'error_logs_';
  static const int maxLogsPerDay = 1000; // Günlük maksimum log sayısı
  static const int maxRetentionDays = 30; // 30 günlük saklama

  List<ErrorLog> _todayLogs = [];
  int _unreadCount = 0;

  List<ErrorLog> get todayLogs => List.unmodifiable(_todayLogs);
  int get unreadCount => _unreadCount;
  
  /// Bugünün log sayısı
  int get todayLogCount => _todayLogs.length;
  
  /// Bugünün hata sayısı (warning ve üzeri)
  int get todayErrorCount => _todayLogs.where((log) => 
    log.level == ErrorLevel.warning || 
    log.level == ErrorLevel.error || 
    log.level == ErrorLevel.critical
  ).length;

  /// Servisi başlat
  Future<void> initialize() async {
    await _loadTodayLogs();
    await _calculateUnreadCount();
  }

  /// Hata logla ve kullanıcıya bildir (eğer kritik veya error ise)
  /// Not: Bu metod ErrorHandler tarafından otomatik çağrılır
  Future<void> logError(
    String message, {
    String? source,
    dynamic error,
    StackTrace? stackTrace,
    ErrorLevel level = ErrorLevel.error,
    Map<String, dynamic>? context,
    bool notifyUser = true, // Kullanıcıya bildirim gösterilsin mi
  }) async {
    try {
      // StackTrace'i string'e çevir
      String? details;
      if (stackTrace != null) {
        details = stackTrace.toString();
      } else if (error != null) {
        details = error.toString();
      }

      final log = ErrorLog(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        level: level,
        message: message,
        source: source,
        details: details,
        timestamp: DateTime.now(),
        context: context,
      );

      await _saveLog(log);
      _todayLogs.add(log);

      // Maksimum sayıyı kontrol et
      if (_todayLogs.length > maxLogsPerDay) {
        _todayLogs.removeAt(0);
      }

      // Kullanıcıya bildirim göster (error ve critical için)
      if (notifyUser && (level == ErrorLevel.error || level == ErrorLevel.critical)) {
        await _notifyUser(log);
      }

      notifyListeners();
    } catch (e) {
      debugPrint('ErrorLogService: Log kaydetme hatası: $e');
    }
  }

  /// Belirli bir tarihin loglarını yükle
  Future<List<ErrorLog>> getLogsForDate(DateTime date) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final dateKey = _getDateKey(date);
      final key = '$_storagePrefix$dateKey';
      final logsJson = prefs.getString(key);

      if (logsJson == null || logsJson.isEmpty) {
        return [];
      }

      final List<dynamic> decoded = jsonDecode(logsJson);
      return decoded.map((json) => ErrorLog.fromJson(json)).toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp)); // En yeni önce
    } catch (e) {
      debugPrint('ErrorLogService: Log yükleme hatası: $e');
      return [];
    }
  }

  /// Son N günün loglarını al
  Future<Map<DateTime, List<ErrorLog>>> getRecentLogs(int days) async {
    final result = <DateTime, List<ErrorLog>>{};
    
    for (int i = 0; i < days; i++) {
      final date = DateTime.now().subtract(Duration(days: i));
      final logs = await getLogsForDate(date);
      if (logs.isNotEmpty) {
        result[date] = logs;
      }
    }

    return result;
  }

  /// Belirli bir tarihin loglarını sil
  Future<void> deleteLogsForDate(DateTime date) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final dateKey = _getDateKey(date);
      final key = '$_storagePrefix$dateKey';
      await prefs.remove(key);

      // Eğer bugünün loglarıysa, memory'den de temizle
      if (dateKey == _getDateKey(DateTime.now())) {
        _todayLogs.clear();
      }

      notifyListeners();
    } catch (e) {
      debugPrint('ErrorLogService: Log silme hatası: $e');
    }
  }

  /// Eski logları temizle (maxRetentionDays'den eski)
  Future<void> cleanupOldLogs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cutoffDate = DateTime.now().subtract(Duration(days: maxRetentionDays));
      
      // Tüm key'leri al
      final keys = prefs.getKeys().where((key) => key.startsWith(_storagePrefix));
      
      for (final key in keys) {
        // Tarihi key'den çıkar: error_logs_2025-01-27
        final dateStr = key.replaceFirst(_storagePrefix, '');
        try {
          final date = DateTime.parse(dateStr);
          if (date.isBefore(cutoffDate)) {
            await prefs.remove(key);
          }
        } catch (e) {
          // Geçersiz tarih formatı, key'i sil
          await prefs.remove(key);
        }
      }

      debugPrint('ErrorLogService: Eski loglar temizlendi');
    } catch (e) {
      debugPrint('ErrorLogService: Log temizleme hatası: $e');
    }
  }

  /// Okunmamış log sayısını güncelle
  Future<void> markAsRead() async {
    _unreadCount = 0;
    final prefs = await SharedPreferences.getInstance();
    final todayKey = _getDateKey(DateTime.now());
    await prefs.setString('last_read_log_date', todayKey);
    notifyListeners();
  }

  /// Bugünün loglarını yükle
  Future<void> _loadTodayLogs() async {
    _todayLogs = await getLogsForDate(DateTime.now());
  }

  /// Okunmamış log sayısını hesapla
  Future<void> _calculateUnreadCount() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastReadDate = prefs.getString('last_read_log_date');
      final todayKey = _getDateKey(DateTime.now());

      if (lastReadDate == null || lastReadDate != todayKey) {
        // Bugünün tüm hataları okunmamış
        _unreadCount = _todayLogs.where((log) =>
          log.level == ErrorLevel.error || log.level == ErrorLevel.critical
        ).length;
      } else {
        // Bugün için bazı loglar okunmuş, sadece yeni olanları say
        _unreadCount = 0; // İleride timestamp bazlı takip eklenebilir
      }
    } catch (e) {
      debugPrint('ErrorLogService: Unread count hesaplama hatası: $e');
      _unreadCount = 0;
    }
  }

  /// Log'u kaydet
  Future<void> _saveLog(ErrorLog log) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final dateKey = log.dateKey;
      final key = '$_storagePrefix$dateKey';

      // Mevcut logları yükle
      final existingLogsJson = prefs.getString(key);
      List<ErrorLog> existingLogs = [];
      
      if (existingLogsJson != null && existingLogsJson.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(existingLogsJson);
        existingLogs = decoded.map((json) => ErrorLog.fromJson(json)).toList();
      }

      // Yeni log'u ekle
      existingLogs.add(log);

      // Maksimum sayıyı kontrol et
      if (existingLogs.length > maxLogsPerDay) {
        existingLogs.removeAt(0);
      }

      // Kaydet
      final updatedJson = jsonEncode(
        existingLogs.map((l) => l.toJson()).toList(),
      );
      await prefs.setString(key, updatedJson);
    } catch (e) {
      debugPrint('ErrorLogService: Log kaydetme hatası: $e');
    }
  }

  /// Notification service callback (main.dart'da set edilecek)
  static Function(ErrorLog)? _notificationCallback;
  static void setNotificationCallback(Function(ErrorLog) callback) {
    _notificationCallback = callback;
  }
  
  /// Kullanıcıya bildirim göster
  Future<void> _notifyUser(ErrorLog log) async {
    try {
      debugPrint('🔔 Kullanıcı Bildirimi: [${log.levelLabel}] ${log.message}');
      
      // Callback ile bildirim gönder (NotificationService ile entegre edilecek)
      if (_notificationCallback != null) {
        _notificationCallback!(log);
      }
    } catch (e) {
      debugPrint('ErrorLogService: Bildirim gönderme hatası: $e');
    }
  }

  /// Tarih anahtarı oluştur (YYYY-MM-DD)
  String _getDateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}

