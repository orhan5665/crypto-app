import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async';

/// Arkaplan servisinin gerçek zamanlı durum bilgilerini gösteren widget
class BackgroundStatusCard extends StatefulWidget {
  const BackgroundStatusCard({super.key});

  @override
  State<BackgroundStatusCard> createState() => _BackgroundStatusCardState();
}

class _BackgroundStatusCardState extends State<BackgroundStatusCard> {
  Timer? _refreshTimer;
  List<Map<String, dynamic>> _statusList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // İlk yükleme
    _loadStatus();
    // Her 2 saniyede bir güncelle (daha hızlı feedback)
    _refreshTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (mounted) {
        _loadStatus();
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final statusJson = prefs.getString('background_status_info_list');

      if (statusJson != null) {
        final List<dynamic> decodedList = jsonDecode(statusJson);
        setState(() {
          _statusList = decodedList.cast<Map<String, dynamic>>();
          _isLoading = false;
        });
      } else {
        setState(() {
          _statusList = [];
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Status yükleme hatası: $e');
      setState(() {
        _statusList = [];
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (_statusList.isEmpty) {
      return Card(
        color: Colors.orange.withValues(alpha: 0.1),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(Icons.info_outline, size: 48, color: Colors.orange.withValues(alpha: 0.5)),
              const SizedBox(height: 12),
              const Text(
                'Arkaplan servisi henüz başlatılmadı',
                style: TextStyle(color: Colors.white60),
              ),
              const SizedBox(height: 8),
              const Text(
                'Servisi başlatmak için yukarıdaki "Başlat" butonuna tıklayın',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.white38),
              ),
            ],
          ),
        ),
      );
    }

    // Çoklu strateji için liste göster
    return Column(
      children: [
        // Genel başlık kartı
        Card(
          color: Colors.green.withValues(alpha: 0.1),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.monitor_heart, color: Colors.green, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Arkaplan Servisi Durumu',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.greenAccent,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Aktif • ${_statusList.length} strateji çalışıyor',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.greenAccent,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh, size: 20),
                  onPressed: _loadStatus,
                  tooltip: 'Yenile',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Her strateji için ayrı kart
        ..._statusList.map((statusInfo) => _buildStrategyCard(statusInfo)),
      ],
    );
  }

  // Tek bir strateji için kart oluştur
  Widget _buildStrategyCard(Map<String, dynamic> statusInfo) {
    final strategyName = statusInfo['name'] ?? 'Bilinmiyor';
    final symbol = statusInfo['symbol'] ?? 'BTCUSDT';
    final interval = statusInfo['interval'] ?? '1h';
    final isEnabled = statusInfo['isEnabled'] ?? true;
    final candleCount = statusInfo['candleCount'] ?? 0;
    final lastUpdate = statusInfo['lastUpdate'];
    final lastCandleTime = statusInfo['lastCandleTime'];
    final lastCandlePrice = statusInfo['lastCandlePrice'];
    final params = statusInfo['params'] as Map<String, dynamic>? ?? {};

    // Son güncelleme zamanını hesapla
    String lastUpdateText = 'Bilinmiyor';
    if (lastUpdate != null) {
      try {
        final updateTime = DateTime.parse(lastUpdate);
        final diff = DateTime.now().difference(updateTime);
        if (diff.inSeconds < 60) {
          lastUpdateText = '${diff.inSeconds}s önce';
        } else if (diff.inMinutes < 60) {
          lastUpdateText = '${diff.inMinutes}dk önce';
        } else {
          lastUpdateText = '${diff.inHours}sa önce';
        }
      } catch (e) {
        lastUpdateText = 'Hata';
      }
    }

    // Son mum zamanını formatla
    String lastCandleText = 'Yok';
    if (lastCandleTime != null) {
      try {
        final candleTime = DateTime.parse(lastCandleTime);
        lastCandleText = '${candleTime.hour.toString().padLeft(2, '0')}:${candleTime.minute.toString().padLeft(2, '0')}';
      } catch (e) {
        lastCandleText = 'Hata';
      }
    }

    final cardColor = isEnabled ? Colors.blue : Colors.grey;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: cardColor.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Strateji başlığı
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: cardColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(Icons.insights, color: cardColor, size: 16),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strategyName,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '$symbol • $interval • ${isEnabled ? "Aktif" : "Pasif"}',
                        style: TextStyle(
                          fontSize: 10,
                          color: isEnabled ? Colors.greenAccent : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  lastUpdateText,
                  style: const TextStyle(
                    fontSize: 9,
                    color: Colors.white38,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Veri durumu
            Row(
              children: [
                Expanded(
                  child: _buildCompactInfo(
                    'Mum',
                    candleCount.toString(),
                    Icons.candlestick_chart,
                    Colors.purple,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _buildCompactInfo(
                    'Son',
                    lastCandleText,
                    Icons.access_time,
                    Colors.orange,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _buildCompactInfo(
                    'Fiyat',
                    lastCandlePrice != null ? '\$$lastCandlePrice' : 'Yok',
                    Icons.attach_money,
                    Colors.green,
                  ),
                ),
              ],
            ),

            // Parametreler (varsa)
            if (params.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.purple.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.purple.withValues(alpha: 0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Parametreler:',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.white60,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: params.entries.map((entry) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.purple.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '${entry.key}: ${entry.value}',
                            style: const TextStyle(
                              fontSize: 9,
                              color: Colors.purpleAccent,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // Kompakt bilgi gösterimi
  Widget _buildCompactInfo(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 8, color: Colors.white60),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

}
