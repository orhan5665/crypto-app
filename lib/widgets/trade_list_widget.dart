import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:crypto_app/models.dart';
import 'package:crypto_app/performance_analyzer.dart';
import 'package:crypto_app/utils/trade_exporter.dart';
import 'package:intl/intl.dart';

/// Detaylı işlem listesi widget'ı
class TradeListWidget extends StatefulWidget {
  final List<PaperTrade> trades;
  final String strategyName;
  final DetailedPerformanceReport? performanceReport;

  const TradeListWidget({
    super.key,
    required this.trades,
    required this.strategyName,
    this.performanceReport,
  });

  @override
  State<TradeListWidget> createState() => _TradeListWidgetState();
}

class _TradeListWidgetState extends State<TradeListWidget> {
  String _filterType = 'all'; // all, long, short, win, loss
  String _sortBy = 'time'; // time, pnl, duration
  bool _sortAscending = false;

  @override
  Widget build(BuildContext context) {
    final List<PaperTrade> filteredTrades = _getFilteredAndSortedTrades();

    return Column(
      children: [
        // Header ve kontroller
        _buildHeader(context),

        const Divider(height: 1),

        // Trade listesi
        Expanded(
          child: filteredTrades.isEmpty
              ? _buildEmptyState()
              : _buildTradeList(filteredTrades),
        ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    final filteredCount = _getFilteredAndSortedTrades().length;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Theme.of(context).cardColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'İşlemler ($filteredCount/${widget.trades.length})',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              // Export butonları
              _buildExportButton(context),
            ],
          ),
          const SizedBox(height: 8),

          // Filtreler ve sıralama
          Row(
            children: [
              // Filtre: Tümü/Long/Short/Kazanan/Kaybeden
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: _buildFilterChips(),
                ),
              ),

              const SizedBox(width: 8),

              // Sıralama
              SizedBox(
                height: 32,
                child: DropdownButton<String>(
                  value: _sortBy,
                  isDense: true,
                  underline: const SizedBox(),
                  items: const [
                    DropdownMenuItem(
                      value: 'time',
                      child: Text('Zaman', style: TextStyle(fontSize: 12)),
                    ),
                    DropdownMenuItem(
                      value: 'pnl',
                      child: Text('PnL', style: TextStyle(fontSize: 12)),
                    ),
                    DropdownMenuItem(
                      value: 'duration',
                      child: Text('Süre', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _sortBy = value!;
                    });
                  },
                ),
              ),

              SizedBox(
                width: 32,
                height: 32,
                child: IconButton(
                  icon: Icon(
                    _sortAscending ? Icons.arrow_upward : Icons.arrow_downward,
                    size: 18,
                  ),
                  onPressed: () {
                    setState(() {
                      _sortAscending = !_sortAscending;
                    });
                  },
                  padding: EdgeInsets.zero,
                  tooltip: _sortAscending ? 'Artan' : 'Azalan',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    return Wrap(
      spacing: 4,
      children: [
        ChoiceChip(
          label: const Text('Tümü'),
          selected: _filterType == 'all',
          onSelected: (_) => setState(() => _filterType = 'all'),
        ),
        ChoiceChip(
          label: const Text('Long'),
          selected: _filterType == 'long',
          onSelected: (_) => setState(() => _filterType = 'long'),
        ),
        ChoiceChip(
          label: const Text('Short'),
          selected: _filterType == 'short',
          onSelected: (_) => setState(() => _filterType = 'short'),
        ),
        ChoiceChip(
          label: const Text('✓ Kazanan'),
          selected: _filterType == 'win',
          onSelected: (_) => setState(() => _filterType = 'win'),
        ),
        ChoiceChip(
          label: const Text('✗ Kaybeden'),
          selected: _filterType == 'loss',
          onSelected: (_) => setState(() => _filterType = 'loss'),
        ),
      ],
    );
  }

  Widget _buildExportButton(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.download),
      tooltip: 'Dışa Aktar',
      onSelected: (value) async {
        try {
          String filePath;

          switch (value) {
            case 'csv':
              filePath = await TradeExporter.exportToCsv(
                widget.trades,
                widget.strategyName,
              );
              break;
            case 'excel':
              filePath = await TradeExporter.exportToExcelCsv(
                widget.trades,
                widget.strategyName,
              );
              break;
            case 'json':
              filePath = await TradeExporter.exportToJson(
                widget.trades,
                widget.strategyName,
              );
              break;
            case 'full':
              if (widget.performanceReport != null) {
                filePath = await TradeExporter.exportWithPerformance(
                  widget.trades,
                  widget.strategyName,
                  widget.performanceReport!,
                );
              } else {
                filePath = await TradeExporter.exportToExcelCsv(
                  widget.trades,
                  widget.strategyName,
                );
              }
              break;
            default:
              return;
          }

          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Başarıyla kaydedildi:\n$filePath'),
                action: SnackBarAction(
                  label: 'Kopyala',
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: filePath));
                  },
                ),
                duration: const Duration(seconds: 5),
              ),
            );
          }
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('Hata: $e')));
          }
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'csv',
          child: Row(
            children: [
              Icon(Icons.table_chart),
              SizedBox(width: 8),
              Text('CSV (Standart)'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'excel',
          child: Row(
            children: [
              Icon(Icons.grid_on),
              SizedBox(width: 8),
              Text('CSV (Excel)'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'json',
          child: Row(
            children: [Icon(Icons.code), SizedBox(width: 8), Text('JSON')],
          ),
        ),
        if (widget.performanceReport != null)
          const PopupMenuItem(
            value: 'full',
            child: Row(
              children: [
                Icon(Icons.description),
                SizedBox(width: 8),
                Text('Detaylı Rapor (CSV)'),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox_outlined, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'İşlem bulunamadı',
            style: TextStyle(fontSize: 18, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            'Filtre ayarlarınızı değiştirmeyi deneyin',
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  Widget _buildTradeList(List<PaperTrade> trades) {
    return ListView.builder(
      itemCount: trades.length,
      itemBuilder: (context, index) {
        return _buildTradeCard(trades[index], index);
      },
    );
  }

  Widget _buildTradeCard(PaperTrade trade, int index) {
    final isWin = trade.isWin;
    final isLong = trade.type == 'long';
    final duration = trade.exitTime.difference(trade.entryTime);
    final dateFormat = DateFormat('dd.MM HH:mm');

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: ExpansionTile(
        dense: true,
        visualDensity: VisualDensity.compact,
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isWin
                ? Colors.green.withOpacity(0.2)
                : Colors.red.withOpacity(0.2),
          ),
          child: Icon(
            isWin ? Icons.trending_up : Icons.trending_down,
            color: isWin ? Colors.green : Colors.red,
            size: 20,
          ),
        ),
        title: Row(
          children: [
            Text(
              '#${index + 1}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: isLong
                    ? Colors.blue.withOpacity(0.2)
                    : Colors.orange.withOpacity(0.2),
                borderRadius: BorderRadius.circular(3),
              ),
              child: Text(
                isLong ? 'L' : 'S',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: isLong ? Colors.blue : Colors.orange,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '${trade.symbol} • ${_formatDuration(duration)}',
                style: const TextStyle(fontSize: 12),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        subtitle: Text(
          dateFormat.format(trade.entryTime),
          style: const TextStyle(fontSize: 10),
        ),
        trailing: Text(
          '${trade.pnlPercent >= 0 ? '+' : ''}${trade.pnlPercent.toStringAsFixed(2)}%',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: isWin ? Colors.green : Colors.red,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildDetailRow(
                  'Giriş Fiyatı',
                  '\$${trade.entryPrice.toStringAsFixed(2)}',
                ),
                _buildDetailRow(
                  'Çıkış Fiyatı',
                  '\$${trade.exitPrice.toStringAsFixed(2)}',
                ),
                _buildDetailRow(
                  'Pozisyon Boyutu',
                  trade.size.toStringAsFixed(4),
                ),
                _buildDetailRow('Süre', _formatDuration(duration)),
                _buildDetailRow(
                  'Çıkış Nedeni',
                  _getExitReasonText(trade.exitReason),
                ),
                _buildDetailRow('ID', trade.id),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 14, color: Colors.grey)),
          Text(
            value,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  String _getExitReasonText(String reason) {
    switch (reason) {
      case 'stop_loss':
        return '🛑 Stop Loss';
      case 'take_profit':
        return '🎯 Take Profit';
      case 'signal':
        return '📊 Sinyal';
      default:
        return reason;
    }
  }

  String _formatDuration(Duration duration) {
    if (duration.inDays > 0) {
      return '${duration.inDays} gün ${duration.inHours % 24} saat';
    } else if (duration.inHours > 0) {
      return '${duration.inHours} saat ${duration.inMinutes % 60} dk';
    } else {
      return '${duration.inMinutes} dakika';
    }
  }

  List<PaperTrade> _getFilteredAndSortedTrades() {
    var trades = List<PaperTrade>.from(widget.trades);

    // Filtrele
    switch (_filterType) {
      case 'long':
        trades = trades.where((t) => t.type == 'long').toList();
        break;
      case 'short':
        trades = trades.where((t) => t.type == 'short').toList();
        break;
      case 'win':
        trades = trades.where((t) => t.isWin).toList();
        break;
      case 'loss':
        trades = trades.where((t) => !t.isWin).toList();
        break;
    }

    // Sırala
    switch (_sortBy) {
      case 'time':
        trades.sort(
          (a, b) => _sortAscending
              ? a.entryTime.compareTo(b.entryTime)
              : b.entryTime.compareTo(a.entryTime),
        );
        break;
      case 'pnl':
        trades.sort(
          (a, b) =>
              _sortAscending ? a.pnl.compareTo(b.pnl) : b.pnl.compareTo(a.pnl),
        );
        break;
      case 'duration':
        trades.sort((a, b) {
          final aDur = a.exitTime.difference(a.entryTime).inMinutes;
          final bDur = b.exitTime.difference(b.entryTime).inMinutes;
          return _sortAscending ? aDur.compareTo(bDur) : bDur.compareTo(aDur);
        });
        break;
    }

    return trades;
  }
}
