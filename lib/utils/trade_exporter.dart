import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:crypto_app/models.dart';
import 'package:crypto_app/performance_analyzer.dart';
import 'package:intl/intl.dart';

/// Trade listesini dışa aktarma utility'si
class TradeExporter {
  /// CSV formatında export
  static Future<String> exportToCsv(List<PaperTrade> trades, String strategyName) async {
    final buffer = StringBuffer();

    // CSV Header
    buffer.writeln('ID,Symbol,Type,Entry Time,Entry Price,Exit Time,Exit Price,'
        'Size,P&L,P&L %,Exit Reason,Duration (min)');

    // CSV Rows
    for (var trade in trades) {
      final duration = trade.exitTime.difference(trade.entryTime).inMinutes;
      final dateFormat = DateFormat('yyyy-MM-dd HH:mm:ss');

      buffer.writeln([
        trade.id,
        trade.symbol,
        trade.type.toUpperCase(),
        dateFormat.format(trade.entryTime),
        trade.entryPrice.toStringAsFixed(2),
        dateFormat.format(trade.exitTime),
        trade.exitPrice.toStringAsFixed(2),
        trade.size.toStringAsFixed(4),
        trade.pnl.toStringAsFixed(2),
        trade.pnlPercent.toStringAsFixed(2),
        trade.exitReason,
        duration,
      ].join(','));
    }

    // Dosya kaydet
    final directory = await getApplicationDocumentsDirectory();
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final fileName = 'trades_${strategyName}_$timestamp.csv';
    final file = File('${directory.path}/$fileName');

    await file.writeAsString(buffer.toString());

    return file.path;
  }

  /// JSON formatında export
  static Future<String> exportToJson(
    List<PaperTrade> trades,
    String strategyName, {
    Map<String, dynamic>? metadata,
  }) async {
    final data = {
      'metadata': {
        'strategy': strategyName,
        'export_date': DateTime.now().toIso8601String(),
        'total_trades': trades.length,
        ...?metadata,
      },
      'trades': trades.map((trade) => {
        'id': trade.id,
        'symbol': trade.symbol,
        'type': trade.type,
        'entry_time': trade.entryTime.toIso8601String(),
        'entry_price': trade.entryPrice,
        'exit_time': trade.exitTime.toIso8601String(),
        'exit_price': trade.exitPrice,
        'size': trade.size,
        'pnl': trade.pnl,
        'pnl_percent': trade.pnlPercent,
        'exit_reason': trade.exitReason,
        'duration_minutes': trade.exitTime.difference(trade.entryTime).inMinutes,
        'is_win': trade.isWin,
      }).toList(),
    };

    final jsonString = JsonEncoder.withIndent('  ').convert(data);

    // Dosya kaydet
    final directory = await getApplicationDocumentsDirectory();
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final fileName = 'trades_${strategyName}_$timestamp.json';
    final file = File('${directory.path}/$fileName');

    await file.writeAsString(jsonString);

    return file.path;
  }

  /// Excel uyumlu CSV (Türkçe karakter desteği)
  static Future<String> exportToExcelCsv(List<PaperTrade> trades, String strategyName) async {
    final buffer = StringBuffer();

    // BOM ekle (Excel için Türkçe karakter desteği)
    buffer.write('\uFEFF');

    // CSV Header (Türkçe)
    buffer.writeln('ID;Sembol;Tür;Giriş Zamanı;Giriş Fiyatı;Çıkış Zamanı;'
        'Çıkış Fiyatı;Boyut;Kar/Zarar;Kar/Zarar %;Çıkış Nedeni;Süre (dk)');

    // CSV Rows (noktalı virgül ayırıcı - Excel için)
    for (var trade in trades) {
      final duration = trade.exitTime.difference(trade.entryTime).inMinutes;
      final dateFormat = DateFormat('dd.MM.yyyy HH:mm:ss');

      buffer.writeln([
        trade.id,
        trade.symbol,
        trade.type == 'long' ? 'ALIM' : 'SATIM',
        dateFormat.format(trade.entryTime),
        trade.entryPrice.toStringAsFixed(2),
        dateFormat.format(trade.exitTime),
        trade.exitPrice.toStringAsFixed(2),
        trade.size.toStringAsFixed(4),
        trade.pnl.toStringAsFixed(2),
        trade.pnlPercent.toStringAsFixed(2),
        _translateExitReason(trade.exitReason),
        duration,
      ].join(';'));
    }

    final directory = await getApplicationDocumentsDirectory();
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final fileName = 'islemler_${strategyName}_$timestamp.csv';
    final file = File('${directory.path}/$fileName');

    await file.writeAsString(buffer.toString());

    return file.path;
  }

  /// Çıkış nedenini Türkçeye çevir
  static String _translateExitReason(String reason) {
    switch (reason) {
      case 'stop_loss':
        return 'Stop Loss';
      case 'take_profit':
        return 'Take Profit';
      case 'signal':
        return 'Sinyal';
      default:
        return reason;
    }
  }

  /// Performans özeti ile export
  static Future<String> exportWithPerformance(
    List<PaperTrade> trades,
    String strategyName,
    DetailedPerformanceReport report,
  ) async {
    final buffer = StringBuffer();
    buffer.write('\uFEFF'); // BOM for Excel

    // Performans Özeti
    buffer.writeln('PERFORMANS ÖZETİ');
    buffer.writeln('');
    buffer.writeln('Strateji;$strategyName');
    buffer.writeln('Toplam İşlem;${report.totalTrades}');
    buffer.writeln('Kazanan;${report.winningTrades}');
    buffer.writeln('Kaybeden;${report.losingTrades}');
    buffer.writeln('Kazanma Oranı;${report.winRate.toStringAsFixed(2)}%');
    buffer.writeln('Toplam Getiri;${report.totalReturn.toStringAsFixed(2)}%');
    buffer.writeln('Kar Faktörü;${report.profitFactor.toStringAsFixed(2)}');
    buffer.writeln('Max Drawdown;${report.maxDrawdownPercent.toStringAsFixed(2)}%');
    buffer.writeln('Sharpe Ratio;${report.sharpeRatio.toStringAsFixed(2)}');
    buffer.writeln('');
    buffer.writeln('');

    // Trade Listesi
    buffer.writeln('DETAYLI İŞLEM LİSTESİ');
    buffer.writeln('');
    buffer.writeln('ID;Sembol;Tür;Giriş Zamanı;Giriş Fiyatı;Çıkış Zamanı;'
        'Çıkış Fiyatı;Boyut;Kar/Zarar;Kar/Zarar %;Çıkış Nedeni;Süre (dk)');

    for (var trade in trades) {
      final duration = trade.exitTime.difference(trade.entryTime).inMinutes;
      final dateFormat = DateFormat('dd.MM.yyyy HH:mm:ss');

      buffer.writeln([
        trade.id,
        trade.symbol,
        trade.type == 'long' ? 'ALIM' : 'SATIM',
        dateFormat.format(trade.entryTime),
        trade.entryPrice.toStringAsFixed(2),
        dateFormat.format(trade.exitTime),
        trade.exitPrice.toStringAsFixed(2),
        trade.size.toStringAsFixed(4),
        trade.pnl.toStringAsFixed(2),
        trade.pnlPercent.toStringAsFixed(2),
        _translateExitReason(trade.exitReason),
        duration,
      ].join(';'));
    }

    final directory = await getApplicationDocumentsDirectory();
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final fileName = 'detayli_rapor_${strategyName}_$timestamp.csv';
    final file = File('${directory.path}/$fileName');

    await file.writeAsString(buffer.toString());

    return file.path;
  }
}
