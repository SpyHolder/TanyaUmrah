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
  int _rating = 0;

  bool _isLoadingHistory = true;
  bool _isSubmitting = false;
  bool _showRatingError = false;
  String? _loadError;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? LocalFeedbackService.instance;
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
        const SnackBar(content: Text('Terima kasih, feedback berhasil dikirim.')),
      );
    } on ArgumentError catch (e) {
      if (!mounted) return;
      setState(() {
        _submitError = e.message?.toString() ?? 'Input tidak valid.';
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

  String _formatDateTime(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day/$month/${dt.year} $hour:$minute';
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
            'Belum ada feedback yang dikirim pada sesi ini.',
            style: textTheme.bodyMedium?.copyWith(color: colorScheme.outline),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _entries.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = _entries[index];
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
          ),
        );
      },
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
              Text('Riwayat Feedback Sesi Ini', style: textTheme.titleMedium),
              const SizedBox(height: 8),
              _buildHistorySection(colorScheme, textTheme),
            ],
          ),
        ),
      ),
    );
  }
}
