import 'package:flutter/material.dart';

/// Tutorial Step Model
///
/// Her tutorial adımını temsil eder
class TutorialStep {
  final String title;
  final String description;
  final IconData? icon;
  final Color? accentColor;

  const TutorialStep({
    required this.title,
    required this.description,
    this.icon,
    this.accentColor,
  });
}

/// Screen Tutorial Model
///
/// Bir ekranın tüm tutorial adımlarını içerir
class ScreenTutorial {
  final String screenName;
  final String screenTitle;
  final List<TutorialStep> steps;

  const ScreenTutorial({
    required this.screenName,
    required this.screenTitle,
    required this.steps,
  });
}

/// Tutorial Content
///
/// Tüm ekranlar için tutorial içeriklerini içerir
class TutorialContent {
  /// Trading Screen Tutorial (12 steps)
  static final ScreenTutorial tradingScreenTutorial = ScreenTutorial(
    screenName: 'trading',
    screenTitle: 'Trading Ekranı',
    steps: [
      const TutorialStep(
        title: '🎯 Trading Ekranına Hoş Geldiniz!',
        description:
            'Bu ekranda kripto para stratejilerinizi test edebilir ve canlı piyasa verilerini takip edebilirsiniz.\n\n'
            'Hemen başlayalım!',
        icon: Icons.show_chart,
        accentColor: Colors.blue,
      ),
      const TutorialStep(
        title: '💰 Coin Seçimi',
        description:
            'Üst sol köşedeki dropdown menüden BTC, ETH, SOL gibi farklı kripto paraları seçebilirsiniz.\n\n'
            'Şu anda BTCUSDT seçili. Buraya tıklayarak diğer coinleri görebilirsiniz.',
        icon: Icons.currency_bitcoin,
        accentColor: Colors.orange,
      ),
      const TutorialStep(
        title: '⏱️ Zaman Aralığı',
        description:
            'Interval selector ile mum grafiği zaman dilimini ayarlayın.\n\n'
            'Seçenekler: 1m, 5m, 15m, 1h, 4h, 1d\n\n'
            'Daha kısa intervallar daha fazla sinyal, daha uzun intervallar daha güvenilir trendler verir.',
        icon: Icons.access_time,
        accentColor: Colors.purple,
      ),
      const TutorialStep(
        title: '📊 Fiyat Göstergesi',
        description:
            'Canlı fiyat ve 24 saatlik değişim yüzdesini gösterir.\n\n'
            '• Yeşil: Fiyat yükseliyor\n'
            '• Kırmızı: Fiyat düşüyor\n'
            '• Yeşil nokta: Canlı veri bağlantısı aktif',
        icon: Icons.trending_up,
        accentColor: Colors.green,
      ),
      const TutorialStep(
        title: '🎲 Strateji Seçici',
        description:
            'Kullanmak istediğiniz stratejiyi buradan seçin.\n\n'
            'Örnek: EMA Crossover, RSI Oversold, MACD gibi stratejiler mevcut.\n\n'
            'Her strateji farklı piyasa koşullarında işe yarar.',
        icon: Icons.psychology,
        accentColor: Colors.blue,
      ),
      const TutorialStep(
        title: '▶️ RUN Butonu',
        description:
            'Seçili stratejiyi arka planda çalıştırır.\n\n'
            'Arka planda çalışan strateji sinyal oluşturduğunda bildirim alırsınız.\n\n'
            '⚠️ Canlı piyasaya bağlanır, dikkatli kullanın!',
        icon: Icons.play_circle,
        accentColor: Colors.green,
      ),
      const TutorialStep(
        title: '⚙️ Strateji Ayarları',
        description:
            'Dişli ikonu ile strateji parametrelerini özelleştirebilirsiniz.\n\n'
            'Örnek: EMA periyotları, RSI eşik değerleri, stop loss oranları.\n\n'
            'Her parametre stratejinin davranışını değiştirir.',
        icon: Icons.tune,
        accentColor: Colors.orange,
      ),
      const TutorialStep(
        title: '📈 Grafik Alanı',
        description:
            'Candlestick (mum) grafiği ile fiyat hareketlerini görün.\n\n'
            '• Yeşil mumlar: Fiyat yükseldi\n'
            '• Kırmızı mumlar: Fiyat düştü\n'
            '• İşaretler: Al/Sat sinyalleri\n\n'
            'Grafikte zoom ve kaydırma yapabilirsiniz.',
        icon: Icons.candlestick_chart,
        accentColor: Colors.blue,
      ),
      const TutorialStep(
        title: '📉 İndikatör Legend',
        description:
            'Grafiğin sol üst köşesinde aktif teknik göstergeleri görebilirsiniz.\n\n'
            'Örnek: EMA_20, RSI_14, MACD gibi indikatörler.\n\n'
            'Her indikatör farklı renkte çizilir ve güncel değeri gösterilir.',
        icon: Icons.analytics,
        accentColor: Colors.purple,
      ),
      const TutorialStep(
        title: '🧪 BACKTEST Butonu',
        description:
            'Seçili stratejiyi geçmiş veriler üzerinde test edin.\n\n'
            'Backtest sonucu:\n'
            '• Kaç tane sinyal üretildi\n'
            '• Kazanç/Kayıp oranı\n'
            '• Win rate (kazanma yüzdesi)\n\n'
            'Gerçek para riske atmadan strateji test edin!',
        icon: Icons.science,
        accentColor: Colors.green,
      ),
      const TutorialStep(
        title: '📊 Performans Metrikleri',
        description:
            'Backtest sonrası 4 önemli metrik gösterilir:\n\n'
            '• Net Kar: Toplam kazanç/kayıp\n'
            '• Toplam Getiri: Yüzdelik getiri\n'
            '• Win Rate: Kazanan işlem yüzdesi\n'
            '• Sharpe Ratio: Risk-getiri dengesi\n\n'
            'Yeşil = İyi, Kırmızı = Kötü',
        icon: Icons.assessment,
        accentColor: Colors.blue,
      ),
      const TutorialStep(
        title: '🎉 Trading Ekranı Tamamlandı!',
        description:
            'Artık trading ekranını kullanmaya hazırsınız!\n\n'
            'Öğrendikleriniz:\n'
            '✅ Coin ve interval seçimi\n'
            '✅ Strateji seçimi ve özelleştirme\n'
            '✅ Backtest yapma\n'
            '✅ Performans analizi\n\n'
            'Sırada Strategies ekranı var!',
        icon: Icons.celebration,
        accentColor: Colors.green,
      ),
    ],
  );

  /// Strategies Screen Tutorial (8 steps)
  static final ScreenTutorial strategiesScreenTutorial = ScreenTutorial(
    screenName: 'strategies',
    screenTitle: 'Strateji Yöneticisi',
    steps: [
      const TutorialStep(
        title: '🎯 Strateji Yöneticisine Hoş Geldiniz!',
        description:
            'Bu ekranda tüm stratejilerinizi yönetebilirsiniz.\n\n'
            'Yeni strateji oluşturabilir, mevcut stratejileri düzenleyebilir veya silebilirsiniz.',
        icon: Icons.psychology,
        accentColor: Colors.blue,
      ),
      const TutorialStep(
        title: '🔍 Filtre ve Arama',
        description:
            'Üst kısımda kategori filtresi ve arama kutusu bulunur.\n\n'
            '• Kategori: Momentum, Trend, Volatilite gibi kategorilere göre filtrele\n'
            '• Arama: Strateji adına göre ara',
        icon: Icons.search,
        accentColor: Colors.purple,
      ),
      const TutorialStep(
        title: '📋 Strateji Listesi',
        description:
            'Tüm mevcut stratejiler liste halinde gösterilir.\n\n'
            'Her strateji kartında:\n'
            '• Strateji adı\n'
            '• Kategori\n'
            '• Oluşturma tarihi\n'
            '• Hızlı eylem butonları',
        icon: Icons.list,
        accentColor: Colors.blue,
      ),
      const TutorialStep(
        title: '🎴 Strateji Kartları',
        description:
            'Her strateji kartında 4 buton bulunur:\n\n'
            '• ▶️ Run: Stratejiyi çalıştır\n'
            '• ✏️ Edit: Parametreleri düzenle\n'
            '• 📋 Duplicate: Kopyala ve değiştir\n'
            '• 🗑️ Delete: Stratejiyi sil',
        icon: Icons.view_agenda,
        accentColor: Colors.orange,
      ),
      const TutorialStep(
        title: '➕ Yeni Strateji Oluşturma',
        description:
            'Sağ alt köşedeki "+" butonuna basarak yeni strateji oluşturabilirsiniz.\n\n'
            '3 editor seçeneği:\n'
            '• Simple: Basit strateji editörü\n'
            '• Advanced: JavaScript ile özel strateji\n'
            '• Mobile: Mobil optimizasyonlu editör',
        icon: Icons.add_circle,
        accentColor: Colors.green,
      ),
      const TutorialStep(
        title: '✏️ Strateji Düzenleme',
        description:
            'Mevcut bir stratejiyi düzenlemek için Edit butonuna basın.\n\n'
            'Değiştirebilirsiniz:\n'
            '• Strateji parametreleri\n'
            '• Risk yönetimi ayarları\n'
            '• Al/Sat koşulları\n\n'
            'Değişiklikler hemen kaydedilir.',
        icon: Icons.edit,
        accentColor: Colors.blue,
      ),
      const TutorialStep(
        title: '🗑️ Strateji Silme',
        description:
            'Bir stratejiyi silmek için Delete butonuna basın.\n\n'
            '⚠️ Dikkat: Bu işlem geri alınamaz!\n\n'
            'Silmeden önce onay dialogu gösterilir.\n\n'
            'Önemli: Çalışan stratejiler silinemez.',
        icon: Icons.delete,
        accentColor: Colors.red,
      ),
      const TutorialStep(
        title: '🎉 Strategies Ekranı Tamamlandı!',
        description:
            'Strateji yönetimini öğrendiniz!\n\n'
            'Öğrendikleriniz:\n'
            '✅ Strateji arama ve filtreleme\n'
            '✅ Yeni strateji oluşturma\n'
            '✅ Strateji düzenleme\n'
            '✅ Strateji silme\n\n'
            'Sırada Settings ekranı var!',
        icon: Icons.celebration,
        accentColor: Colors.green,
      ),
    ],
  );

  /// Settings Screen Tutorial (6 steps)
  static final ScreenTutorial settingsScreenTutorial = ScreenTutorial(
    screenName: 'settings',
    screenTitle: 'Ayarlar',
    steps: [
      const TutorialStep(
        title: '⚙️ Ayarlar Ekranına Hoş Geldiniz!',
        description:
            'Bu ekranda uygulamanın genel ayarlarını yapabilirsiniz.\n\n'
            'API yönetimi, backtest ayarları ve daha fazlası.',
        icon: Icons.settings,
        accentColor: Colors.blue,
      ),
      const TutorialStep(
        title: '🔑 API Key Yönetimi',
        description:
            'Gemini AI entegrasyonu için API key ekleyin.\n\n'
            'Gemini AI:\n'
            '• Strateji optimizasyonu\n'
            '• Parametre önerileri\n'
            '• Piyasa analizi\n\n'
            'API key\'i güvenli şekilde saklanır.',
        icon: Icons.vpn_key,
        accentColor: Colors.orange,
      ),
      const TutorialStep(
        title: '💰 Backtest Ayarları',
        description:
            'Backtest simülasyonu için parametreleri ayarlayın:\n\n'
            '• Başlangıç sermayesi: Kaç dolar ile başlayacak\n'
            '• Pozisyon büyüklüğü: Her işlem için ne kadar\n'
            '• Slippage: Gerçekçi kayma simülasyonu\n'
            '• Fees: İşlem komisyonları',
        icon: Icons.account_balance_wallet,
        accentColor: Colors.green,
      ),
      const TutorialStep(
        title: '🔗 Binance Futures API',
        description:
            'Gerçek canlı trading için Binance API bağlantısı.\n\n'
            '⚠️ Çok Önemli:\n'
            '• Sadece test modunda kullanın\n'
            '• API key\'lerinizi kimseyle paylaşmayın\n'
            '• Düşük sermaye ile test edin\n\n'
            'API key ve secret buradan girilir.',
        icon: Icons.link,
        accentColor: Colors.red,
      ),
      const TutorialStep(
        title: '⏰ Arka Plan Görevleri',
        description:
            'Arka planda çalışan stratejileri yönetin.\n\n'
            'Buradan:\n'
            '• Aktif stratejileri görüntüleyin\n'
            '• Stratejileri durdurun\n'
            '• Performans takibi yapın\n\n'
            'Arka plan servisi durumunu kontrol edin.',
        icon: Icons.work_outline,
        accentColor: Colors.purple,
      ),
      const TutorialStep(
        title: '🎉 Tutorial Tamamlandı!',
        description:
            'Tebrikler! Tüm ekranları öğrendiniz!\n\n'
            'Öğrendikleriniz:\n'
            '✅ Trading ve backtest\n'
            '✅ Strateji yönetimi\n'
            '✅ API entegrasyonu\n'
            '✅ Ayarlar ve optimizasyon\n\n'
            '💡 İpucu: "Tutorial\'ı Tekrar Göster" butonuyla istediğiniz zaman bu rehberi tekrar açabilirsiniz!',
        icon: Icons.celebration,
        accentColor: Colors.green,
      ),
    ],
  );

  /// Tüm tutorial'ları liste olarak döndür
  static List<ScreenTutorial> getAllTutorials() {
    return [
      tradingScreenTutorial,
      strategiesScreenTutorial,
      settingsScreenTutorial,
    ];
  }
}
