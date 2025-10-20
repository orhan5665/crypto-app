import 'dart:async';// Grafik üzerindeki her bir veri noktasını temsil eden model sınıfı
class ChartDataPoint {
  final DateTime time;
  final double value;

  ChartDataPoint(this.time, this.value);
}

// Uygulamanın veri akışını yönetecek merkezi servis
class TradingDataService {
  // Singleton Pattern: Her zaman aynı nesne örneğini kullanmak için
  static final TradingDataService _instance = TradingDataService._internal();
  factory TradingDataService() => _instance;
  TradingDataService._internal();

  // Veri akışını yönetecek olan StreamController.
  // 'broadcast' birden fazla dinleyicinin (widget) bu akışı dinlemesine olanak tanır.
  final _controller = StreamController<List<ChartDataPoint>>.broadcast();

  // Dış dünyanın (örneğin grafik widget'ının) dinleyeceği Stream.
  Stream<List<ChartDataPoint>> get dataStream => _controller.stream;

  // Bellekte tutulacak veri noktaları listesi.
  final List<ChartDataPoint> _dataPoints = [];

  // Arka plan servisinden yeni bir veri geldiğinde çağrılacak metot.
  void addNewDataPoint(double newValue) {
    // Yeni veri noktasını oluştur ve listeye ekle.
    final newDataPoint = ChartDataPoint(DateTime.now(), newValue);
    _dataPoints.add(newDataPoint);

    // Stream'e listenin güncel bir kopyasını göndererek dinleyen tüm widget'ları bilgilendir.
    // Bu, StreamBuilder'ı tetikleyecek ve grafiği güncelleyecektir.
    _controller.add(List.from(_dataPoints));
  }

  // Servis artık kullanılmayacaksa kaynakları temizlemek için (genellikle uygulama kapanırken)
  void dispose() {
    _controller.close();
  }
}
