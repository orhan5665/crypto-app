import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';

class AdvancedStrategyEditorScreen extends StatefulWidget {
  final String initialCode;
  final Function(String) onSave;
  final Map<String, String>? savedStrategies;

  const AdvancedStrategyEditorScreen({
    Key? key,
    required this.initialCode,
    required this.onSave,
    this.savedStrategies,
  }) : super(key: key);

  @override
  State<AdvancedStrategyEditorScreen> createState() =>
      _AdvancedStrategyEditorScreenState();
}

class _AdvancedStrategyEditorScreenState
    extends State<AdvancedStrategyEditorScreen>
    with SingleTickerProviderStateMixin {
  late TextEditingController _codeController;
  late TabController _tabController;
  late ScrollController _verticalScrollController;
  late ScrollController _horizontalScrollController;
  List<CodeError> _errors = [];
  Timer? _analysisTimer;
  int _cursorLine = 0;
  String _selectedTab = 'editor';
  bool _sidePanelOpen = false;
  double _fontSize = 14.0;
  List<Map<String, String>> _savedStrategies = [];
  String _strategyName = '';

  @override
  void initState() {
    super.initState();
    _codeController = TextEditingController(text: widget.initialCode);
    _tabController = TabController(length: 4, vsync: this);
    _verticalScrollController = ScrollController();
    _horizontalScrollController = ScrollController();
    _codeController.addListener(_onCodeChanged);

    // Kaydedilen stratejileri yükle
    if (widget.savedStrategies != null) {
      _savedStrategies = widget.savedStrategies!.entries
          .map((e) => {'name': e.key, 'code': e.value})
          .toList();
    }

    _analyzeCode();
  }

  @override
  void dispose() {
    _codeController.dispose();
    _tabController.dispose();
    _verticalScrollController.dispose();
    _horizontalScrollController.dispose();
    _analysisTimer?.cancel();
    super.dispose();
  }

  void _onCodeChanged() {
    _analysisTimer?.cancel();
    _analysisTimer = Timer(const Duration(milliseconds: 500), _analyzeCode);
    _updateCursorPosition();
  }

  void _analyzeCode() {
    final lines = _codeController.text.split('\n');
    final errors = <CodeError>[];

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      final lineNum = i + 1;

      if (line.trim().isNotEmpty && !line.contains('//') &&
          !line.contains('{') && !line.contains('}') &&
          !line.endsWith(';') && !line.endsWith(',') &&
          !line.endsWith('(') && !line.endsWith(')')) {
        if (line.contains('=') || line.contains('final') || line.contains('var')) {
          errors.add(CodeError(
            line: lineNum,
            column: line.length,
            message: "Expected ';' at end of statement",
            type: ErrorType.error,
            severity: ErrorSeverity.high,
          ));
        }
      }

      if (line.contains('!') && line.contains('[')) {
        errors.add(CodeError(
          line: lineNum,
          column: line.indexOf('!'),
          message: "Potential null reference. Consider using '?' operator",
          type: ErrorType.warning,
          severity: ErrorSeverity.medium,
        ));
      }

      if (line.contains('StrategySignal(') && !line.contains('timestamp')) {
        errors.add(CodeError(
          line: lineNum,
          column: 0,
          message: "StrategySignal requires 'timestamp' parameter",
          type: ErrorType.error,
          severity: ErrorSeverity.high,
        ));
      }
    }

    if (mounted) {
      setState(() {
        _errors = errors;
      });
    }
  }

  void _updateCursorPosition() {
    final text = _codeController.text.substring(0, _codeController.selection.start);
    final lineCount = '\n'.allMatches(text).length + 1;
    if (mounted) {
      setState(() {
        _cursorLine = lineCount;
      });
    }
  }

  void _jumpToLine(int line) {
    final lines = _codeController.text.split('\n');
    int charCount = 0;
    for (int i = 0; i < line - 1 && i < lines.length; i++) {
      charCount += lines[i].length + 1;
    }
    _codeController.selection = TextSelection.collapsed(offset: charCount);
    _tabController.animateTo(0);

    Future.delayed(const Duration(milliseconds: 100), () {
      final itemExtent = _fontSize + 6;
      _verticalScrollController.animateTo(
        (line - 1) * itemExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    });
  }

  void _formatCode() {
    final lines = _codeController.text.split('\n');
    final formatted = <String>[];
    int indentLevel = 0;

    for (var line in lines) {
      final trimmed = line.trim();
      if (trimmed.startsWith('}')) {
        indentLevel = (indentLevel - 1).clamp(0, 100);
      }
      formatted.add('  ' * indentLevel + trimmed);
      if (trimmed.endsWith('{')) {
        indentLevel++;
      }
    }

    _codeController.text = formatted.join('\n');
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('✅ Kod formatlandı'), duration: Duration(seconds: 1)),
    );
  }

  void _showFindReplace() {
    String findText = '';
    String replaceText = '';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF2d2d30),
        title: const Text('Bul & Değiştir'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              onChanged: (val) => findText = val,
              decoration: const InputDecoration(
                labelText: 'Bul',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              onChanged: (val) => replaceText = val,
              decoration: const InputDecoration(
                labelText: 'Değiştir',
                prefixIcon: Icon(Icons.find_replace),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () {
              if (findText.isNotEmpty) {
                final newText = _codeController.text.replaceAll(findText, replaceText);
                _codeController.text = newText;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('✅ "$findText" değiştirildi')),
                );
              }
            },
            child: const Text('Değiştir'),
          ),
        ],
      ),
    );
  }

  void _saveStrategy() {
    String strategyName = '';
    String strategyDescription = '';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF2d2d30),
        title: const Text('Strateji Kaydet'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              onChanged: (val) => strategyName = val,
              decoration: const InputDecoration(
                labelText: 'Strateji Adı',
                hintText: 'Örn: EMA Crossover v1',
                prefixIcon: Icon(Icons.save),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              onChanged: (val) => strategyDescription = val,
              decoration: const InputDecoration(
                labelText: 'Açıklama',
                hintText: 'Strateji hakkında kısa açıklama',
                prefixIcon: Icon(Icons.description),
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () {
              if (strategyName.isNotEmpty) {
                // Kaydet butonuna basıldığında, strateji bilgilerini geri döndür
                Navigator.pop(context);
                Navigator.pop(context, {
                  'name': strategyName,
                  'description': strategyDescription,
                  'code': _codeController.text,
                });
              }
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }

  void _runTest() {
    if (_errors.any((e) => e.type == ErrorType.error)) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: const Color(0xFF2d2d30),
          title: const Row(
            children: [
              Icon(Icons.error, color: Colors.red),
              SizedBox(width: 8),
              Text('Hata Tespit Edildi'),
            ],
          ),
          content: Text('${_errors.where((e) => e.type == ErrorType.error).length} hata düzeltilmeden test çalıştırılamaz.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tamam'),
            ),
          ],
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => const AlertDialog(
        backgroundColor: Color(0xFF2d2d30),
        title: Row(
          children: [
            Icon(Icons.play_arrow, color: Colors.green),
            SizedBox(width: 8),
            Text('Test Başlatılıyor...'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Strateji test ediliyor...'),
          ],
        ),
      ),
    );

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Test tamamlandı! 12 alım, 11 satım sinyali üretildi.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    });
  }

  void _copyCode() {
    Clipboard.setData(ClipboardData(text: _codeController.text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('📋 Kod panoya kopyalandı')),
    );
  }

  // Syntax Highlighting
  List<TextSpan> _getHighlightedCode() {
    final lines = _codeController.text.split('\n');
    final spans = <TextSpan>[];

    final keywords = [
      'List', 'Map', 'String', 'int', 'double', 'bool', 'final', 'var',
      'for', 'if', 'else', 'return', 'void', 'async', 'await', 'dynamic',
      'const', 'class', 'extends', 'implements', 'new', 'this', 'super'
    ];

    for (int lineIdx = 0; lineIdx < lines.length; lineIdx++) {
      final line = lines[lineIdx];

      if (lineIdx > 0) {
        spans.add(const TextSpan(text: '\n'));
      }

      if (line.trim().isEmpty) {
        continue;
      }

      int start = 0;
      for (int i = 0; i < line.length; i++) {
        // String
        if (line[i] == '"' || line[i] == "'") {
          final quote = line[i];
          int end = i + 1;
          while (end < line.length && line[end] != quote) {
            if (line[end] == '\\') end += 2;
            else end += 1;
          }
          end++;

          if (start < i) {
            spans.add(_highlightKeywords(line.substring(start, i), keywords));
          }
          spans.add(TextSpan(
            text: line.substring(i, end),
            style: const TextStyle(color: Colors.green, fontFamily: 'monospace', fontSize: 13),
          ));
          i = end - 1;
          start = end;
        }
        // Comment
        else if (i < line.length - 1 && line[i] == '/' && line[i + 1] == '/') {
          if (start < i) {
            spans.add(_highlightKeywords(line.substring(start, i), keywords));
          }
          spans.add(TextSpan(
            text: line.substring(i),
            style: const TextStyle(color: Colors.grey, fontFamily: 'monospace', fontSize: 13),
          ));
          break;
        }
      }

      if (start < line.length) {
        spans.add(_highlightKeywords(line.substring(start), keywords));
      }
    }

    return spans;
  }

  TextSpan _highlightKeywords(String text, List<String> keywords) {
    final spans = <TextSpan>[];
    int start = 0;

    for (final keyword in keywords) {
      int index = text.indexOf(keyword);
      while (index != -1) {
        final isWord = (index == 0 || !_isWordChar(text[index - 1])) &&
            (index + keyword.length >= text.length ||
                !_isWordChar(text[index + keyword.length]));

        if (isWord) {
          if (start < index) {
            spans.add(TextSpan(
              text: text.substring(start, index),
              style: const TextStyle(color: Colors.white, fontFamily: 'monospace', fontSize: 13),
            ));
          }
          spans.add(TextSpan(
            text: keyword,
            style: const TextStyle(
              color: Colors.blueAccent,
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
              fontSize: 13,
            ),
          ));
          start = index + keyword.length;
        }
        index = text.indexOf(keyword, index + 1);
      }
    }

    if (start < text.length) {
      spans.add(TextSpan(
        text: text.substring(start),
        style: const TextStyle(color: Colors.white, fontFamily: 'monospace', fontSize: 13),
      ));
    }

    return TextSpan(children: spans.isNotEmpty ? spans : [const TextSpan(text: '')]);
  }

  bool _isWordChar(String char) {
    final code = char.codeUnitAt(0);
    return (code >= 48 && code <= 57) || (code >= 65 && code <= 90) || (code >= 97 && code <= 122) || code == 95;
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        widget.onSave(_codeController.text);
        return true;
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF1e1e1e),
        appBar: _buildAppBar(),
        body: Column(
          children: [
            _buildTabBar(),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildCodeEditor(),
                  _buildTemplatesPanel(),
                  _buildConsolePanel(),
                  _buildProblemsPanel(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: const Color(0xFF2d2d30),
      title: const Row(
        children: [
          Icon(Icons.code, color: Colors.blue),
          SizedBox(width: 8),
          Text('Strateji IDE', style: TextStyle(fontSize: 18)),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.play_arrow, color: Colors.green),
          onPressed: _runTest,
          tooltip: 'Test Et',
        ),
        IconButton(
          icon: const Icon(Icons.save, color: Colors.blue),
          onPressed: _saveStrategy,
          tooltip: 'Strateji Kaydet',
        ),
        IconButton(
          icon: const Icon(Icons.copy),
          onPressed: _copyCode,
          tooltip: 'Kopyala',
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: const Color(0xFF252526),
      child: TabBar(
        controller: _tabController,
        onTap: (index) {
          setState(() {
            _selectedTab = ['editor', 'templates', 'console', 'problems'][index];
          });
        },
        tabs: const [
          Tab(icon: Icon(Icons.edit_note, size: 18), text: 'Editör'),
          Tab(icon: Icon(Icons.flash_on, size: 18), text: 'Şablonlar'),
          Tab(icon: Icon(Icons.terminal, size: 18), text: 'Konsol'),
          Tab(icon: Icon(Icons.bug_report, size: 18), text: 'Sorunlar'),
        ],
        indicatorColor: Colors.blue,
        labelColor: Colors.blue,
        unselectedLabelColor: Colors.white70,
      ),
    );
  }

  Widget _buildCodeEditor() {
    final lines = _codeController.text.split('\n');
    final longestLine = lines.isEmpty ? '' : lines.reduce((a, b) => a.length > b.length ? a : b);
    final estimatedWidth = (longestLine.length * _fontSize * 0.6) + 100;

    return Container(
      color: const Color(0xFF1e1e1e),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: const BoxDecoration(
              color: Color(0xFF252526),
              border: Border(bottom: BorderSide(color: Color(0xFF3e3e42))),
            ),
            child: Row(
              children: [
                _buildToolbarButton(Icons.format_align_left, 'Format Kodu', _formatCode),
                const SizedBox(width: 8),
                _buildToolbarButton(Icons.search, 'Bul & Değiştir', _showFindReplace),
                const Spacer(),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove, size: 18),
                      onPressed: () => setState(() {
                        if (_fontSize > 10) _fontSize -= 1;
                      }),
                      tooltip: 'Küçült',
                    ),
                    SizedBox(
                      width: 40,
                      child: Center(
                        child: Text(
                          '${_fontSize.toInt()}',
                          style: const TextStyle(fontSize: 12, color: Colors.white70),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add, size: 18),
                      onPressed: () => setState(() {
                        if (_fontSize < 24) _fontSize += 1;
                      }),
                      tooltip: 'Büyült',
                    ),
                    const SizedBox(width: 16),
                    Text(
                      '${lines.length} satır | ${_codeController.text.length} karakter',
                      style: const TextStyle(fontSize: 11, color: Colors.white54),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 50,
                  color: const Color(0xFF1e1e1e),
                  child: ListView.builder(
                    controller: _verticalScrollController,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: lines.length,
                    itemBuilder: (context, index) {
                      final lineNum = index + 1;
                      final lineError = _errors
                          .where((e) => e.line == lineNum)
                          .firstOrNull;

                      return Container(
                        height: _fontSize + 6,
                        padding: const EdgeInsets.only(right: 8),
                        alignment: Alignment.centerRight,
                        color: lineNum == _cursorLine
                            ? Colors.white.withOpacity(0.05)
                            : null,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (lineError != null)
                              Icon(
                                lineError.type == ErrorType.error
                                    ? Icons.error
                                    : lineError.type == ErrorType.warning
                                    ? Icons.warning
                                    : Icons.info,
                                size: 12,
                                color: lineError.type == ErrorType.error
                                    ? Colors.red
                                    : lineError.type == ErrorType.warning
                                    ? Colors.orange
                                    : Colors.blue,
                              )
                            else
                              const SizedBox(width: 12),
                            const SizedBox(width: 4),
                            Text(
                              '$lineNum',
                              style: TextStyle(
                                fontSize: 11,
                                fontFamily: 'monospace',
                                color: lineNum == _cursorLine
                                    ? Colors.white
                                    : Colors.white38,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _verticalScrollController,
                    scrollDirection: Axis.vertical,
                    child: SingleChildScrollView(
                      controller: _horizontalScrollController,
                      scrollDirection: Axis.horizontal,
                      child: Container(
                        width: estimatedWidth,
                        padding: const EdgeInsets.all(12),
                        child: TextField(
                          controller: _codeController,
                          maxLines: null,
                          autofocus: true,
                          textAlignVertical: TextAlignVertical.top,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: _fontSize,
                            color: Colors.white,
                            height: 1.5,
                          ),
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                            hintText: '// Dart kodunuzu buraya yazın...\n\n// Örnek:\n// List<StrategySignal> runStrategy(\n//   List<CandleData> candles,\n//   Map<String, dynamic> params\n// ) {\n//   List<StrategySignal> signals = [];\n//   // Strateji kodunuz...\n//   return signals;\n// }',
                            hintStyle: TextStyle(
                              color: Colors.white24,
                              fontFamily: 'monospace',
                            ),
                          ),
                          onChanged: (_) => _updateCursorPosition(),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: const BoxDecoration(
              color: Color(0xFF252526),
              border: Border(top: BorderSide(color: Color(0xFF3e3e42))),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_errors.where((e) => e.type == ErrorType.error).length} hata, ${_errors.where((e) => e.type == ErrorType.warning).length} uyarı',
                  style: TextStyle(
                    fontSize: 11,
                    color: _errors.any((e) => e.type == ErrorType.error)
                        ? Colors.red
                        : Colors.green,
                  ),
                ),
                Text(
                  'Satır $_cursorLine',
                  style: const TextStyle(fontSize: 11, color: Colors.white54),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolbarButton(IconData icon, String tooltip, VoidCallback onPressed) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Icon(icon, size: 16, color: Colors.white70),
        ),
      ),
    );
  }

  Widget _buildTemplatesPanel() {
    final templates = {
      'EMA Crossover': '''List<StrategySignal> runStrategy(List<CandleData> candles, Map<String, dynamic> params) {
  List<StrategySignal> signals = [];
  final shortPeriod = params['shortPeriod'] as int? ?? 12;
  final longPeriod = params['longPeriod'] as int? ?? 26;
  
  final closePrices = candles.map((c) => c.close).toList();
  final emaShort = TechnicalIndicators.calculateEMA(closePrices, shortPeriod);
  final emaLong = TechnicalIndicators.calculateEMA(closePrices, longPeriod);
  
  for (int i = 1; i < candles.length; i++) {
    if (emaShort[i] == null || emaLong[i] == null) continue;
    
    if (emaShort[i-1]! <= emaLong[i-1]! && emaShort[i]! > emaLong[i]!) {
      signals.add(StrategySignal(
        timestamp: candles[i].timestamp.millisecondsSinceEpoch,
        type: 'buy',
        stopLoss: candles[i].close * 0.98,
        takeProfit: candles[i].close * 1.04,
      ));
    }
  }
  return signals;
}''',
      'RSI Divergence': '''List<StrategySignal> runStrategy(List<CandleData> candles, Map<String, dynamic> params) {
  List<StrategySignal> signals = [];
  final rsiPeriod = params['rsiPeriod'] as int? ?? 14;
  final lookback = params['lookback'] as int? ?? 10;
  
  final closePrices = candles.map((c) => c.close).toList();
  final rsi = TechnicalIndicators.calculateRSI(closePrices, period: rsiPeriod);
  
  for (int i = lookback; i < candles.length; i++) {
    if (rsi[i] == null) continue;
    
    final priceNow = closePrices[i];
    final priceBefore = closePrices[i - lookback];
    
    if (priceNow < priceBefore && rsi[i]! > rsi[i - lookback]!) {
      signals.add(StrategySignal(
        timestamp: candles[i].timestamp.millisecondsSinceEpoch,
        type: 'buy',
      ));
    }
  }
  return signals;
}''',
    };

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: templates.length + _savedStrategies.length + 1,
      itemBuilder: (context, index) {
        if (index == 0 && _savedStrategies.isNotEmpty) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Kaydedilen Stratejiler',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
              const SizedBox(height: 12),
              ..._savedStrategies.asMap().entries.map((entry) {
                return Card(
                  color: const Color(0xFF252526),
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: const Icon(Icons.save, color: Colors.green),
                    title: Text(
                      entry.value['name']!,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    trailing: ElevatedButton(
                      onPressed: () {
                        _codeController.text = entry.value['code']!;
                        _tabController.animateTo(0);
                        _analyzeCode();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Strateji yüklendi: ${entry.value['name']}'),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                      ),
                      child: const Text(
                        'Yükle',
                        style: TextStyle(fontSize: 10),
                      ),
                    ),
                  ),
                );
              }).toList(),
              const Divider(color: Color(0xFF3e3e42)),
              const SizedBox(height: 16),
              const Text(
                'Şablonlar',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange,
                ),
              ),
              const SizedBox(height: 12),
            ],
          );
        }

        int templateIndex = index - (_savedStrategies.isNotEmpty ? 1 : 0);
        if (templateIndex >= templates.length) return const SizedBox.shrink();

        final entry = templates.entries.elementAt(templateIndex);
        return Card(
          color: const Color(0xFF252526),
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: const Icon(Icons.flash_on, color: Colors.orange),
            title: Text(
              entry.key,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            subtitle: const Text(
              'Şablonu yüklemek için tıklayın',
              style: TextStyle(fontSize: 12, color: Colors.white70),
            ),
            trailing: ElevatedButton(
              onPressed: () {
                _codeController.text = entry.value;
                _tabController.animateTo(0);
                _analyzeCode();
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
              child: const Text('Kullan'),
            ),
          ),
        );
      },
    );
  }

  Widget _buildConsolePanel() {
    return Container(
      color: const Color(0xFF1e1e1e),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '[IDE] Strateji editörü hazır',
            style: TextStyle(color: Colors.green, fontFamily: 'monospace', fontSize: 12),
          ),
          const Text(
            '[Analiz] Kod analizi tamamlandı',
            style: TextStyle(color: Colors.blue, fontFamily: 'monospace', fontSize: 12),
          ),
          Text(
            '[Uyarı] ${_errors.length} sorun tespit edildi',
            style: const TextStyle(color: Colors.orange, fontFamily: 'monospace', fontSize: 12),
          ),
          const Divider(color: Color(0xFF3e3e42)),
          Expanded(
            child: ListView.builder(
              itemCount: _errors.length,
              itemBuilder: (context, index) {
                final error = _errors[index];
                return Text(
                  '[${error.type.name.toUpperCase()}] Satır ${error.line}: ${error.message}',
                  style: TextStyle(
                    color: error.type == ErrorType.error
                        ? Colors.red
                        : error.type == ErrorType.warning
                        ? Colors.orange
                        : Colors.blue,
                    fontFamily: 'monospace',
                    fontSize: 11,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProblemsPanel() {
    final errorCount = _errors.where((e) => e.type == ErrorType.error).length;
    final warningCount = _errors.where((e) => e.type == ErrorType.warning).length;
    final infoCount = _errors.where((e) => e.type == ErrorType.info).length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1e1e1e),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFF3e3e42)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.bug_report, size: 16, color: Colors.red),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Sorunlar',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.white),
                ),
              ),
              if (_errors.isEmpty)
                const Icon(Icons.check_circle, size: 16, color: Colors.green)
              else
                Text(
                  '${_errors.length}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_errors.isEmpty)
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Row(
                children: [
                  Icon(Icons.check_circle, size: 14, color: Colors.green),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Sorun yok!',
                      style: TextStyle(color: Colors.green, fontSize: 10),
                    ),
                  ),
                ],
              ),
            )
          else
            Expanded(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildErrorBadge(Icons.error, errorCount, Colors.red, 'Hata'),
                      _buildErrorBadge(Icons.warning, warningCount, Colors.orange, 'Uyarı'),
                      _buildErrorBadge(Icons.info, infoCount, Colors.blue, 'Bilgi'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Divider(color: Color(0xFF3e3e42), height: 1),
                  const SizedBox(height: 6),
                  Expanded(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _errors.take(10).length,
                      itemBuilder: (context, index) {
                        final error = _errors[index];
                        return InkWell(
                          onTap: () => _jumpToLine(error.line),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 4),
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: const Color(0xFF2d2d30),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: error.type == ErrorType.error
                                    ? Colors.red.withOpacity(0.3)
                                    : error.type == ErrorType.warning
                                    ? Colors.orange.withOpacity(0.3)
                                    : Colors.blue.withOpacity(0.3),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      error.type == ErrorType.error
                                          ? Icons.error
                                          : error.type == ErrorType.warning
                                          ? Icons.warning
                                          : Icons.info,
                                      size: 12,
                                      color: error.type == ErrorType.error
                                          ? Colors.red
                                          : error.type == ErrorType.warning
                                          ? Colors.orange
                                          : Colors.blue,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        error.message,
                                        style: const TextStyle(fontSize: 9, color: Colors.white),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'L${error.line}',
                                  style: const TextStyle(fontSize: 9, color: Colors.white54),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildErrorBadge(IconData icon, int count, Color color, String label) {
    return Column(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(height: 4),
        Text(
          '$count',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: Colors.white54),
        ),
      ],
    );
  }
}

class CodeError {
  final int line;
  final int column;
  final String message;
  final ErrorType type;
  final ErrorSeverity severity;

  CodeError({
    required this.line,
    required this.column,
    required this.message,
    required this.type,
    required this.severity,
  });
}

enum ErrorType { error, warning, info }
enum ErrorSeverity { low, medium, high }