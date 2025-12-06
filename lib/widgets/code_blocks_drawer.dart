import 'package:flutter/material.dart';
import '../models/code_block_model.dart';

/// Kod blokları panel drawer'ı
class CodeBlocksDrawer extends StatefulWidget {
  final Function(CodeBlock) onBlockSelected;
  final VoidCallback? onClose;

  const CodeBlocksDrawer({
    super.key,
    required this.onBlockSelected,
    this.onClose,
  });

  @override
  State<CodeBlocksDrawer> createState() => _CodeBlocksDrawerState();
}

class _CodeBlocksDrawerState extends State<CodeBlocksDrawer>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: CodeBlockRepository.categories.length,
      vsync: this,
    );
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredBlocks = _searchQuery.isEmpty
        ? null
        : CodeBlockRepository.search(_searchQuery);

    return Container(
      width: MediaQuery.of(context).size.width * 0.85,
      decoration: const BoxDecoration(
        color: Color(0xFF1e1e1e),
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 20,
            offset: Offset(4, 0),
          ),
        ],
      ),
      child: Column(
        children: [
          // Başlık
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2d2d30), Color(0xFF1e1e1e)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: const BorderRadius.only(
                topRight: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.widgets,
                  color: Colors.blue,
                  size: 28,
                ),
                const SizedBox(width: 12),
                const Text(
                  'KOD BLOKLARI',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white70),
                  onPressed: widget.onClose ?? () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),

          // Arama çubuğu
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Kod bloğu ara...',
                hintStyle: const TextStyle(color: Colors.white38),
                prefixIcon: const Icon(Icons.search, color: Colors.white54),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.white54),
                        onPressed: () {
                          _searchController.clear();
                        },
                      )
                    : null,
                filled: true,
                fillColor: const Color(0xFF2d2d30),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
          ),

          // İçerik
          Expanded(
            child: filteredBlocks != null
                ? _buildSearchResults(filteredBlocks)
                : _buildCategorizedBlocks(),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults(List<CodeBlock> blocks) {
    if (blocks.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off,
              size: 64,
              color: Colors.white.withOpacity(0.2),
            ),
            const SizedBox(height: 16),
            Text(
              'Sonuç bulunamadı',
              style: TextStyle(
                color: Colors.white.withOpacity(0.5),
                fontSize: 16,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      itemCount: blocks.length,
      itemBuilder: (context, index) {
        return _buildBlockCard(blocks[index]);
      },
    );
  }

  Widget _buildCategorizedBlocks() {
    return Column(
      children: [
        // Tab bar
        Container(
          decoration: const BoxDecoration(
            color: Color(0xFF252526),
            border: Border(
              bottom: BorderSide(color: Color(0xFF3e3e42)),
            ),
          ),
          child: TabBar(
            controller: _tabController,
            isScrollable: true,
            indicatorColor: Colors.blue,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white54,
            tabs: CodeBlockRepository.categories.map((category) {
              return Tab(
                child: Row(
                  children: [
                    Icon(category.icon, size: 18),
                    const SizedBox(width: 6),
                    Text(category.name),
                  ],
                ),
              );
            }).toList(),
          ),
        ),

        // Tab views
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: CodeBlockRepository.categories.map((category) {
              return _buildCategoryContent(category);
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryContent(CodeBlockCategory category) {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: category.blocks.length,
      itemBuilder: (context, index) {
        return _buildBlockCard(category.blocks[index]);
      },
    );
  }

  Widget _buildBlockCard(CodeBlock block) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: const Color(0xFF252526),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: Colors.white.withOpacity(0.1),
        ),
      ),
      child: InkWell(
        onTap: () => widget.onBlockSelected(block),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // İkon
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  block.icon,
                  color: Colors.blue,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),

              // Bilgiler
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // İsim
                    Text(
                      block.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),

                    // Açıklama
                    Text(
                      block.description,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Kod önizleme
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1e1e1e),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.05),
                        ),
                      ),
                      child: Text(
                        block.code.split('\n').first +
                            (block.code.contains('\n') ? '...' : ''),
                        style: const TextStyle(
                          color: Colors.greenAccent,
                          fontSize: 11,
                          fontFamily: 'monospace',
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Ekle butonu
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.add,
                  color: Colors.green,
                  size: 24,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kompakt kod bloğu butonu (inline kullanım için)
class CompactCodeBlockButton extends StatelessWidget {
  final CodeBlock block;
  final VoidCallback onTap;

  const CompactCodeBlockButton({
    super.key,
    required this.block,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF2d2d30),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: Colors.blue.withOpacity(0.3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              block.icon,
              color: Colors.blue,
              size: 16,
            ),
            const SizedBox(width: 6),
            Text(
              block.name,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.add_circle_outline,
              color: Colors.green,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}
