import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:url_launcher/url_launcher.dart';

/// 📚 Uygulama Rehberi Ekranı
///
/// APP_GUIDE.md ve STRATEGY_GUIDE.md dosyalarını okur ve Flutter Markdown ile gösterir.
/// Kullanıcıların uygulama ve stratejiler hakkında detaylı bilgi edinmesini sağlar.
class StrategyGuideScreen extends StatefulWidget {
  const StrategyGuideScreen({super.key});

  @override
  State<StrategyGuideScreen> createState() => _StrategyGuideScreenState();
}

class _StrategyGuideScreenState extends State<StrategyGuideScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final Map<String, String> _markdownData = {'app': '', 'strategy': ''};
  final Map<String, bool> _isLoading = {'app': true, 'strategy': true};
  final Map<String, String?> _errors = {'app': null, 'strategy': null};

  final ScrollController _appScrollController = ScrollController();
  final ScrollController _strategyScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadMarkdownData();
  }

  Future<void> _loadMarkdownData() async {
    // Load App Guide
    try {
      final appData = await rootBundle.loadString('assets/APP_GUIDE.md');
      setState(() {
        _markdownData['app'] = appData;
        _isLoading['app'] = false;
      });
    } catch (e) {
      setState(() {
        _errors['app'] = 'Uygulama rehberi yüklenirken hata oluştu: $e';
        _isLoading['app'] = false;
      });
    }

    // Load Strategy Guide
    try {
      final strategyData = await rootBundle.loadString(
        'assets/STRATEGY_GUIDE.md',
      );
      setState(() {
        _markdownData['strategy'] = strategyData;
        _isLoading['strategy'] = false;
      });
    } catch (e) {
      setState(() {
        _errors['strategy'] = 'Strateji rehberi yüklenirken hata oluştu: $e';
        _isLoading['strategy'] = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('📚 Rehber'),
        backgroundColor: colorScheme.surfaceContainerHighest,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.app_settings_alt), text: 'Uygulama Rehberi'),
            Tab(icon: Icon(Icons.show_chart), text: 'Strateji Rehberi'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Yeniden Yükle',
            onPressed: () {
              setState(() {
                _isLoading['app'] = true;
                _isLoading['strategy'] = true;
                _errors['app'] = null;
                _errors['strategy'] = null;
              });
              _loadMarkdownData();
            },
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildGuideTab('app', _appScrollController, isDark, colorScheme),
          _buildGuideTab('strategy', _strategyScrollController, isDark, colorScheme),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          final controller = _tabController.index == 0
              ? _appScrollController
              : _strategyScrollController;
          if (controller.hasClients) {
            controller.animateTo(
              0,
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOut,
            );
          }
        },
        tooltip: 'Başa Dön',
        child: const Icon(Icons.arrow_upward),
      ),
    );
  }

  Widget _buildGuideTab(
    String guideType,
    ScrollController scrollController,
    bool isDark,
    ColorScheme colorScheme,
  ) {
    if (_isLoading[guideType] == true) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Rehber yükleniyor...'),
          ],
        ),
      );
    }

    if (_errors[guideType] != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                _errors[guideType]!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _isLoading[guideType] = true;
                    _errors[guideType] = null;
                  });
                  _loadMarkdownData();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Tekrar Dene'),
              ),
            ],
          ),
        ),
      );
    }

    return Markdown(
      controller: scrollController,
      data: _markdownData[guideType] ?? '',
      selectable: true,
      styleSheet: MarkdownStyleSheet(
        h1: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: colorScheme.primary,
        ),
        h2: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: colorScheme.primary,
        ),
        h3: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: colorScheme.secondary,
        ),
        h4: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: colorScheme.onSurface,
        ),
        p: TextStyle(
          fontSize: 16,
          height: 1.6,
          color: colorScheme.onSurface,
        ),
        code: TextStyle(
          backgroundColor: colorScheme.surfaceContainerHighest,
          color: colorScheme.primary,
          fontFamily: 'monospace',
          fontSize: 14,
        ),
        codeblockDecoration: BoxDecoration(
          color: colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: colorScheme.outline.withValues(alpha: 0.5),
          ),
        ),
        codeblockPadding: const EdgeInsets.all(16),
        blockquote: TextStyle(
          fontStyle: FontStyle.italic,
          color: colorScheme.onSurfaceVariant,
        ),
        blockquoteDecoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(4),
          border: Border(
            left: BorderSide(
              color: colorScheme.primary,
              width: 4,
            ),
          ),
        ),
        tableHead: TextStyle(
          fontWeight: FontWeight.bold,
          color: colorScheme.primary,
        ),
        tableBody: TextStyle(color: colorScheme.onSurface),
        tableBorder: TableBorder.all(
          color: colorScheme.outline.withValues(alpha: 0.3),
          width: 1,
        ),
        tableCellsPadding: const EdgeInsets.all(8),
        listBullet: TextStyle(
          fontSize: 16,
          color: colorScheme.primary,
        ),
        checkbox: TextStyle(color: colorScheme.primary),
        horizontalRuleDecoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: colorScheme.outline.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
        ),
      ),
      onTapLink: (text, href, title) {
        if (href != null) {
          _handleLink(href);
        }
      },
    );
  }

  /// Link işleme - internal anchor linkler için scroll, external için browser
  void _handleLink(String href) {
    // Internal anchor link (#ile başlıyorsa)
    if (href.startsWith('#')) {
      // Şu an için anchor link scroll desteği yok (flutter_markdown limitasyonu)
      // Kullanıcıya bilgi ver
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('İçindeki bölümlere geçiş: $href'),
          duration: const Duration(seconds: 1),
        ),
      );
      return;
    }

    // External link - browser'da aç
    _launchURL(href);
  }

  Future<void> _launchURL(String url) async {
    final Uri uri = Uri.parse(url);
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Link açılamadı: $url')));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Link hatası: $e')));
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _appScrollController.dispose();
    _strategyScrollController.dispose();
    super.dispose();
  }
}
