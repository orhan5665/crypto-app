import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'market_list_service.dart';
import 'trading_bot_service.dart';
import 'order_book_service.dart';

class MarketListScreen extends StatefulWidget {
  final Function(int)? onCoinTap; // Tab değiştirmek için callback

  const MarketListScreen({super.key, this.onCoinTap});

  @override
  State<MarketListScreen> createState() => _MarketListScreenState();
}

class _MarketListScreenState extends State<MarketListScreen> {
  final MarketListService _marketService = MarketListService();
  final TextEditingController _searchController = TextEditingController();
  List<CoinMarketData> _filteredCoins = [];
  List<CoinMarketData> _allCoins = [];
  bool _isSearching = false;
  bool _isLoadingAll = false;

  @override
  void initState() {
    super.initState();
    _marketService.initialize();

    // Market verilerini dinle
    _marketService.marketDataStream.listen((data) {
      if (mounted && !_isSearching) {
        setState(() {
          _filteredCoins = data;
        });
      }
    });
  }

  @override
  void dispose() {
    _marketService.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) async {
    if (query.isEmpty) {
      setState(() {
        _isSearching = false;
        _filteredCoins = _marketService.cachedMarketData;
      });
      return;
    }

    setState(() {
      _isSearching = true;
    });

    // Önce cache'deki verilerde ara
    final cachedResults = _marketService.searchCoins(query);
    setState(() {
      _filteredCoins = cachedResults;
    });

    // Eğer tüm coinler yüklenmediyse, yükle
    if (_allCoins.isEmpty && !_isLoadingAll) {
      setState(() {
        _isLoadingAll = true;
      });

      _allCoins = await _marketService.fetchAllUSDTCoins();

      setState(() {
        _isLoadingAll = false;
      });
    }

    // Tüm coinlerde ara
    if (_allCoins.isNotEmpty) {
      final lowerQuery = query.toLowerCase();
      final results = _allCoins.where((coin) {
        return coin.symbol.toLowerCase().contains(lowerQuery) ||
               coin.baseAsset.toLowerCase().contains(lowerQuery);
      }).toList();

      setState(() {
        _filteredCoins = results;
      });
    }
  }

  void _onCoinTap(CoinMarketData coin) {
    final botService = Provider.of<TradingBotService>(context, listen: false);
    final orderBookService = Provider.of<OrderBookService>(context, listen: false);

    // Sembolu güncelle (SADECE UI - arkaplan servisi etkilenmez)
    botService.updateSymbolUI(coin.symbol);
    orderBookService.changeSymbol(coin.symbol);

    // Grafik sekmesine geç (callback varsa)
    if (widget.onCoinTap != null) {
      widget.onCoinTap!(1); // 1 = Grafik tab index (Market = 0, Grafik = 1)
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Arama çubuğu
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF1e222d),
            border: Border(
              bottom: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
            ),
          ),
          child: TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Coin ara... (BTC, ETH, vb.)',
              hintStyle: const TextStyle(color: Colors.white38),
              prefixIcon: const Icon(Icons.search, color: Colors.white54),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, color: Colors.white54),
                      onPressed: () {
                        _searchController.clear();
                        _onSearchChanged('');
                      },
                    )
                  : null,
              filled: true,
              fillColor: const Color(0xFF131722),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),

        // Başlık satırı
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.grey.withValues(alpha: 0.05),
            border: Border(
              bottom: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Text(
                  'Coin',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  'Fiyat',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  '24s Değişim',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Coin listesi
        Expanded(
          child: _filteredCoins.isEmpty
              ? Center(
                  child: _isLoadingAll
                      ? const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 16),
                            Text(
                              'Coinler yükleniyor...',
                              style: TextStyle(color: Colors.white70),
                            ),
                          ],
                        )
                      : _isSearching
                          ? const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.search_off, size: 64, color: Colors.white24),
                                SizedBox(height: 16),
                                Text(
                                  'Coin bulunamadı',
                                  style: TextStyle(color: Colors.white70, fontSize: 16),
                                ),
                              ],
                            )
                          : const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircularProgressIndicator(),
                                SizedBox(height: 16),
                                Text(
                                  'Market verileri yükleniyor...',
                                  style: TextStyle(color: Colors.white70),
                                ),
                              ],
                            ),
                )
              : RefreshIndicator(
                  onRefresh: _marketService.fetchMarketData,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _filteredCoins.length,
                    separatorBuilder: (context, index) => Divider(
                      height: 1,
                      color: Colors.white.withValues(alpha: 0.05),
                      indent: 16,
                      endIndent: 16,
                    ),
                    itemBuilder: (context, index) {
                      final coin = _filteredCoins[index];
                      return _buildCoinTile(coin);
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildCoinTile(CoinMarketData coin) {
    final isPositive = coin.changePercent24h >= 0;
    final changeColor = isPositive ? Colors.greenAccent : Colors.redAccent;

    // Sembolden asset adını çıkar (BTCUSDT -> BTC)
    final assetName = coin.symbol.replaceAll('USDT', '');

    return InkWell(
      onTap: () => _onCoinTap(coin),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            // Coin adı ve sembol
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        assetName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.grey.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Perp',
                          style: TextStyle(
                            fontSize: 9,
                            color: Colors.white54,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatVolume(coin.volume24h),
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            ),

            // Fiyat
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _formatPrice(coin.price),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '\$${_formatNumber(coin.volume24h * coin.price)}',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.white.withValues(alpha: 0.4),
                    ),
                  ),
                ],
              ),
            ),

            // 24h değişim
            Expanded(
              flex: 2,
              child: Container(
                alignment: Alignment.centerRight,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: changeColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${isPositive ? '+' : ''}${coin.changePercent24h.toStringAsFixed(2)}%',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: changeColor,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatPrice(double price) {
    if (price >= 1000) {
      return price.toStringAsFixed(0);
    } else if (price >= 1) {
      return price.toStringAsFixed(2);
    } else if (price >= 0.01) {
      return price.toStringAsFixed(4);
    } else {
      return price.toStringAsFixed(6);
    }
  }

  String _formatVolume(double volume) {
    if (volume >= 1000000000) {
      return '${(volume / 1000000000).toStringAsFixed(2)}B USDT';
    } else if (volume >= 1000000) {
      return '${(volume / 1000000).toStringAsFixed(2)}M USDT';
    } else if (volume >= 1000) {
      return '${(volume / 1000).toStringAsFixed(2)}K USDT';
    } else {
      return '${volume.toStringAsFixed(2)} USDT';
    }
  }

  String _formatNumber(double number) {
    if (number >= 1000000000) {
      return '${(number / 1000000000).toStringAsFixed(2)}B';
    } else if (number >= 1000000) {
      return '${(number / 1000000).toStringAsFixed(2)}M';
    } else if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(2)}K';
    } else {
      return number.toStringAsFixed(2);
    }
  }
}
