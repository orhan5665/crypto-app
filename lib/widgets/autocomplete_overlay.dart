import 'package:flutter/material.dart';
import '../models/code_block_model.dart';

/// Autocomplete overlay widget
class AutocompleteOverlay extends StatefulWidget {
  final List<AutocompleteSuggestion> suggestions;
  final Function(AutocompleteSuggestion) onSuggestionSelected;
  final Offset position;
  final double maxHeight;
  final double maxWidth;

  const AutocompleteOverlay({
    super.key,
    required this.suggestions,
    required this.onSuggestionSelected,
    required this.position,
    this.maxHeight = 200,
    this.maxWidth = 300,
  });

  @override
  State<AutocompleteOverlay> createState() => _AutocompleteOverlayState();
}

class _AutocompleteOverlayState extends State<AutocompleteOverlay> {
  final int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    if (widget.suggestions.isEmpty) {
      return const SizedBox.shrink();
    }

    return Positioned(
      left: widget.position.dx,
      top: widget.position.dy,
      child: Material(
        elevation: 8,
        borderRadius: BorderRadius.circular(8),
        color: const Color(0xFF252526),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: widget.maxHeight,
            maxWidth: widget.maxWidth,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: Colors.blue.withOpacity(0.3),
              width: 1,
            ),
          ),
          child: ListView.builder(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            itemCount: widget.suggestions.length,
            itemBuilder: (context, index) {
              final suggestion = widget.suggestions[index];
              final isSelected = index == _selectedIndex;

              return InkWell(
                onTap: () => widget.onSuggestionSelected(suggestion),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.blue.withOpacity(0.2)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    children: [
                      // İkon
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: _getColorForType(suggestion.type)
                              .withOpacity(0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Icon(
                          suggestion.icon,
                          size: 16,
                          color: _getColorForType(suggestion.type),
                        ),
                      ),
                      const SizedBox(width: 10),

                      // Metin
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              suggestion.displayText,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (suggestion.description != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                suggestion.description!,
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.5),
                                  fontSize: 11,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ),

                      // Tür badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: _getColorForType(suggestion.type)
                              .withOpacity(0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          _getTypeLabel(suggestion.type),
                          style: TextStyle(
                            color: _getColorForType(suggestion.type),
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Color _getColorForType(SuggestionType type) {
    switch (type) {
      case SuggestionType.function:
        return Colors.yellow;
      case SuggestionType.variable:
        return Colors.blue;
      case SuggestionType.keyword:
        return Colors.purple;
      case SuggestionType.snippet:
        return Colors.green;
      case SuggestionType.parameter:
        return Colors.orange;
    }
  }

  String _getTypeLabel(SuggestionType type) {
    switch (type) {
      case SuggestionType.function:
        return 'FN';
      case SuggestionType.variable:
        return 'VAR';
      case SuggestionType.keyword:
        return 'KEY';
      case SuggestionType.snippet:
        return 'SNP';
      case SuggestionType.parameter:
        return 'PAR';
    }
  }
}

/// Parameter hint overlay (fonksiyon parametrelerini gösterir)
class ParameterHintOverlay extends StatelessWidget {
  final String functionName;
  final List<CodeParameter> parameters;
  final int currentParameterIndex;
  final Offset position;

  const ParameterHintOverlay({
    super.key,
    required this.functionName,
    required this.parameters,
    required this.currentParameterIndex,
    required this.position,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: position.dx,
      top: position.dy,
      child: Material(
        elevation: 8,
        borderRadius: BorderRadius.circular(8),
        color: const Color(0xFF1e1e1e),
        child: Container(
          constraints: const BoxConstraints(
            maxWidth: 350,
          ),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: Colors.yellow.withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Fonksiyon adı
              Row(
                children: [
                  const Icon(
                    Icons.functions,
                    color: Colors.yellow,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    functionName,
                    style: const TextStyle(
                      color: Colors.yellow,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Divider(color: Colors.white12, height: 1),
              const SizedBox(height: 8),

              // Parametreler
              ...parameters.asMap().entries.map((entry) {
                final index = entry.key;
                final param = entry.value;
                final isCurrent = index == currentParameterIndex;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isCurrent
                          ? Colors.blue.withOpacity(0.2)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(4),
                      border: isCurrent
                          ? Border.all(color: Colors.blue.withOpacity(0.5))
                          : null,
                    ),
                    child: Row(
                      children: [
                        // Parametre ikonu
                        Icon(
                          param.required ? Icons.star : Icons.star_border,
                          size: 12,
                          color: param.required ? Colors.orange : Colors.white54,
                        ),
                        const SizedBox(width: 6),

                        // Parametre bilgisi
                        Expanded(
                          child: RichText(
                            text: TextSpan(
                              style: TextStyle(
                                fontSize: 12,
                                fontFamily: 'monospace',
                                color: Colors.white.withOpacity(0.9),
                              ),
                              children: [
                                TextSpan(
                                  text: param.name,
                                  style: TextStyle(
                                    fontWeight: isCurrent
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    color: isCurrent
                                        ? Colors.white
                                        : Colors.white70,
                                  ),
                                ),
                                TextSpan(
                                  text: ': ',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.5),
                                  ),
                                ),
                                TextSpan(
                                  text: param.type,
                                  style: const TextStyle(
                                    color: Colors.greenAccent,
                                  ),
                                ),
                                if (param.defaultValue != null) ...[
                                  TextSpan(
                                    text: ' = ',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.5),
                                    ),
                                  ),
                                  TextSpan(
                                    text: param.defaultValue.toString(),
                                    style: const TextStyle(
                                      color: Colors.orange,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),

              // Açıklama (varsa)
              if (parameters.isNotEmpty &&
                  parameters[currentParameterIndex.clamp(0, parameters.length - 1)]
                          .description !=
                      null) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline,
                        size: 14,
                        color: Colors.blue,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          parameters[currentParameterIndex
                                  .clamp(0, parameters.length - 1)]
                              .description!,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Autocomplete provider (önerileri yöneten sınıf)
class AutocompleteProvider {
  static List<AutocompleteSuggestion> getSuggestions(String text, int cursorPosition) {
    final suggestions = <AutocompleteSuggestion>[];

    // Son kelimeyi al
    final beforeCursor = text.substring(0, cursorPosition);
    final words = beforeCursor.split(RegExp(r'[\s\(\)\{\}\[\];,.]'));
    final currentWord = words.isNotEmpty ? words.last : '';

    if (currentWord.isEmpty) {
      return suggestions;
    }

    // Kod bloklarından öneriler
    final blocks = CodeBlockRepository.getAllBlocks();
    for (final block in blocks) {
      if (block.name.toLowerCase().contains(currentWord.toLowerCase())) {
        suggestions.add(AutocompleteSuggestion(
          text: block.code,
          displayText: block.name,
          description: block.description,
          icon: block.icon,
          type: SuggestionType.snippet,
          parameters: block.parameters,
        ));
      }
    }

    // Keyword önerileri
    final keywords = ['if', 'else', 'for', 'while', 'return', 'final', 'var', 'const'];
    for (final keyword in keywords) {
      if (keyword.startsWith(currentWord.toLowerCase())) {
        suggestions.add(AutocompleteSuggestion(
          text: keyword,
          displayText: keyword,
          icon: Icons.key,
          type: SuggestionType.keyword,
        ));
      }
    }

    // Fonksiyon önerileri
    final functions = [
      ('ctx.sma', 'Basit Hareketli Ortalama'),
      ('ctx.ema', 'Üstel Hareketli Ortalama'),
      ('ctx.rsi', 'RSI İndikatörü'),
      ('ctx.macd', 'MACD İndikatörü'),
      ('ctx.buy', 'Alış Sinyali'),
      ('ctx.sell', 'Satış Sinyali'),
    ];

    for (final func in functions) {
      if (func.$1.contains(currentWord.toLowerCase())) {
        suggestions.add(AutocompleteSuggestion(
          text: func.$1,
          displayText: func.$1,
          description: func.$2,
          icon: Icons.functions,
          type: SuggestionType.function,
        ));
      }
    }

    return suggestions.take(8).toList();
  }
}
