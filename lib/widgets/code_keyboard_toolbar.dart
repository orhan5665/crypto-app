import 'package:flutter/material.dart';

/// Mobil klavye üstü kod editör toolbar'ı
class CodeKeyboardToolbar extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback? onIndent;
  final VoidCallback? onUnindent;
  final VoidCallback? onComment;
  final VoidCallback? onUndo;
  final VoidCallback? onRedo;

  const CodeKeyboardToolbar({
    super.key,
    required this.controller,
    this.onIndent,
    this.onUnindent,
    this.onComment,
    this.onUndo,
    this.onRedo,
  });

  void _insertText(String text) {
    final currentText = controller.text;
    final selection = controller.selection;

    if (selection.isValid) {
      final newText = currentText.replaceRange(
        selection.start,
        selection.end,
        text,
      );
      controller.text = newText;
      controller.selection = TextSelection.collapsed(
        offset: selection.start + text.length,
      );
    } else {
      controller.text = currentText + text;
      controller.selection = TextSelection.collapsed(
        offset: controller.text.length,
      );
    }
  }

  void _insertPair(String opening, String closing) {
    final currentText = controller.text;
    final selection = controller.selection;

    if (selection.isValid) {
      final selectedText = currentText.substring(selection.start, selection.end);
      final newText = currentText.replaceRange(
        selection.start,
        selection.end,
        opening + selectedText + closing,
      );
      controller.text = newText;

      // Seçili metin varsa, içindeki metni seç
      if (selectedText.isNotEmpty) {
        controller.selection = TextSelection(
          baseOffset: selection.start + opening.length,
          extentOffset: selection.start + opening.length + selectedText.length,
        );
      } else {
        // Seçili metin yoksa, parantezlerin arasına koy
        controller.selection = TextSelection.collapsed(
          offset: selection.start + opening.length,
        );
      }
    } else {
      controller.text = currentText + opening + closing;
      controller.selection = TextSelection.collapsed(
        offset: controller.text.length - closing.length,
      );
    }
  }

  void _insertTab() {
    _insertText('  '); // 2 boşluk
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: const Color(0xFF2d2d30),
        border: Border(
          top: BorderSide(color: Colors.white.withOpacity(0.1)),
          bottom: BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
      ),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        children: [
          _buildToolButton(
            icon: Icons.undo,
            label: 'Geri',
            onPressed: onUndo,
          ),
          _buildToolButton(
            icon: Icons.redo,
            label: 'İleri',
            onPressed: onRedo,
          ),
          const VerticalDivider(color: Colors.white24),
          _buildCharButton('(', ')'),
          _buildCharButton('{', '}'),
          _buildCharButton('[', ']'),
          _buildCharButton('<', '>'),
          const VerticalDivider(color: Colors.white24),
          _buildSingleCharButton('='),
          _buildSingleCharButton('+'),
          _buildSingleCharButton('-'),
          _buildSingleCharButton('*'),
          _buildSingleCharButton('/'),
          _buildSingleCharButton('!'),
          _buildSingleCharButton('&'),
          _buildSingleCharButton('|'),
          const VerticalDivider(color: Colors.white24),
          _buildSingleCharButton('.'),
          _buildSingleCharButton(','),
          _buildSingleCharButton(';'),
          _buildSingleCharButton(':'),
          _buildSingleCharButton('?'),
          const VerticalDivider(color: Colors.white24),
          _buildToolButton(
            icon: Icons.keyboard_tab,
            label: 'Tab',
            onPressed: _insertTab,
          ),
          _buildToolButton(
            icon: Icons.format_indent_increase,
            label: 'Girintile',
            onPressed: onIndent,
          ),
          _buildToolButton(
            icon: Icons.comment,
            label: '//',
            onPressed: onComment,
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }

  Widget _buildCharButton(String opening, String closing) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
      child: Material(
        color: const Color(0xFF3e3e42),
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          onTap: () => _insertPair(opening, closing),
          borderRadius: BorderRadius.circular(6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(
              opening,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSingleCharButton(String char) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
      child: Material(
        color: const Color(0xFF3e3e42),
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          onTap: () => _insertText(char),
          borderRadius: BorderRadius.circular(6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(
              char,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildToolButton({
    required IconData icon,
    required String label,
    VoidCallback? onPressed,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
      child: Material(
        color: const Color(0xFF3e3e42),
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: Colors.white, size: 16),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Gelişmiş klavye toolbar (daha fazla özellik ile)
class AdvancedCodeKeyboardToolbar extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback? onShowSnippets;
  final VoidCallback? onFormat;
  final VoidCallback? onRun;

  const AdvancedCodeKeyboardToolbar({
    super.key,
    required this.controller,
    this.onShowSnippets,
    this.onFormat,
    this.onRun,
  });

  void _insertText(String text) {
    final currentText = controller.text;
    final selection = controller.selection;

    if (selection.isValid) {
      final newText = currentText.replaceRange(
        selection.start,
        selection.end,
        text,
      );
      controller.text = newText;
      controller.selection = TextSelection.collapsed(
        offset: selection.start + text.length,
      );
    } else {
      controller.text = currentText + text;
      controller.selection = TextSelection.collapsed(
        offset: controller.text.length,
      );
    }
  }

  void _insertPair(String opening, String closing) {
    final currentText = controller.text;
    final selection = controller.selection;

    if (selection.isValid) {
      final selectedText = currentText.substring(selection.start, selection.end);
      final newText = currentText.replaceRange(
        selection.start,
        selection.end,
        opening + selectedText + closing,
      );
      controller.text = newText;
      controller.selection = TextSelection.collapsed(
        offset: selection.start + opening.length,
      );
    }
  }

  void _moveCursorLeft() {
    final selection = controller.selection;
    if (selection.baseOffset > 0) {
      controller.selection = TextSelection.collapsed(
        offset: selection.baseOffset - 1,
      );
    }
  }

  void _moveCursorRight() {
    final selection = controller.selection;
    if (selection.baseOffset < controller.text.length) {
      controller.selection = TextSelection.collapsed(
        offset: selection.baseOffset + 1,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2d2d30), Color(0xFF1e1e1e)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            _buildIconButton(Icons.arrow_back, _moveCursorLeft, 'Sol'),
            _buildIconButton(Icons.arrow_forward, _moveCursorRight, 'Sağ'),
            const VerticalDivider(color: Colors.white24, width: 16),
            _buildTextButton('()', () => _insertPair('(', ')')),
            _buildTextButton('{}', () => _insertPair('{', '}')),
            _buildTextButton('[]', () => _insertPair('[', ']')),
            _buildTextButton('<>', () => _insertPair('<', '>')),
            const VerticalDivider(color: Colors.white24, width: 16),
            _buildTextButton('=', () => _insertText('=')),
            _buildTextButton('==', () => _insertText('==')),
            _buildTextButton('!=', () => _insertText('!=')),
            _buildTextButton('&&', () => _insertText('&&')),
            _buildTextButton('||', () => _insertText('||')),
            const VerticalDivider(color: Colors.white24, width: 16),
            _buildTextButton('.', () => _insertText('.')),
            _buildTextButton(';', () => _insertText(';')),
            _buildTextButton(',', () => _insertText(',')),
            _buildTextButton('!', () => _insertText('!')),
            const VerticalDivider(color: Colors.white24, width: 16),
            _buildIconButton(Icons.keyboard_tab, () => _insertText('  '), 'Tab'),
            if (onFormat != null)
              _buildIconButton(Icons.format_align_left, onFormat!, 'Format'),
            if (onShowSnippets != null)
              _buildIconButton(Icons.code, onShowSnippets!, 'Bloklar'),
            if (onRun != null)
              _buildIconButton(Icons.play_arrow, onRun!, 'Çalıştır', color: Colors.green),
          ],
        ),
      ),
    );
  }

  Widget _buildIconButton(
    IconData icon,
    VoidCallback onPressed,
    String tooltip, {
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
      child: Material(
        color: const Color(0xFF3e3e42),
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Icon(
              icon,
              color: color ?? Colors.white,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextButton(String text, VoidCallback onPressed) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
      child: Material(
        color: const Color(0xFF3e3e42),
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ),
      ),
    );
  }
}
