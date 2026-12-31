import 'package:flutter/material.dart';

import '../models/feedback_entry.dart';
import '../services/feedback_service.dart';
import '../widgets/star_rating_input.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({
    super.key,
    this.repository,
  });

  final FeedbackRepository? repository;

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final _formKey = GlobalKey<FormState>();
  final _messageController = TextEditingController();

  late final FeedbackRepository _repository;
  List<FeedbackEntry> _entries = const [];
  FeedbackCategory _selectedCategory = FeedbackCategory.jawabanAi;
  FeedbackCategory? _filterCategory;
  int _rating = 0;

  bool _isLoadingHistory = true;
  bool _isSubmitting = false;
  bool _isClearing = false;
  String? _deletingId;
  bool _showRatingError = false;
  String? _loadError;
  String? _submitError;

  List<FeedbackEntry> get _filteredEntries {
    if (_filterCategory == null) return _entries;
    return _entries
        .where((entry) => entry.category == _filterCategory)
        .toList();
  }

  double get _averageRating {
    if (_entries.isEmpty) return 0;
    final total = _entries.fold<int>(0, (sum, item) => sum + item.rating);
    return total / _entries.length;
  }

  @override
  void initState() {
    super.initState();
    _repository =
        widget.repository ?? SharedPreferencesFeedbackService.instance;
    _loadHistory();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoadingHistory = true;
      _loadError = null;
    });

    try {
      final data = await _repository.fetchFeedbacks();
      if (!mounted) return;
      setState(() {
        _entries = data;
        _isLoadingHistory = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Gagal memuat riwayat feedback.';
        _isLoadingHistory = false;
      });
    }
  }

  Future<void> _handleSubmit() async {
    FocusScope.of(context).unfocus();
    final isFormValid = _formKey.currentState?.validate() ?? false;
    final hasValidRating = _rating >= 1 && _rating <= 5;

    setState(() {
      _showRatingError = !hasValidRating;
      _submitError = null;
    });

    if (!isFormValid || !hasValidRating) return;

    setState(() => _isSubmitting = true);

    try {
      final saved = await _repository.submitFeedback(
        rating: _rating,
        category: _selectedCategory,
        message: _messageController.text,
      );
      if (!mounted) return;

      setState(() {
        _entries = [saved, ..._entries];
        _rating = 0;
        _selectedCategory = FeedbackCategory.jawabanAi;
        _showRatingError = false;
        _isSubmitting = false;
      });
      _messageController.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Terima kasih, feedback berhasil dikirim.'),
        ),
      );
    } on ArgumentError catch (e) {
      if (!mounted) return;
      setState(() {
        _submitError = e.message?.toString() ?? 'Input tidak valid.';
        _isSubmitting = false;
      });
    } on StateError catch (e) {
      if (!mounted) return;
      setState(() {
        _submitError = e.message;
        _isSubmitting = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitError = 'Terjadi kendala saat menyimpan feedback. Coba lagi.';
        _isSubmitting = false;
      });
    }
  }

  Future<void> _confirmDelete(FeedbackEntry entry) async {
    final colorScheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Feedback?'),
        content: const Text(
          'Feedback ini akan dihapus permanen dari penyimpanan perangkat.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('confirm_delete_button'),
            style: FilledButton.styleFrom(backgroundColor: colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _deletingId = entry.id);
    try {
      await _repository.deleteFeedback(entry.id);
      if (!mounted) return;
      setState(() {
        _entries = _entries.where((item) => item.id != entry.id).toList();
        _deletingId = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Feedback berhasil dihapus.')),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _deletingId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menghapus feedback. Coba lagi.')),
      );
    }
  }

  Future<void> _confirmClearAll() async {
    final colorScheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Semua Riwayat?'),
        content: const Text(
          'Semua feedback yang tersimpan di perangkat ini akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('confirm_clear_all_button'),
            style: FilledButton.styleFrom(backgroundColor: colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus Semua'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isClearing = true);
    try {
      await _repository.clearAllFeedbacks();
      if (!mounted) return;
      setState(() {
        _entries = const [];
        _filterCategory = null;
        _isClearing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Semua riwayat feedback berhasil dihapus.'),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isClearing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal menghapus riwayat feedback. Coba lagi.'),
        ),
      );
    }
  }

  String _formatDateTime(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day/$month/${dt.year} $hour:$minute';
  }

  Widget _buildSummaryCard(ColorScheme colorScheme, TextTheme textTheme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total Tersimpan',
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.outline,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_entries.length}',
                    style: textTheme.titleLarge?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              height: 36,
              width: 1,
              color: colorScheme.outlineVariant,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rata-rata Rating',
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.outline,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_averageRating.toStringAsFixed(1)} / 5',
                    style: textTheme.titleLarge?.copyWith(
                      color: Colors.amber.shade800,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ChoiceChip(
          key: const Key('filter_chip_all'),
          label: const Text('Semua'),
          selected: _filterCategory == null,
          onSelected: (_) {
            setState(() => _filterCategory = null);
          },
        ),
        ...FeedbackCategory.values.map((category) {
          return ChoiceChip(
            key: Key('filter_chip_${category.name}'),
            label: Text(category.label),
            selected: _filterCategory == category,
            onSelected: (_) {
              setState(() => _filterCategory = category);
            },
          );
        }),
      ],
    );
  }

  Widget _buildHistorySection(ColorScheme colorScheme, TextTheme textTheme) {
    if (_isLoadingHistory) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_loadError != null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(_loadError!, style: TextStyle(color: colorScheme.error)),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _loadHistory,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (_entries.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Belum ada feedback yang tersimpan di perangkat ini.',
            style: textTheme.bodyMedium?.copyWith(color: colorScheme.outline),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final visibleEntries = _filteredEntries;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSummaryCard(colorScheme, textTheme),
        const SizedBox(height: 12),
        _buildFilterChips(),
        const SizedBox(height: 12),
        if (visibleEntries.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Tidak ada feedback pada kategori ${_filterCategory!.label}.',
                style:
                    textTheme.bodyMedium?.copyWith(color: colorScheme.outline),
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: visibleEntries.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final item = visibleEntries[index];
              final isDeleting = _deletingId == item.id;
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: colorScheme.primary,
                    foregroundColor: colorScheme.onPrimary,
                    child: Text('${item.rating}'),
                  ),
                  title: Text(item.category.label),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(item.message),
                      const SizedBox(height: 4),
                      Text(
                        _formatDateTime(item.createdAt),
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.outline,
                        ),
                      ),
                    ],
                  ),
                  trailing: Semantics(
                    button: true,
                    label: 'Hapus feedback ${item.category.label}',
                    child: IconButton(
                      key: Key('delete_feedback_${item.id}'),
                      tooltip: 'Hapus feedback',
                      onPressed: isDeleting || _isClearing
                          ? null
                          : () => _confirmDelete(item),
                      icon: isDeleting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              Icons.delete_outline_rounded,
                              color: colorScheme.error,
                            ),
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Feedback Aplikasi'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Seberapa puas kamu dengan TanyaUmrah?',
                          style: textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        StarRatingInput(
                          value: _rating,
                          onChanged: (value) {
                            setState(() {
                              _rating = value;
                              _showRatingError = false;
                            });
                          },
                        ),
                        if (_showRatingError)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              'Pilih rating bintang terlebih dahulu.',
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.error,
                              ),
                            ),
                          ),
                        const SizedBox(height: 16),
                        Text('Kategori', style: textTheme.titleSmall),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: FeedbackCategory.values.map((category) {
                            return ChoiceChip(
                              key: Key('category_chip_${category.name}'),
                              label: Text(category.label),
                              selected: _selectedCategory == category,
                              onSelected: (_) {
                                setState(() => _selectedCategory = category);
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _messageController,
                          maxLines: 4,
                          maxLength: 500,
                          decoration: const InputDecoration(
                            labelText: 'Pesan atau masukan',
                            hintText:
                                'Tuliskan kendala, saran fitur, atau penilaian jawaban...',
                            border: OutlineInputBorder(),
                            alignLabelWithHint: true,
                          ),
                          validator: (value) {
                            final trimmed = (value ?? '').trim();
                            if (trimmed.isEmpty) {
                              return 'Pesan feedback tidak boleh kosong.';
                            }
                            if (trimmed.length < 10) {
                              return 'Pesan minimal 10 karakter.';
                            }
                            return null;
                          },
                        ),
                        if (_submitError != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _submitError!,
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.error,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            key: const Key('submit_feedback_button'),
                            onPressed: _isSubmitting ? null : _handleSubmit,
                            icon: _isSubmitting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.send_rounded),
                            label: Text(
                              _isSubmitting ? 'Mengirim...' : 'Kirim Feedback',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Riwayat Feedback Tersimpan',
                      style: textTheme.titleMedium,
                    ),
                  ),
                  if (!_isLoadingHistory &&
                      _loadError == null &&
                      _entries.isNotEmpty)
                    TextButton.icon(
                      key: const Key('clear_all_feedback_button'),
                      onPressed: _isClearing ? null : _confirmClearAll,
                      icon: Icon(
                        Icons.delete_sweep_outlined,
                        size: 18,
                        color: colorScheme.error,
                      ),
                      label: Text(
                        'Hapus Semua',
                        style: TextStyle(color: colorScheme.error),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              _buildHistorySection(colorScheme, textTheme),
            ],
          ),
        ),
      ),
    );
  }
}
