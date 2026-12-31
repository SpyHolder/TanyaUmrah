import 'package:shared_preferences/shared_preferences.dart';

import '../models/feedback_entry.dart';

abstract class FeedbackRepository {
  Future<List<FeedbackEntry>> fetchFeedbacks();
  Future<FeedbackEntry> submitFeedback({
    required int rating,
    required FeedbackCategory category,
    required String message,
  });
  Future<void> deleteFeedback(String id);
  Future<void> clearAllFeedbacks();
}

void _validateInput({
  required int rating,
  required String message,
}) {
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
}

class LocalFeedbackService implements FeedbackRepository {
  LocalFeedbackService({List<FeedbackEntry>? initialEntries})
      : _entries = List<FeedbackEntry>.from(initialEntries ?? const []);

  static final LocalFeedbackService instance = LocalFeedbackService();
  static const int maxEntries = 100;

  final List<FeedbackEntry> _entries;
  int _counter = 0;

  @override
  Future<List<FeedbackEntry>> fetchFeedbacks() async {
    return List<FeedbackEntry>.unmodifiable(_entries);
  }

  @override
  Future<FeedbackEntry> submitFeedback({
    required int rating,
    required FeedbackCategory category,
    required String message,
  }) async {
    _validateInput(rating: rating, message: message);
    _counter += 1;
    final entry = FeedbackEntry(
      id: 'fb-${DateTime.now().microsecondsSinceEpoch}-$_counter',
      rating: rating,
      category: category,
      message: message.trim(),
      createdAt: DateTime.now(),
    );
    _entries.insert(0, entry);
    if (_entries.length > maxEntries) {
      _entries.removeRange(maxEntries, _entries.length);
    }
    return entry;
  }

  @override
  Future<void> deleteFeedback(String id) async {
    _entries.removeWhere((entry) => entry.id == id);
  }

  @override
  Future<void> clearAllFeedbacks() async {
    _entries.clear();
  }
}

class SharedPreferencesFeedbackService implements FeedbackRepository {
  SharedPreferencesFeedbackService({
    String storageKey = defaultStorageKey,
    this.maxEntries = 100,
    Future<SharedPreferences> Function()? preferencesProvider,
  })  : _storageKey = storageKey,
        _preferencesProvider =
            preferencesProvider ?? SharedPreferences.getInstance;

  static const String defaultStorageKey = 'tanya_umrah_feedback_entries_v1';
  static final SharedPreferencesFeedbackService instance =
      SharedPreferencesFeedbackService();

  final String _storageKey;
  final int maxEntries;
  final Future<SharedPreferences> Function() _preferencesProvider;
  int _counter = 0;

  @override
  Future<List<FeedbackEntry>> fetchFeedbacks() async {
    final prefs = await _preferencesProvider();
    final raw = prefs.getString(_storageKey);
    return List<FeedbackEntry>.unmodifiable(FeedbackEntry.decodeList(raw));
  }

  @override
  Future<FeedbackEntry> submitFeedback({
    required int rating,
    required FeedbackCategory category,
    required String message,
  }) async {
    _validateInput(rating: rating, message: message);
    final prefs = await _preferencesProvider();
    final current = FeedbackEntry.decodeList(prefs.getString(_storageKey));

    _counter += 1;
    final entry = FeedbackEntry(
      id: 'fb-${DateTime.now().microsecondsSinceEpoch}-$_counter',
      rating: rating,
      category: category,
      message: message.trim(),
      createdAt: DateTime.now(),
    );

    final updated = <FeedbackEntry>[entry, ...current];
    final trimmedList =
        updated.length > maxEntries ? updated.sublist(0, maxEntries) : updated;

    final saved = await prefs.setString(
      _storageKey,
      FeedbackEntry.encodeList(trimmedList),
    );
    if (!saved) {
      throw StateError('Gagal menyimpan feedback ke penyimpanan lokal.');
    }
    return entry;
  }

  @override
  Future<void> deleteFeedback(String id) async {
    final prefs = await _preferencesProvider();
    final current = FeedbackEntry.decodeList(prefs.getString(_storageKey));
    final updated = current.where((entry) => entry.id != id).toList();
    if (updated.length == current.length) return;

    final saved = await prefs.setString(
      _storageKey,
      FeedbackEntry.encodeList(updated),
    );
    if (!saved) {
      throw StateError('Gagal menghapus feedback dari penyimpanan lokal.');
    }
  }

  @override
  Future<void> clearAllFeedbacks() async {
    final prefs = await _preferencesProvider();
    final removed = await prefs.remove(_storageKey);
    if (!removed && prefs.containsKey(_storageKey)) {
      throw StateError('Gagal membersihkan riwayat feedback lokal.');
    }
  }
}
