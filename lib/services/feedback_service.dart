import '../models/feedback_entry.dart';

abstract class FeedbackRepository {
  Future<List<FeedbackEntry>> fetchFeedbacks();
  Future<FeedbackEntry> submitFeedback({
    required int rating,
    required FeedbackCategory category,
    required String message,
  });
}

class LocalFeedbackService implements FeedbackRepository {
  LocalFeedbackService({List<FeedbackEntry>? initialEntries})
      : _entries = List<FeedbackEntry>.from(initialEntries ?? const []);

  static final LocalFeedbackService instance = LocalFeedbackService();

  final List<FeedbackEntry> _entries;
  int _counter = 0;

  @override
  Future<List<FeedbackEntry>> fetchFeedbacks() async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    return List<FeedbackEntry>.unmodifiable(_entries);
  }

  @override
  Future<FeedbackEntry> submitFeedback({
    required int rating,
    required FeedbackCategory category,
    required String message,
  }) async {
    final trimmed = message.trim();
    if (rating < 1 || rating > 5) {
      throw ArgumentError('Rating harus berada di antara 1 sampai 5.');
    }
    if (trimmed.length < 10) {
      throw ArgumentError('Pesan feedback minimal 10 karakter.');
    }
    if (trimmed.length > 500) {
      throw ArgumentError('Pesan feedback maksimal 500 karakter.');
    }

    await Future<void>.delayed(const Duration(milliseconds: 250));
    _counter += 1;
    final entry = FeedbackEntry(
      id: 'fb-${DateTime.now().microsecondsSinceEpoch}-$_counter',
      rating: rating,
      category: category,
      message: trimmed,
      createdAt: DateTime.now(),
    );
    _entries.insert(0, entry);
    return entry;
  }
}
