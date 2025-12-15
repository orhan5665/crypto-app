import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crypto_app/services/error_log_service.dart';
import 'package:crypto_app/error_handler.dart';
import 'package:intl/intl.dart';

/// Hata loglarını görüntüleme ekranı
class ErrorLogsScreen extends StatefulWidget {
  const ErrorLogsScreen({super.key});

  @override
  State<ErrorLogsScreen> createState() => _ErrorLogsScreenState();
}

class _ErrorLogsScreenState extends State<ErrorLogsScreen> {
  DateTime? _selectedDate;
  List<ErrorLog> _filteredLogs = [];
  ErrorLevel? _selectedLevel;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    setState(() => _isLoading = true);

    try {
      final logService = Provider.of<ErrorLogService>(context, listen: false);
      final date = _selectedDate ?? DateTime.now();
      final allLogs = await logService.getLogsForDate(date);

      // Seviye filtresi uygula
      if (_selectedLevel != null) {
        _filteredLogs = allLogs.where((log) => log.level == _selectedLevel).toList();
      } else {
        _filteredLogs = allLogs;
      }

      // Zaman sırasına göre sırala (en yeni önce)
      _filteredLogs.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    } catch (e) {
      debugPrint('ErrorLogsScreen: Log yükleme hatası: $e');
      _filteredLogs = [];
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now(),
      locale: const Locale('tr', 'TR'),
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
      _loadLogs();
    }
  }

  void _filterByLevel(ErrorLevel? level) {
    setState(() {
      _selectedLevel = level;
    });
    _loadLogs();
  }

  Future<void> _deleteLogsForDate() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logları Sil'),
        content: Text(
          '${_selectedDate != null ? DateFormat('dd MMMM yyyy', 'tr_TR').format(_selectedDate!) : "Seçili tarih"} için tüm logları silmek istediğinizden emin misiniz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirmed == true && _selectedDate != null) {
      final logService = Provider.of<ErrorLogService>(context, listen: false);
      await logService.deleteLogsForDate(_selectedDate!);
      _loadLogs();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Loglar silindi')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final logService = Provider.of<ErrorLogService>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hata Logları'),
        actions: [
          // Seviye filtresi
          PopupMenuButton<ErrorLevel?>(
            icon: const Icon(Icons.filter_list),
            tooltip: 'Filtrele',
            onSelected: _filterByLevel,
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: null,
                child: Text('Tümü'),
              ),
              const PopupMenuItem(
                value: ErrorLevel.info,
                child: Text('ℹ️ Bilgi'),
              ),
              const PopupMenuItem(
                value: ErrorLevel.warning,
                child: Text('⚠️ Uyarı'),
              ),
              const PopupMenuItem(
                value: ErrorLevel.error,
                child: Text('❌ Hata'),
              ),
              const PopupMenuItem(
                value: ErrorLevel.critical,
                child: Text('🚨 Kritik'),
              ),
            ],
          ),
          // Sil butonu
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Seçili tarihin loglarını sil',
            onPressed: _filteredLogs.isNotEmpty ? _deleteLogsForDate : null,
          ),
        ],
      ),
      body: Column(
        children: [
          // Tarih seçici ve istatistikler
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border(
                bottom: BorderSide(
                  color: Theme.of(context).dividerColor,
                ),
              ),
            ),
            child: Column(
              children: [
                // Tarih seçici
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _selectDate,
                        icon: const Icon(Icons.calendar_today),
                        label: Text(
                          _selectedDate != null
                              ? DateFormat('dd MMMM yyyy', 'tr_TR')
                                  .format(_selectedDate!)
                              : 'Tarih seç',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios),
                      onPressed: _selectedDate != null &&
                              _selectedDate!
                                  .isAfter(DateTime.now().subtract(const Duration(days: 30)))
                          ? () {
                              setState(() {
                                _selectedDate = _selectedDate!.subtract(const Duration(days: 1));
                              });
                              _loadLogs();
                            }
                          : null,
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward_ios),
                      onPressed: _selectedDate != null &&
                              _selectedDate!.isBefore(DateTime.now())
                          ? () {
                              setState(() {
                                _selectedDate = _selectedDate!.add(const Duration(days: 1));
                              });
                              _loadLogs();
                            }
                          : null,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // İstatistikler
                Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                        'Toplam',
                        '${_filteredLogs.length}',
                        Icons.list,
                        Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildStatCard(
                        'Hata',
                        '${_filteredLogs.where((l) => l.level == ErrorLevel.error || l.level == ErrorLevel.critical).length}',
                        Icons.error_outline,
                        Colors.red,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildStatCard(
                        'Bugün',
                        '${logService.todayErrorCount}',
                        Icons.today,
                        Colors.orange,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Log listesi
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredLogs.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        onRefresh: _loadLogs,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(8),
                          itemCount: _filteredLogs.length,
                          itemBuilder: (context, index) {
                            final log = _filteredLogs[index];
                            return _buildLogCard(log);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: color.withOpacity(0.8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Log bulunamadı',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _selectedLevel != null
                ? 'Seçili filtre için log yok'
                : 'Bu tarih için log yok',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogCard(ErrorLog log) {
    final color = _getLevelColor(log.level);
    final timeFormat = DateFormat('HH:mm:ss', 'tr_TR');

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.2),
          child: Text(
            log.levelIcon,
            style: const TextStyle(fontSize: 20),
          ),
        ),
        title: Text(
          log.message,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        subtitle: Row(
          children: [
            Text(
              timeFormat.format(log.timestamp),
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
            if (log.source != null) ...[
              const Text(' • ', style: TextStyle(color: Colors.grey)),
              Text(
                log.source!,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            log.levelLabel,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Mesaj
                Text(
                  'Mesaj:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  log.message,
                  style: const TextStyle(fontSize: 13),
                ),
                
                // Detaylar
                if (log.details != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Detaylar:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      log.details!,
                      style: TextStyle(
                        fontSize: 11,
                        fontFamily: 'monospace',
                        color: Colors.grey[800],
                      ),
                      maxLines: 10,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],

                // Context
                if (log.context != null && log.context!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Bağlam:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 4),
                  ...log.context!.entries.map((entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '${entry.key}: ${entry.value}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      )),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getLevelColor(ErrorLevel level) {
    switch (level) {
      case ErrorLevel.info:
        return Colors.blue;
      case ErrorLevel.warning:
        return Colors.orange;
      case ErrorLevel.error:
        return Colors.red;
      case ErrorLevel.critical:
        return Colors.deepPurple;
    }
  }
}

