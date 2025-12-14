import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';

/// Modern coin seçici bottom sheet with API integration
class CoinSelectorSheet extends StatefulWidget {
  final String currentCoin;
  final List<String> coins;
  final Function(String) onCoinSelected;

  const CoinSelectorSheet({
    super.key,
    required this.currentCoin,
    required this.coins,
    required this.onCoinSelected,
  });

  static Future<void> show({
    required BuildContext context,
    required String currentCoin,
    required List<String> coins,
    required Function(String) onCoinSelected,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CoinSelectorSheet(
        currentCoin: currentCoin,
        coins: coins,
        onCoinSelected: onCoinSelected,
      ),
    );
  }

  @override
  State<CoinSelectorSheet> createState() => _CoinSelectorSheetState();
}

class _CoinSelectorSheetState extends State<CoinSelectorSheet> {
  late List<String> allCoins;
  late List<String> filteredCoins;
  final TextEditingController _searchController = TextEditingController();

  bool isLoading = false;
  String? selectedLetter;
  String? errorMessage;

  // Alfabetik harfler
  static const List<String> alphabet = [
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M',
    'N', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z'
  ];

  @override
  void initState() {
    super.initState();
    allCoins = widget.coins;
    filteredCoins = widget.coins;
    _searchController.addListener(_filterCoins);
    _fetchAllCoinsFromAPI();
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterCoins);
    _searchController.dispose();
    super.dispose();
  }

  // Binance Futures API'den tüm USDT pair'lerini çek
  Future<void> _fetchAllCoinsFromAPI() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await http.get(
        Uri.parse('https://fapi.binance.com/fapi/v1/exchangeInfo'),
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw TimeoutException('Coin listesi yüklenirken zaman aşımı');
        },
      );

      if (!mounted) return; // Check after async call

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final symbols = data['symbols'] as List;

        // Sadece USDT pair'lerini filtrele ve aktif olanları al
        final usdtPairs = symbols
            .where((symbol) =>
                symbol['symbol'].toString().endsWith('USDT') &&
                symbol['status'] == 'TRADING' &&
                symbol['quoteAsset'] == 'USDT')
            .map((symbol) => symbol['symbol'].toString())
            .toList();

        usdtPairs.sort(); // Alfabetik sırala

        if (!mounted) return; // Check before setState

        setState(() {
          allCoins = usdtPairs;
          filteredCoins = usdtPairs;
          isLoading = false;
        });
      } else {
        throw Exception('API error: ${response.statusCode}');
      }
    } catch (e) {
      if (!mounted) return; // Check before setState in catch block

      setState(() {
        isLoading = false;
        // Network hatası için daha kullanıcı dostu mesaj
        if (e.toString().contains('SocketException') || 
            e.toString().contains('TimeoutException') ||
            e.toString().contains('Unable to resolve host')) {
          errorMessage = 'İnternet bağlantısı yok. Varsayılan liste kullanılıyor.';
        } else {
          errorMessage = 'Futures coinler yüklenemedi. Varsayılan liste kullanılıyor.';
        }
        // Hata durumunda widget.coins kullan
        allCoins = widget.coins;
        filteredCoins = widget.coins;
      });
    }
  }

  void _filterCoins() {
    if (!mounted) return;

    final query = _searchController.text.toLowerCase();
    setState(() {
      filteredCoins = allCoins.where((coin) {
        final matchesSearch = query.isEmpty || coin.toLowerCase().contains(query);
        final matchesLetter = selectedLetter == null ||
                               coin.startsWith(selectedLetter!);
        return matchesSearch && matchesLetter;
      }).toList();
    });
  }

  void _selectLetter(String? letter) {
    if (!mounted) return;

    setState(() {
      selectedLetter = letter;
      _filterCoins();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Row(
              children: [
                const Icon(Icons.currency_bitcoin, color: Colors.orange),
                const SizedBox(width: 12),
                Text(
                  'Coin Seçin',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          // Search bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Ara... (BTC, ETH, SOL)',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: isLoading
                    ? const Padding(
                        padding: EdgeInsets.all(12.0),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : null,
                filled: true,
                fillColor: Colors.grey.withValues(alpha: 0.1),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),

          // Error message
          if (errorMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: Colors.orange, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        errorMessage!,
                        style: const TextStyle(fontSize: 11, color: Colors.orange),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 12),

          // Alfabetik harf filtresi
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: alphabet.length + 1, // +1 for "All" button
              itemBuilder: (context, index) {
                if (index == 0) {
                  // "Tümü" button
                  return _buildLetterChip('Tümü', selectedLetter == null);
                }
                final letter = alphabet[index - 1];
                final isSelected = selectedLetter == letter;
                return _buildLetterChip(letter, isSelected);
              },
            ),
          ),

          const SizedBox(height: 8),

          // Coin count
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              '${filteredCoins.length} coin',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ),

          const SizedBox(height: 8),

          // Coin list
          Expanded(
            child: filteredCoins.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off, size: 64, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text(
                          'Coin bulunamadı',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: filteredCoins.length,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemBuilder: (context, index) {
                      final coin = filteredCoins[index];
                      final isSelected = coin == widget.currentCoin;

                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        color: isSelected
                            ? Colors.blue.withValues(alpha: 0.15)
                            : null,
                        child: ListTile(
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isSelected
                                  ? Colors.blue.withValues(alpha: 0.2)
                                  : Colors.grey.withValues(alpha: 0.1),
                            ),
                            child: Icon(
                              Icons.currency_bitcoin,
                              color: isSelected ? Colors.blue : Colors.grey,
                            ),
                          ),
                          title: Text(
                            coin,
                            style: TextStyle(
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              color: isSelected ? Colors.blue : null,
                            ),
                          ),
                          trailing: isSelected
                              ? const Icon(Icons.check_circle, color: Colors.blue)
                              : null,
                          onTap: () {
                            widget.onCoinSelected(coin);
                            Navigator.pop(context);
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildLetterChip(String letter, bool isSelected) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Material(
        color: isSelected
            ? Colors.blue
            : Colors.grey.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: () {
            if (letter == 'Tümü') {
              _selectLetter(null);
            } else {
              _selectLetter(letter);
            }
          },
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(
              letter,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white70,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
