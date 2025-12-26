import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models.dart';
import 'api_service_interface.dart';

/// Gerçek Binance Futures API Servisi
class RealBinanceApiService implements ApiService {
  static const String _baseUrl = 'https://fapi.binance.com';

  @override
  Future<List<CandleData>> fetchCandles(
    String symbol,
    String interval,
    int limit, {
    int? endTime,
  }) async {
    final queryParams = <String, String>{
      'symbol': symbol,
      'interval': interval,
      'limit': limit.toString(),
    };

    if (endTime != null) {
      queryParams['endTime'] = endTime.toString();
    }

    final uri = Uri.parse('$_baseUrl/fapi/v1/klines').replace(
      queryParameters: queryParams,
    );

    try {
      final response = await http.get(uri).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw TimeoutException('Mum verisi yüklenirken zaman aşımı');
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data
            .map(
              (item) => CandleData(
                DateTime.fromMillisecondsSinceEpoch(item[0]),
                double.parse(item[1]),
                double.parse(item[2]),
                double.parse(item[3]),
                double.parse(item[4]),
              ),
            )
            .toList();
      } else {
        throw HttpException('API hatası: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Mum verisi çekilemedi: $e');
    }
  }

  @override
  Future<List<CandleData>> fetchLatestCandles(
    String symbol,
    String interval,
    int limit,
  ) async {
    return fetchCandles(symbol, interval, limit);
  }
}

