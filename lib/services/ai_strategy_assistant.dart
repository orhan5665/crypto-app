import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// AI Strateji Asistanı - Kod üretimi ve hata ayıklama için
class AiStrategyAssistant {
  static const String _apiKeyStorageKey = 'gemini_api_key';
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  /// Gemini API key'i al
  Future<String?> getApiKey() async {
    return await _secureStorage.read(key: _apiKeyStorageKey);
  }

  /// API key'in var olup olmadığını kontrol et
  Future<bool> hasApiKey() async {
    final key = await getApiKey();
    return key != null && key.isNotEmpty;
  }

  /// Sistem promptu - Strateji kod yapısını açıklar
  String _getSystemPrompt() {
    return '''Sen bir kripto trading stratejisi kod asistanısın. Dart dilinde strateji kodu yazıyorsun.

SİSTEM YAPISI:
- Stratejiler Dart dilinde yazılır
- ctx.candles: Mum verilerine erişim (List<Candle>)
- ctx.ema(period): EMA hesaplar, döner: List<double?>
- ctx.sma(period): SMA hesaplar, döner: List<double?>
- ctx.rsi(period): RSI hesaplar, döner: List<double?>
- ctx.macd(fast, slow, signal): MACD hesaplar, döner: List<MACDData?>
- ctx.bb(period, stdDev): Bollinger Bands, döner: List<BBData?>
- ctx.signal(type, index): Sinyal oluştur ('buy' veya 'sell')

ÖRNEK STRATEJI (EMA Crossover):
```dart
final ema12 = ctx.ema(12);
final ema26 = ctx.ema(26);

for (int i = 1; i < ctx.candles.length; i++) {
  if (ema12[i] == null || ema26[i] == null) continue;

  // Golden Cross - Alış
  if (ema12[i-1]! <= ema26[i-1]! && ema12[i]! > ema26[i]!) {
    ctx.signal('buy', i);
  }

  // Death Cross - Satış
  if (ema12[i-1]! >= ema26[i-1]! && ema12[i]! < ema26[i]!) {
    ctx.signal('sell', i);
  }
}
```

ÖRNEK STRATEJI (RSI Oversold/Overbought):
```dart
final rsi = ctx.rsi(14);

for (int i = 0; i < ctx.candles.length; i++) {
  if (rsi[i] == null) continue;

  // RSI < 30: Aşırı satım (Alış fırsatı)
  if (rsi[i]! < 30) {
    ctx.signal('buy', i);
  }

  // RSI > 70: Aşırı alım (Satış fırsatı)
  if (rsi[i]! > 70) {
    ctx.signal('sell', i);
  }
}
```

KURALLAR:
1. Her zaman null kontrolleri yap (ema[i] == null)
2. Array erişiminde sınır kontrolü yap (i < length)
3. Sadece ctx fonksiyonlarını kullan
4. Yorumlar Türkçe olabilir
5. Sinyal tipi 'buy' veya 'sell' olmalı
6. Index kontrolü yap (i-1 >= 0)
7. Kod kısa, anlaşılır ve verimli olsun
''';
  }

  /// Kullanıcı promptundan strateji kodu üret
  Future<String> generateStrategyCode(String userPrompt) async {
    final apiKey = await getApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception(
        'Gemini API key bulunamadı. Lütfen Settings\'ten API key ekleyin.',
      );
    }

    final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: apiKey);

    final prompt =
        '''${_getSystemPrompt()}

KULLANICI İSTEĞİ: "$userPrompt"

Yukarıdaki isteğe göre bir trading stratejisi kodu yaz.

ÇOK ÖNEMLİ:
- SADECE KOD DÖNDÜR, açıklama yazma
- Markdown kod bloğu kullanma (```dart gibi)
- Direkt çalıştırılabilir Dart kodu döndür
- Yorumlar Türkçe ve kısa olsun
- ctx fonksiyonlarını kullan (ctx.ema, ctx.rsi, ctx.signal)
- Null kontrolleri ekle (if (ema[i] == null) continue)
''';

    final response = await model.generateContent([Content.text(prompt)]);
    final code = response.text?.trim() ?? '';

    // Markdown kod bloklarını temizle
    String cleanCode = code;
    if (cleanCode.contains('```dart')) {
      cleanCode = cleanCode
          .replaceAll('```dart', '')
          .replaceAll('```', '')
          .trim();
    } else if (cleanCode.contains('```')) {
      cleanCode = cleanCode.replaceAll('```', '').trim();
    }

    if (cleanCode.isEmpty) {
      throw Exception('AI kod üretemedi. Lütfen farklı bir prompt deneyin.');
    }

    return cleanCode;
  }

  /// Mevcut kodu analiz et ve hataları bul
  Future<String> debugCode(String code) async {
    final apiKey = await getApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception(
        'Gemini API key bulunamadı. Lütfen Settings\'ten API key ekleyin.',
      );
    }

    final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: apiKey);

    final prompt =
        '''${_getSystemPrompt()}

GÖREV: Aşağıdaki trading stratejisi kodunu analiz et ve hataları bul:

```dart
$code
```

ANALİZ NOKTALARI:
1. Syntax hatalarını bul
2. Null safety sorunlarını tespit et (ema[i] == null kontrolü var mı?)
3. Array erişim hatalarını kontrol et (i-1 >= 0 kontrolü)
4. ctx API kullanım hatalarını bul (ctx.ema, ctx.rsi, ctx.signal doğru mu?)
5. Performans sorunlarını işaretle
6. Mantık hatalarını belirt

CEVAP FORMATI:
✅ BAŞARILI: [Doğru kullanımlar]
⚠️ UYARILAR: [Potansiyel sorunlar]
❌ HATALAR: [Kritik hatalar]
💡 ÖNERİLER: [İyileştirme önerileri]

Eğer kod tamamen doğruysa sadece "✅ Kod hatasız görünüyor!" yaz.
''';

    final response = await model.generateContent([Content.text(prompt)]);
    return response.text?.trim() ?? 'AI yanıt veremedi.';
  }

  /// Kodu optimize et
  Future<String> optimizeCode(String code) async {
    final apiKey = await getApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception(
        'Gemini API key bulunamadı. Lütfen Settings\'ten API key ekleyin.',
      );
    }

    final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: apiKey);

    final prompt =
        '''${_getSystemPrompt()}

GÖREV: Aşağıdaki kodu optimize et ve daha verimli hale getir:

```dart
$code
```

OPTİMİZASYON KURALLARI:
- SADECE optimize edilmiş kodu döndür
- Markdown kod bloğu kullanma (```dart gibi)
- Yorumlar ekle (Türkçe, neler iyileştirildi)
- Fonksiyonelliği değiştirme, sadece optimize et
- Null safety ve performans odaklı düzeltmeler yap
- Gereksiz hesaplamaları kaldır
- Loop içinde tekrarlanan çağrıları dışarı al
''';

    final response = await model.generateContent([Content.text(prompt)]);
    final optimizedCode = response.text?.trim() ?? '';

    String cleanCode = optimizedCode;
    if (cleanCode.contains('```dart')) {
      cleanCode = cleanCode
          .replaceAll('```dart', '')
          .replaceAll('```', '')
          .trim();
    } else if (cleanCode.contains('```')) {
      cleanCode = cleanCode.replaceAll('```', '').trim();
    }

    return cleanCode.isEmpty ? code : cleanCode;
  }
}
