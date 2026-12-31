import 'package:flutter/material.dart';

import '../models/faq_item.dart';
import 'feedback_screen.dart';

class FaqScreen extends StatefulWidget {
  const FaqScreen({
    super.key,
    this.items = kAcademicFaqs,
  });

  final List<FaqItem> items;

  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> {
  final _searchController = TextEditingController();
  FaqCategory? _filterCategory;
  String _query = '';

  List<FaqItem> get _filteredItems {
    final normalized = _query.trim().toLowerCase();
    return widget.items.where((item) {
      final matchCat =
          _filterCategory == null || item.category == _filterCategory;
      final matchQuery = normalized.isEmpty ||
          item.question.toLowerCase().contains(normalized) ||
          item.answer.toLowerCase().contains(normalized);
      return matchCat && matchQuery;
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final visible = _filteredItems;

    return Scaffold(
      appBar: AppBar(title: const Text('Pusat Bantuan & FAQ')),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                key: const Key('faq_search_field'),
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Cari pertanyaan bantuan...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                        ),
                  border: const OutlineInputBorder(),
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: const Key('faq_filter_all'),
                      label: const Text('Semua'),
                      selected: _filterCategory == null,
                      onSelected: (_) => setState(() => _filterCategory = null),
                    ),
                  ),
                  ...FaqCategory.values.map(
                    (category) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        key: Key('faq_filter_${category.name}'),
                        label: Text(category.label),
                        selected: _filterCategory == category,
                        onSelected: (_) =>
                            setState(() => _filterCategory = category),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: visible.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Pertanyaan tidak ditemukan. Coba kata kunci lain '
                          'atau kirim masukan melalui Feedback Aplikasi.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            color: colorScheme.outline,
                          ),
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      itemCount: visible.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final item = visible[index];
                        return Card(
                          clipBehavior: Clip.antiAlias,
                          child: ExpansionTile(
                            key: Key('faq_tile_${item.id}'),
                            shape: const Border(),
                            collapsedShape: const Border(),
                            title: Text(
                              item.question,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              item.category.label,
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.outline,
                              ),
                            ),
                            childrenPadding:
                                const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            expandedCrossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [Text(item.answer)],
                          ),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Card(
                color: colorScheme.surfaceContainerHighest,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Masih ada kendala atau saran fitur?',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 12),
                      FilledButton.icon(
                        key: const Key('faq_open_feedback_button'),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const FeedbackScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.feedback_outlined, size: 18),
                        label: const Text('Feedback'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
