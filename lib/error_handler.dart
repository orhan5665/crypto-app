import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';
import 'services/error_log_service.dart';

enum ErrorLevel { info, warning, error, critical }

class TradingError {
  final String message;
  final ErrorLevel level;
  final DateTime timestamp;
  final String? source;
  final dynamic originalError;
  final StackTrace? stackTrace;

  TradingError({
    required this.message,
    required this.level,
    this.source,
    this.originalError,
    this.stackTrace,
  }) : timestamp = DateTime.now();

  @override
  String toString() {
    return '[${level.name.toUpperCase()}] ${timestamp.toIso8601String()} - $source: $message';
  }
}

class ErrorHandler {
  static final List<TradingError> _errorHistory = [];
  static const int maxHistoryLength = 1000;
  
  // ErrorLogService referansı (opsiyonel, eğer set edilirse loglama yapar)
  static ErrorLogService? _errorLogService;
  static void setErrorLogService(ErrorLogService service) {
    _errorLogService = service;
  }

  // Log metodları
  static void logInfo(String message, {String? source, Map<String, dynamic>? context}) {
    final error = TradingError(
      message: message,
      level: ErrorLevel.info,
      source: source,
    );
    _log(error, context: context);
  }

  static void logWarning(String message, {String? source, dynamic error, Map<String, dynamic>? context}) {
    final tradingError = TradingError(
      message: message,
      level: ErrorLevel.warning,
      source: source,
      originalError: error,
    );
    _log(tradingError, context: context);
  }

  static void logError(String message, {String? source, dynamic error, StackTrace? stackTrace, Map<String, dynamic>? context, bool notifyUser = true}) {
    final tradingError = TradingError(
      message: message,
      level: ErrorLevel.error,
      source: source,
      originalError: error,
      stackTrace: stackTrace,
    );
    _log(tradingError, context: context, notifyUser: notifyUser);
  }

  static void logCritical(String message, {String? source, dynamic error, StackTrace? stackTrace, Map<String, dynamic>? context, bool notifyUser = true}) {
    final tradingError = TradingError(
      message: message,
      level: ErrorLevel.critical,
      source: source,
      originalError: error,
      stackTrace: stackTrace,
    );
    _log(tradingError, context: context, notifyUser: notifyUser);
  }

  static void _log(TradingError error, {Map<String, dynamic>? context, bool notifyUser = true}) {
    // Konsola yazdır (debug modda)
    if (kDebugMode) {
      developer.log(
        error.message,
        name: error.source ?? 'TradingBot',
        level: _getLevelValue(error.level),
        error: error.originalError,
        stackTrace: error.stackTrace,
      );
    }

    // Hata geçmişine ekle
    _errorHistory.add(error);

    // Maksimum uzunluğu kontrol et
    if (_errorHistory.length > maxHistoryLength) {
      _errorHistory.removeAt(0);
    }

    // ErrorLogService'e logla (eğer set edilmişse)
    if (_errorLogService != null) {
      _errorLogService!.logError(
        error.message,
        source: error.source,
        error: error.originalError,
        stackTrace: error.stackTrace,
        level: error.level,
        context: context,
        notifyUser: notifyUser && (error.level == ErrorLevel.error || error.level == ErrorLevel.critical),
      );
    }
  }

  static int _getLevelValue(ErrorLevel level) {
    switch (level) {
      case ErrorLevel.info:
        return 800;
      case ErrorLevel.warning:
        return 900;
      case ErrorLevel.error:
        return 1000;
      case ErrorLevel.critical:
        return 1200;
    }
  }

  // Hata geçmişini al
  static List<TradingError> getErrorHistory({ErrorLevel? minLevel}) {
    if (minLevel == null) return List.from(_errorHistory);

    final levelValues = {
      ErrorLevel.info: 0,
      ErrorLevel.warning: 1,
      ErrorLevel.error: 2,
      ErrorLevel.critical: 3,
    };

    final minLevelValue = levelValues[minLevel]!;

    return _errorHistory
        .where((error) => levelValues[error.level]! >= minLevelValue)
        .toList();
  }

  // Hata geçmişini temizle
  static void clearHistory() {
    _errorHistory.clear();
  }

  // Network hataları için özel handler
  static void handleNetworkError(dynamic error, {String? source}) {
    String message;

    if (error.toString().contains('SocketException')) {
      message = 'İnternet bağlantısı sorunu';
    } else if (error.toString().contains('TimeoutException')) {
      message = 'Bağlantı zaman aşımına uğradı';
    } else if (error.toString().contains('FormatException')) {
      message = 'Veri formatı hatası';
    } else {
      message = 'Network hatası: ${error.toString()}';
    }

    logError(message, source: source ?? 'Network', error: error);
  }

  // JavaScript hataları için özel handler
  static void handleJSError(dynamic error, {String? source, required StackTrace stackTrace}) {
    String message = 'JavaScript çalıştırma hatası';

    if (error.toString().contains('SyntaxError')) {
      message = 'Strateji kodunda syntax hatası';
    } else if (error.toString().contains('ReferenceError')) {
      message = 'Tanımlanmamış değişken/fonksiyon kullanımı';
    } else if (error.toString().contains('TypeError')) {
      message = 'Hatalı veri tipi kullanımı';
    }

    logError(message, source: source ?? 'JavaScript', error: error);
  }

  // WebSocket hataları için özel handler
  static void handleWebSocketError(dynamic error, {String? source}) {
    String message = 'WebSocket bağlantı hatası';

    if (error.toString().contains('connection')) {
      message = 'WebSocket bağlantısı kurulamadı';
    } else if (error.toString().contains('closed')) {
      message = 'WebSocket bağlantısı kapandı';
    }

    logWarning(message, source: source ?? 'WebSocket', error: error);
  }
}