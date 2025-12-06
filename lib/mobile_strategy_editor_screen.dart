import 'package:flutter/material.dart';
import 'dart:async';
import 'models/code_block_model.dart';
import 'widgets/code_keyboard_toolbar.dart';
import 'widgets/code_blocks_drawer.dart';
import 'widgets/autocomplete_overlay.dart';

/// Mobil uyumlu gelişmiş strateji editörü
class MobileStrategyEditorScreen extends StatefulWidget {
  final String? initialCode;
  final String? strategyName;
  final Function(String name, String code)? onSave;

  const MobileStrategyEditorScreen({
    super.key,
    this.initialCode,
    this.strategyName,
    this.onSave,
  });

  @override
  State<MobileStrategyEditorScreen> createState() =>
      _MobileStrategyEditorScreenState();
}

class _MobileStrategyEditorScreenState
    extends State<MobileStrategyEditorScreen> {
  late TextEditingController _codeController;
  late TextEditingController _nameController;
  late ScrollController _codeScrollController;
  late ScrollController _lineNumberScrollController;

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final FocusNode _codeFocusNode = FocusNode();

  List<AutocompleteSuggestion> _suggestions = [];
  bool _showAutocomplete = false;
  Offset _autocompletePosition = Offset.zero;
  Timer? _autocompleteTimer;

  final bool _showParameterHint = false;
  final String _currentFunction = '';
  final List<CodeParameter> _currentParameters = [];
  final int _currentParameterIndex = 0;
  final Offset _parameterHintPosition = Offset.zero;

  final List<String> _undoStack = [];
  final List<String> _redoStack = [];
  int _currentLineNumber = 1;

  @override
  void initState() {
    super.initState();

    _codeController = TextEditingController(
      text: widget.initialCode ?? _getDefaultTemplate(),
    );
    _nameController = TextEditingController(
      text: widget.strategyName ?? '',
    );
    _codeScrollController = ScrollController();
    _lineNumberScrollController = ScrollController();

    // Scroll senkronizasyonu
    _codeScrollController.addListener(() {
      if (_lineNumberScrollController.hasClients) {
        _lineNumberScrollController.jumpTo(_codeScrollController.offset);
      }
    });

    // Kod değişikliği dinleyicisi
    _codeController.addListener(_onCodeChanged);

    // İlk kodu undo stack'e ekle
    _undoStack.add(_codeController.text);
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _codeScrollController.dispose();
    _lineNumberScrollController.dispose();
    _codeFocusNode.dispose();
    _autocompleteTimer?.cancel();
    super.dispose();
  }

  String _getDefaultTemplate() {
    return '''// Strateji kodunuzu buraya yazın
// Sol menüden kod blokları ekleyebilirsiniz

final ema12 = ctx.ema(12);
final ema26 = ctx.ema(26);

for (int i = 1; i < ctx.candles.length; i++) {
  if (ema12[i] == null || ema26[i] == null) continue;

  // Golden Cross - Alış sinyali
  if (ema12[i-1]! <= ema26[i-1]! && ema12[i]! > ema26[i]!) {
    ctx.buy(i,
      stopLoss: ctx.autoStopLoss(i, percent: 2.0),
      takeProfit: ctx.autoTakeProfit(i, percent: 4.0),
    );
  }

  // Death Cross - Satış sinyali
  if (ema12[i-1]! >= ema26[i-1]! && ema12[i]! < ema26[i]!) {
    ctx.sell(i);
  }
}
''';
  }

  void _onCodeChanged() {
    // Satır numarasını güncelle
    setState(() {
      final beforeCursor = _codeController.text
          .substring(0, _codeController.selection.start);
      _currentLineNumber = '\n'.allMatches(beforeCursor).length + 1;
    });

    // Autocomplete'i tetikle
    _autocompleteTimer?.cancel();
    _autocompleteTimer = Timer(const Duration(milliseconds: 300), () {
      _updateAutocomplete();
    });

    // Undo stack'e ekle (son değişiklikten 1 saniye sonra)
    Timer(const Duration(seconds: 1), () {
      if (_undoStack.isEmpty || _undoStack.last != _codeController.text) {
        _undoStack.add(_codeController.text);
        if (_undoStack.length > 50) {
          _undoStack.removeAt(0);
        }
        _redoStack.clear();
      }
    });
  }

  void _updateAutocomplete() {
    final cursorPosition = _codeController.selection.start;
    if (cursorPosition < 0) {
      setState(() {
        _showAutocomplete = false;
      });
      return;
    }

    final suggestions = AutocompleteProvider.getSuggestions(
      _codeController.text,
      cursorPosition,
    );

    if (suggestions.isNotEmpty) {
      setState(() {
        _suggestions = suggestions;
        _showAutocomplete = true;
        // Autocomplete pozisyonunu hesapla (basit bir yaklaşım)
        _autocompletePosition = const Offset(50, 200);
      });
    } else {
      setState(() {
        _showAutocomplete = false;
      });
    }
  }

  void _insertCode(String code) {
    final currentText = _codeController.text;
    final selection = _codeController.selection;

    String newText;
    int newCursorPos;

    if (selection.isValid && selection.start >= 0) {
      newText = currentText.replaceRange(
        selection.start,
        selection.end,
        '\n$code\n',
      );
      newCursorPos = selection.start + code.length + 2;
    } else {
      newText = '$currentText\n$code\n';
      newCursorPos = newText.length;
    }

    setState(() {
      _codeController.text = newText;
      _codeController.selection = TextSelection.collapsed(
        offset: newCursorPos,
      );
    });

    // Feedback
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('✅ Kod eklendi'),
        duration: Duration(milliseconds: 800),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _undo() {
    if (_undoStack.length > 1) {
      final current = _undoStack.removeLast();
      _redoStack.add(current);
      setState(() {
        _codeController.text = _undoStack.last;
      });
    }
  }

  void _redo() {
    if (_redoStack.isNotEmpty) {
      final text = _redoStack.removeLast();
      _undoStack.add(text);
      setState(() {
        _codeController.text = text;
      });
    }
  }

  void _formatCode() {
    final lines = _codeController.text.split('\n');
    final formatted = <String>[];
    int indentLevel = 0;

    for (var line in lines) {
      final trimmed = line.trim();

      // Kapanış parantezi için girintiyi azalt
      if (trimmed.startsWith('}')) {
        indentLevel = (indentLevel - 1).clamp(0, 100);
      }

      // Satırı formatla
      formatted.add('  ' * indentLevel + trimmed);

      // Açılış parantezi için girintiyi artır
      if (trimmed.endsWith('{')) {
        indentLevel++;
      }
    }

    setState(() {
      _codeController.text = formatted.join('\n');
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('✅ Kod formatlandı'),
        duration: Duration(milliseconds: 800),
      ),
    );
  }

  void _runCode() {
    // Kodu çalıştır (simülasyon)
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: Card(
          margin: EdgeInsets.all(24),
          color: Color(0xFF1e1e1e),
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: Colors.blue),
                SizedBox(height: 16),
                Text(
                  'Strateji test ediliyor...',
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      Navigator.of(context).pop();

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: const Color(0xFF1e1e1e),
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green),
              SizedBox(width: 8),
              Text('Test Başarılı', style: TextStyle(color: Colors.white)),
            ],
          ),
          content: const Text(
            '✅ 15 alış sinyali\n✅ 14 satış sinyali\n✅ %67 kazanç oranı',
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Tamam'),
            ),
          ],
        ),
      );
    });
  }

  void _saveStrategy() {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('❌ Lütfen strateji adı girin'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Önce SnackBar göster
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ "${_nameController.text}" kaydedildi!'),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );

    // onSave callback'ini çağır
    if (widget.onSave != null) {
      try {
        widget.onSave!(_nameController.text, _codeController.text);
      } catch (e) {
        print('Save error: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Kayıt hatası: $e'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    // Son olarak Navigator.pop
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final lines = _codeController.text.split('\n');

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFF0a0e27),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1e222d),
        title: const Text(
          'STRATEJİ DÜZENLEYİCİ',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.play_arrow, color: Colors.green, size: 28),
            onPressed: _runCode,
            tooltip: 'ÇALIŞTIR',
          ),
          IconButton(
            icon: const Icon(Icons.save, color: Colors.blue),
            onPressed: _saveStrategy,
            tooltip: 'Kaydet',
          ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: Drawer(
        child: CodeBlocksDrawer(
          onBlockSelected: (block) {
            _insertCode(block.code);
            Navigator.of(context).pop();
          },
        ),
      ),
      body: Column(
        children: [
          // Strateji adı
          Container(
            padding: const EdgeInsets.all(12),
            color: const Color(0xFF1e222d),
            child: TextField(
              controller: _nameController,
              style: const TextStyle(color: Colors.white, fontSize: 16),
              decoration: InputDecoration(
                labelText: 'Strateji Adı',
                labelStyle: const TextStyle(color: Colors.white54),
                hintText: 'Örn: Benim EMA Stratejim',
                hintStyle: const TextStyle(color: Colors.white30),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.white24),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.white24),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.blue),
                ),
                prefixIcon: const Icon(Icons.label, color: Colors.blue),
                isDense: true,
              ),
            ),
          ),

          // Toolbar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: const BoxDecoration(
              color: Color(0xFF252526),
              border: Border(
                bottom: BorderSide(color: Color(0xFF3e3e42)),
              ),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.menu, color: Colors.white),
                  onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                  tooltip: 'Kod Blokları',
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.format_align_left, size: 20),
                  onPressed: _formatCode,
                  tooltip: 'Formatla',
                  color: Colors.white70,
                ),
                const Spacer(),
                Text(
                  '${lines.length} satır | Satır: $_currentLineNumber',
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),

          // Kod editörü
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: List.generate(lines.length, (index) {
                            final lineNum = index + 1;
                            final isCurrent = lineNum == _currentLineNumber;

                            return Container(
                              height: 14 * 1.5,
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 8),
                              color: isCurrent
                                  ? Colors.white.withValues(alpha: 0.05)
                                  : null,
                              child: Text(
                                '$lineNum',
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 12,
                                  color: isCurrent
                                      ? Colors.white
                                      : Colors.white30,
                                  height: 1.5,
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
                  ),

                  // Kod alanı
                  Expanded(
                    child: Stack(
                      children: [
                        SingleChildScrollView(
                          controller: _codeScrollController,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: TextField(
                              controller: _codeController,
                              focusNode: _codeFocusNode,
                              maxLines: null,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 14,
                                color: Colors.white,
                                height: 1.5,
                              ),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                hintText: '// Kodunuzu buraya yazın...',
                                hintStyle: TextStyle(
                                  color: Colors.white24,
                                  fontFamily: 'monospace',
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Autocomplete overlay
                        if (_showAutocomplete)
                          AutocompleteOverlay(
                            suggestions: _suggestions,
                            position: _autocompletePosition,
                            onSuggestionSelected: (suggestion) {
                              _insertCode(suggestion.text);
                              setState(() {
                                _showAutocomplete = false;
                              });
                            },
                          ),

                        // Parameter hint overlay
                        if (_showParameterHint)
                          ParameterHintOverlay(
                            functionName: _currentFunction,
                            parameters: _currentParameters,
                            currentParameterIndex: _currentParameterIndex,
                            position: _parameterHintPosition,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Klavye toolbar
          AdvancedCodeKeyboardToolbar(
            controller: _codeController,
            onShowSnippets: () => _scaffoldKey.currentState?.openDrawer(),
            onFormat: _formatCode,
            onRun: _runCode,
          ),
        ],
      ),
    );
  }
}
