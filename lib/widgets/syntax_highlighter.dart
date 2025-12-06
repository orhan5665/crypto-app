import 'package:flutter/material.dart';
import '../models/code_block_model.dart';

/// Dart kodu için syntax highlighter
class DartSyntaxHighlighter {
  static const keywords = [
    'if', 'else', 'for', 'while', 'do', 'switch', 'case', 'break', 'continue',
    'return', 'final', 'var', 'const', 'class', 'extends', 'implements',
    'void', 'int', 'double', 'String', 'bool', 'List', 'Map', 'dynamic',
    'true', 'false', 'null', 'new', 'this', 'super', 'async', 'await',
    'try', 'catch', 'finally', 'throw', 'import', 'export', 'library',
  ];

  static const types = [
    'int', 'double', 'String', 'bool', 'List', 'Map', 'Set', 'DateTime',
    'Duration', 'Future', 'Stream', 'void', 'dynamic', 'Object', 'Null',
  ];

  static const operators = [
    '+', '-', '*', '/', '%', '==', '!=', '<', '>', '<=', '>=',
    '&&', '||', '!', '=', '??', '?.', '..', '=>',
  ];

  /// Kodu tokenize et
  static List<SyntaxToken> tokenize(String code) {
    final tokens = <SyntaxToken>[];
    int position = 0;

    while (position < code.length) {
      // Yorum satırları
      if (position < code.length - 1 && code.substring(position, position + 2) == '//') {
        final end = code.indexOf('\n', position);
        final commentEnd = end == -1 ? code.length : end;
        tokens.add(SyntaxToken(
          text: code.substring(position, commentEnd),
          type: TokenType.comment,
          start: position,
          end: commentEnd,
        ));
        position = commentEnd;
        continue;
      }

      // String literals (tek tırnak)
      if (code[position] == "'") {
        final end = _findStringEnd(code, position, "'");
        tokens.add(SyntaxToken(
          text: code.substring(position, end + 1),
          type: TokenType.string,
          start: position,
          end: end + 1,
        ));
        position = end + 1;
        continue;
      }

      // String literals (çift tırnak)
      if (code[position] == '"') {
        final end = _findStringEnd(code, position, '"');
        tokens.add(SyntaxToken(
          text: code.substring(position, end + 1),
          type: TokenType.string,
          start: position,
          end: end + 1,
        ));
        position = end + 1;
        continue;
      }

      // Sayılar
      if (_isDigit(code[position])) {
        final start = position;
        while (position < code.length &&
               (_isDigit(code[position]) || code[position] == '.')) {
          position++;
        }
        tokens.add(SyntaxToken(
          text: code.substring(start, position),
          type: TokenType.number,
          start: start,
          end: position,
        ));
        continue;
      }

      // Operatörler ve noktalama
      if (_isPunctuation(code[position])) {
        final char = code[position];
        final type = _isOperator(char) ? TokenType.operator : TokenType.punctuation;
        tokens.add(SyntaxToken(
          text: char,
          type: type,
          start: position,
          end: position + 1,
        ));
        position++;
        continue;
      }

      // Kelimeler (keyword, type, identifier)
      if (_isLetter(code[position]) || code[position] == '_') {
        final start = position;
        while (position < code.length &&
               (_isLetterOrDigit(code[position]) || code[position] == '_')) {
          position++;
        }
        final word = code.substring(start, position);

        TokenType type;
        if (keywords.contains(word)) {
          type = TokenType.keyword;
        } else if (types.contains(word)) {
          type = TokenType.type;
        } else if (position < code.length && code[position] == '(') {
          type = TokenType.function;
        } else {
          type = TokenType.identifier;
        }

        tokens.add(SyntaxToken(
          text: word,
          type: type,
          start: start,
          end: position,
        ));
        continue;
      }

      // Beyaz boşluk ve diğer karakterler
      tokens.add(SyntaxToken(
        text: code[position],
        type: TokenType.normal,
        start: position,
        end: position + 1,
      ));
      position++;
    }

    return tokens;
  }

  static int _findStringEnd(String code, int start, String delimiter) {
    int position = start + 1;
    while (position < code.length) {
      if (code[position] == delimiter && code[position - 1] != '\\') {
        return position;
      }
      position++;
    }
    return code.length - 1;
  }

  static bool _isDigit(String char) {
    return char.codeUnitAt(0) >= 48 && char.codeUnitAt(0) <= 57;
  }

  static bool _isLetter(String char) {
    final code = char.codeUnitAt(0);
    return (code >= 65 && code <= 90) || (code >= 97 && code <= 122);
  }

  static bool _isLetterOrDigit(String char) {
    return _isLetter(char) || _isDigit(char);
  }

  static bool _isPunctuation(String char) {
    return '(){}[]<>;:,.!?+-*/%=&|^~'.contains(char);
  }

  static bool _isOperator(String char) {
    return '+-*/%=<>!&|^~'.contains(char);
  }

  /// Token'ı renklendir
  static Color getColorForToken(TokenType type, {bool isDark = true}) {
    if (isDark) {
      switch (type) {
        case TokenType.keyword:
          return const Color(0xFFC586C0); // Mor
        case TokenType.function:
          return const Color(0xFFDCDCAA); // Sarı
        case TokenType.string:
          return const Color(0xFFCE9178); // Turuncu
        case TokenType.number:
          return const Color(0xFFB5CEA8); // Açık yeşil
        case TokenType.comment:
          return const Color(0xFF6A9955); // Yeşil
        case TokenType.operator:
          return const Color(0xFFD4D4D4); // Açık gri
        case TokenType.punctuation:
          return const Color(0xFFD4D4D4); // Açık gri
        case TokenType.identifier:
          return const Color(0xFF9CDCFE); // Açık mavi
        case TokenType.type:
          return const Color(0xFF4EC9B0); // Turkuaz
        case TokenType.normal:
          return const Color(0xFFD4D4D4); // Açık gri
      }
    } else {
      // Light mode colors
      switch (type) {
        case TokenType.keyword:
          return const Color(0xFFAF00DB);
        case TokenType.function:
          return const Color(0xFF795E26);
        case TokenType.string:
          return const Color(0xFFA31515);
        case TokenType.number:
          return const Color(0xFF098658);
        case TokenType.comment:
          return const Color(0xFF008000);
        case TokenType.operator:
          return const Color(0xFF000000);
        case TokenType.punctuation:
          return const Color(0xFF000000);
        case TokenType.identifier:
          return const Color(0xFF001080);
        case TokenType.type:
          return const Color(0xFF267F99);
        case TokenType.normal:
          return const Color(0xFF000000);
      }
    }
  }

  /// Renklend rilmiş metin oluştur
  static TextSpan buildHighlightedText(String code, {double fontSize = 14, bool isDark = true}) {
    final tokens = tokenize(code);
    final children = <TextSpan>[];

    for (final token in tokens) {
      children.add(TextSpan(
        text: token.text,
        style: TextStyle(
          color: getColorForToken(token.type, isDark: isDark),
          fontSize: fontSize,
          fontFamily: 'monospace',
          height: 1.5,
        ),
      ));
    }

    return TextSpan(children: children);
  }
}

/// Syntax highlighted text field widget
class SyntaxHighlightedTextField extends StatefulWidget {
  final TextEditingController controller;
  final double fontSize;
  final bool isDark;
  final Function(String)? onChanged;
  final ScrollController? scrollController;
  final bool showLineNumbers;
  final int? maxLines;
  final bool expands;
  final TextAlignVertical? textAlignVertical;

  const SyntaxHighlightedTextField({
    super.key,
    required this.controller,
    this.fontSize = 14,
    this.isDark = true,
    this.onChanged,
    this.scrollController,
    this.showLineNumbers = true,
    this.maxLines,
    this.expands = false,
    this.textAlignVertical,
  });

  @override
  State<SyntaxHighlightedTextField> createState() => _SyntaxHighlightedTextFieldState();
}

class _SyntaxHighlightedTextFieldState extends State<SyntaxHighlightedTextField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      scrollController: widget.scrollController,
      maxLines: widget.maxLines,
      expands: widget.expands,
      textAlignVertical: widget.textAlignVertical,
      style: TextStyle(
        fontFamily: 'monospace',
        fontSize: widget.fontSize,
        color: Colors.transparent, // Metni gizle, overlay ile göstereceğiz
        height: 1.5,
      ),
      decoration: InputDecoration(
        border: InputBorder.none,
        hintText: '// Kodunuzu buraya yazın...',
        hintStyle: TextStyle(
          color: widget.isDark
              ? Colors.white.withOpacity(0.3)
              : Colors.black.withOpacity(0.3),
          fontFamily: 'monospace',
        ),
        contentPadding: EdgeInsets.zero,
      ),
      onChanged: widget.onChanged,
    );
  }
}
