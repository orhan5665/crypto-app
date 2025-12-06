import 'package:google_generative_ai/google_generative_ai.dart';

// Gemini API Key Test Script
// Kullanım: dart run test_gemini_api.dart BURAYA_API_KEY

void main(List<String> args) async {
  if (args.isEmpty) {
    print('❌ Kullanım: dart run test_gemini_api.dart YOUR_API_KEY');
    return;
  }

  final apiKey = args[0];
  print('🔍 API Key test ediliyor: ${apiKey.substring(0, 10)}...\n');

  // Test edilecek modeller
  final models = [
    'gemini-pro',
    'gemini-1.5-pro',
    'gemini-1.5-flash',
    'gemini-1.5-flash-latest',
  ];

  for (final modelName in models) {
    print('📊 Model test ediliyor: $modelName');
    try {
      final model = GenerativeModel(
        model: modelName,
        apiKey: apiKey,
      );

      final response = await model.generateContent([
        Content.text('Merhaba, çalışıyor musun?')
      ]);

      final text = response.text ?? 'Yanıt alınamadı';
      print('✅ $modelName ÇALIŞIYOR!');
      print('   Yanıt: ${text.substring(0, text.length > 50 ? 50 : text.length)}...\n');

      // İlk çalışan modeli bul ve bitir
      print('🎉 Başarılı! Bu modeli kullanabilirsiniz: $modelName');
      return;

    } catch (e) {
      print('❌ $modelName ÇALIŞMIYOR: $e\n');
    }
  }

  print('⚠️ Hiçbir model çalışmadı. API key geçersiz olabilir.');
  print('💡 Yeni API key alın: https://aistudio.google.com/app/apikey');
}
