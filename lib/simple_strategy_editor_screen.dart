import 'package:flutter/material.dart';
import 'services/strategy_builder.dart';

/// Kod snippet modeli
class CodeSnippet {
  final String title;
  final String code;
  final String description;
  final IconData icon;

  CodeSnippet({
    required this.title,
    required this.code,
    required this.description,
    required this.icon,
  });
}

/// Snippet kategorisi
class SnippetCategory {
  final String name;
  final IconData icon;
  final List<CodeSnippet> snippets;

  SnippetCategory({
    required this.name,
    required this.icon,
    required this.snippets,
  });
}

/// Basitleştirilmiş strateji editörü
class SimpleStrategyEditorScreen extends StatefulWidget {
  const SimpleStrategyEditorScreen({super.key});

  @override
  State<SimpleStrategyEditorScreen> createState() =>
      _SimpleStrategyEditorScreenState();
}

class _SimpleStrategyEditorScreenState
    extends State<SimpleStrategyEditorScreen> {
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final ScrollController _codeScrollController = ScrollController();
  final ScrollController _lineNumberScrollController = ScrollController();

  String? _selectedExample;
  bool _showSnippets = true;
  String? _expandedCategory;

  @override
  void initState() {
    super.initState();
    _codeController.text = _getStarterTemplate();

    // Kod scroll ile satır numarası scroll'unu senkronize et
    _codeScrollController.addListener(() {
      if (_lineNumberScrollController.hasClients) {
        _lineNumberScrollController.jumpTo(_codeScrollController.offset);
      }
    });
  }

  String _getStarterTemplate() {
    return '''// Strateji kodunuzu buraya yazın
// Sol taraftaki kod snippet'lerini kullanabilirsiniz

// Örnek:
final shortEma = ctx.ema(12);
final longEma = ctx.ema(26);

for (int i = 1; i < ctx.candles.length; i++) {
  if (shortEma[i] == null || longEma[i] == null) continue;

  // Golden Cross
  if (shortEma[i-1]! <= longEma[i-1]! &&
      shortEma[i]! > longEma[i]!) {
    ctx.buy(i,
      stopLoss: ctx.autoStopLoss(i),
      takeProfit: ctx.autoTakeProfit(i),
    );
  }
}
''';
  }

  /// Snippet kategorilerini getir
  List<SnippetCategory> _getSnippetCategories() {
    return [
      SnippetCategory(
        name: 'Parametreler',
        icon: Icons.settings,
        snippets: [
          CodeSnippet(
            title: 'Integer Parametre',
            code: 'final myParam = ctx.getInt(\'myParam\', defaultValue: 14);',
            description: 'Sayısal parametre oku',
            icon: Icons.pin,
          ),
          CodeSnippet(
            title: 'Double Parametre',
            code:
                'final myValue = ctx.getDouble(\'myValue\', defaultValue: 2.0);',
            description: 'Ondalıklı parametre',
            icon: Icons.looks_two,
          ),
          CodeSnippet(
            title: 'Boolean Parametre',
            code:
                'final useFilter = ctx.getBool(\'useFilter\', defaultValue: true);',
            description: 'Doğru/yanlış değer',
            icon: Icons.toggle_on,
          ),
        ],
      ),
      SnippetCategory(
        name: 'İndikatörler',
        icon: Icons.show_chart,
        snippets: [
          CodeSnippet(
            title: 'EMA',
            code: 'final ema20 = ctx.ema(20);',
            description: 'Üstel hareketli ortalama',
            icon: Icons.trending_up,
          ),
          CodeSnippet(
            title: 'SMA',
            code: 'final sma50 = ctx.sma(50);',
            description: 'Basit hareketli ortalama',
            icon: Icons.show_chart,
          ),
          CodeSnippet(
            title: 'RSI',
            code: 'final rsiValues = ctx.rsi(period: 14);',
            description: 'Göreceli güç endeksi',
            icon: Icons.track_changes,
          ),
          CodeSnippet(
            title: 'MACD',
            code: '''final macdData = ctx.macd(
  fastPeriod: 12,
  slowPeriod: 26,
  signalPeriod: 9,
);
final histogram = macdData['histogram']!;
final macdLine = macdData['macd']!;''',
            description: 'MACD indikatörü',
            icon: Icons.analytics,
          ),
          CodeSnippet(
            title: 'Bollinger Bands',
            code: '''final bbData = ctx.bollingerBands(period: 20, stdDev: 2.0);
final upper = bbData['upper']!;
final lower = bbData['lower']!;
final middle = bbData['middle']!;''',
            description: 'Bollinger bantları',
            icon: Icons.architecture,
          ),
          CodeSnippet(
            title: 'ATR',
            code: 'final atrValues = ctx.atr(period: 14);',
            description: 'Ortalama gerçek aralık',
            icon: Icons.swap_vert,
          ),
        ],
      ),
      SnippetCategory(
        name: 'Döngüler & Koşullar',
        icon: Icons.loop,
        snippets: [
          CodeSnippet(
            title: 'Temel Döngü',
            code: '''for (int i = 1; i < ctx.candles.length; i++) {
  // Kodunuz buraya
}''',
            description: 'Tüm mumları kontrol et',
            icon: Icons.repeat,
          ),
          CodeSnippet(
            title: 'Null Kontrolü',
            code: 'if (myIndicator[i] == null) continue;',
            description: 'Geçersiz değerleri atla',
            icon: Icons.check_circle_outline,
          ),
          CodeSnippet(
            title: 'If Koşulu',
            code: '''if (condition1 && condition2) {
  // Kodunuz buraya
}''',
            description: 'Koşullu ifade',
            icon: Icons.compare_arrows,
          ),
          CodeSnippet(
            title: 'If-Else',
            code: '''if (condition) {
  // Doğruysa
} else {
  // Yanlışsa
}''',
            description: 'Koşul ve alternatif',
            icon: Icons.alt_route,
          ),
        ],
      ),
      SnippetCategory(
        name: 'Sinyaller',
        icon: Icons.notifications_active,
        snippets: [
          CodeSnippet(
            title: 'Alış Sinyali (Basit)',
            code: 'ctx.buy(i);',
            description: 'Basit alış',
            icon: Icons.arrow_upward,
          ),
          CodeSnippet(
            title: 'Alış Sinyali (SL/TP)',
            code: '''ctx.buy(i,
  stopLoss: ctx.autoStopLoss(i, percent: 2.0),
  takeProfit: ctx.autoTakeProfit(i, percent: 4.0),
);''',
            description: 'Stop loss ve take profit ile',
            icon: Icons.add_circle,
          ),
          CodeSnippet(
            title: 'Satış Sinyali',
            code: 'ctx.sell(i);',
            description: 'Satış sinyali ver',
            icon: Icons.arrow_downward,
          ),
          CodeSnippet(
            title: 'Manuel SL/TP',
            code: '''final price = ctx.closePrices[i];
ctx.buy(i,
  stopLoss: price * 0.98,
  takeProfit: price * 1.04,
);''',
            description: 'Manuel fiyat belirleme',
            icon: Icons.edit,
          ),
        ],
      ),
      SnippetCategory(
        name: 'Veri Erişimi',
        icon: Icons.data_array,
        snippets: [
          CodeSnippet(
            title: 'Kapanış Fiyatı',
            code: 'final price = ctx.closePrices[i];',
            description: 'Mum kapanış fiyatı',
            icon: Icons.price_change,
          ),
          CodeSnippet(
            title: 'Açılış Fiyatı',
            code: 'final open = ctx.openPrices[i];',
            description: 'Mum açılış fiyatı',
            icon: Icons.open_in_new,
          ),
          CodeSnippet(
            title: 'Yüksek/Düşük',
            code: '''final high = ctx.highPrices[i];
final low = ctx.lowPrices[i];''',
            description: 'Min/max fiyatlar',
            icon: Icons.height,
          ),
          CodeSnippet(
            title: 'Önceki Değer',
            code: 'final prevValue = myIndicator[i-1];',
            description: 'Bir önceki mum',
            icon: Icons.history,
          ),
        ],
      ),
      SnippetCategory(
        name: 'Koşul Örnekleri',
        icon: Icons.rule,
        snippets: [
          CodeSnippet(
            title: 'Kesişim (Yukarı)',
            code: 'if (fast[i-1]! <= slow[i-1]! && fast[i]! > slow[i]!) {',
            description: 'İki çizgi kesişimi (yükseliş)',
            icon: Icons.trending_up,
          ),
          CodeSnippet(
            title: 'Kesişim (Aşağı)',
            code: 'if (fast[i-1]! >= slow[i-1]! && fast[i]! < slow[i]!) {',
            description: 'İki çizgi kesişimi (düşüş)',
            icon: Icons.trending_down,
          ),
          CodeSnippet(
            title: 'Seviye Üstü',
            code: 'if (rsi[i]! > 70) {',
            description: 'Değer eşik üstünde',
            icon: Icons.north,
          ),
          CodeSnippet(
            title: 'Seviye Altı',
            code: 'if (rsi[i]! < 30) {',
            description: 'Değer eşik altında',
            icon: Icons.south,
          ),
          CodeSnippet(
            title: 'Aralıkta',
            code: 'if (value[i]! > lower && value[i]! < upper) {',
            description: 'Değer iki sınır arasında',
            icon: Icons.vertical_align_center,
          ),
        ],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0a0e27),
      appBar: AppBar(
        title: const Text('✨ Basit Strateji Editörü'),
        backgroundColor: const Color(0xFF1e222d),
        actions: [
          IconButton(
            icon: Icon(_showSnippets ? Icons.code_off : Icons.code),
            onPressed: () => setState(() => _showSnippets = !_showSnippets),
            tooltip: _showSnippets
                ? 'Snippet\'leri Gizle'
                : 'Snippet\'leri Göster',
          ),
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveStrategy,
            tooltip: 'Kaydet',
          ),
        ],
      ),
      body: Row(
        children: [
          // Sol panel - Kod snippet'leri
          if (_showSnippets)
            Container(
              width: 280,
              color: const Color(0xFF1e222d),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    child: const Row(
                      children: [
                        Icon(Icons.code, size: 20, color: Colors.white70),
                        SizedBox(width: 8),
                        Text(
                          'Kod Snippet\'leri',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: Colors.white12),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(8),
                      children: _getSnippetCategories().map((category) {
                        return _buildCategoryCard(category);
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),

          // Orta panel - Kod editörü
          Expanded(
            flex: 3,
            child: Column(
              children: [
                // Üst bilgiler
                Container(
                  padding: const EdgeInsets.all(12),
                  color: const Color(0xFF1e222d),
                  child: Column(
                    children: [
                      TextField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Strateji Adı',
                          hintText: 'Örn: Benim EMA Stratejim',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        style: const TextStyle(color: Colors.white),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _descController,
                        decoration: const InputDecoration(
                          labelText: 'Açıklama',
                          hintText: 'Bu strateji ne yapar?',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        style: const TextStyle(color: Colors.white),
                        maxLines: 2,
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Colors.white12),
                // Kod editörü (satır numaraları ile)
                Expanded(
                  child: Container(
                    color: const Color(0xFF131722),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Satır numaraları
                        Container(
                          width: 50,
                          color: const Color(0xFF1e222d),
                          child: SingleChildScrollView(
                            controller: _lineNumberScrollController,
                            physics: const NeverScrollableScrollPhysics(),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 8,
                              ),
                              child: _buildLineNumbers(),
                            ),
                          ),
                        ),
                        // Kod alanı
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: TextField(
                              controller: _codeController,
                              scrollController: _codeScrollController,
                              maxLines: null,
                              expands: true,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 13,
                                color: Colors.white,
                                height: 1.5,
                              ),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                hintText: '// Kodunuzu buraya yazın...',
                                hintStyle: TextStyle(color: Colors.white30),
                              ),
                              onChanged: (value) => setState(() {}),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Sağ panel - Hazır örnekler
          Container(
            width: 250,
            color: const Color(0xFF1e222d),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  child: const Text(
                    '📚 Hazır Örnekler',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                const Divider(height: 1, color: Colors.white12),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(8),
                    children: [
                      ...SimpleStrategyExamples.getAllExamples().entries.map((
                        entry,
                      ) {
                        return Card(
                          color: const Color(0xFF131722),
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            dense: true,
                            title: Text(
                              entry.key,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                                fontSize: 12,
                              ),
                            ),
                            trailing: const Icon(
                              Icons.arrow_forward,
                              color: Colors.white54,
                              size: 16,
                            ),
                            onTap: () => _loadExample(entry.key, entry.value),
                            selected: _selectedExample == entry.key,
                            selectedTileColor: Colors.blue.withValues(
                              alpha: 0.1,
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Satır numaralarını oluştur
  Widget _buildLineNumbers() {
    final lines = _codeController.text.split('\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(lines.length, (index) {
        return SizedBox(
          height: 13 * 1.5,
          child: Text(
            '${index + 1}',
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 12,
              color: Colors.white30,
              height: 1.5,
            ),
          ),
        );
      }),
    );
  }

  /// Kategori kartı oluştur
  Widget _buildCategoryCard(SnippetCategory category) {
    final isExpanded = _expandedCategory == category.name;

    return Card(
      color: const Color(0xFF131722),
      margin: const EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          ListTile(
            dense: true,
            leading: Icon(category.icon, size: 18, color: Colors.blue),
            title: Text(
              category.name,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
            trailing: Icon(
              isExpanded ? Icons.expand_less : Icons.expand_more,
              color: Colors.white54,
            ),
            onTap: () {
              setState(() {
                _expandedCategory = isExpanded ? null : category.name;
              });
            },
          ),
          if (isExpanded) ...[
            const Divider(height: 1, color: Colors.white12),
            ...category.snippets.map((snippet) => _buildSnippetItem(snippet)),
          ],
        ],
      ),
    );
  }

  /// Snippet item oluştur
  Widget _buildSnippetItem(CodeSnippet snippet) {
    return InkWell(
      onTap: () => _insertSnippet(snippet.code),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Icon(snippet.icon, size: 14, color: Colors.greenAccent),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    snippet.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    snippet.description,
                    style: const TextStyle(color: Colors.white30, fontSize: 9),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.add_circle_outline,
              size: 16,
              color: Colors.white30,
            ),
          ],
        ),
      ),
    );
  }

  /// Snippet'i koda ekle
  void _insertSnippet(String code) {
    final currentText = _codeController.text;
    final cursorPosition = _codeController.selection.base.offset;

    String newText;
    int newCursorPos;

    if (cursorPosition == -1 || cursorPosition == currentText.length) {
      // Cursor en sonda veya seçim yok - sona ekle
      newText = '$currentText\n$code';
      newCursorPos = newText.length;
    } else {
      // Cursor ortada - o noktaya ekle
      newText =
          '${currentText.substring(0, cursorPosition)}\n$code\n${currentText.substring(cursorPosition)}';
      newCursorPos = cursorPosition + code.length + 2;
    }

    setState(() {
      _codeController.text = newText;
      _codeController.selection = TextSelection.fromPosition(
        TextPosition(offset: newCursorPos),
      );
    });

    // Feedback
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('✅ Kod eklendi'),
        duration: Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _loadExample(String name, String code) {
    setState(() {
      _selectedExample = name;
      _codeController.text = code;
      _nameController.text = name;
      _descController.text = 'Hazır örnek: $name';
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ "$name" yüklendi'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _saveStrategy() {
    if (_nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('❌ Lütfen strateji adı girin'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_codeController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('❌ Strateji kodu boş olamaz'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // TODO: Stratejiyi kaydet (StrategyManager'a ekle)

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ "${_nameController.text}" kaydedildi!'),
        backgroundColor: Colors.green,
      ),
    );

    // Geri dön
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _descController.dispose();
    _codeScrollController.dispose();
    _lineNumberScrollController.dispose();
    super.dispose();
  }
}
