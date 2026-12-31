import 'package:shared_preferences/shared_preferences.dart';

import '../models/academic_note.dart';

abstract class AcademicNoteRepository {
  Future<List<AcademicNote>> fetchNotes();
  Future<AcademicNote> createNote({
    required String title,
    required String content,
    required NoteCategory category,
    bool isPinned = false,
  });
  Future<AcademicNote> updateNote(AcademicNote note);
  Future<void> deleteNote(String id);
  Future<void> clearAllNotes();
}

void _validateNote(String title, String content) {
  final t = title.trim();
  final c = content.trim();
  if (t.isEmpty) throw ArgumentError('Judul catatan tidak boleh kosong.');
  if (t.length > 80) throw ArgumentError('Judul catatan maksimal 80 karakter.');
  if (c.isEmpty) throw ArgumentError('Isi catatan tidak boleh kosong.');
  if (c.length > 1000) throw ArgumentError('Isi catatan maksimal 1000 karakter.');
}

List<AcademicNote> _sortNotes(List<AcademicNote> input) {
  final copy = List<AcademicNote>.from(input);
  copy.sort((a, b) {
    if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
    return b.updatedAt.compareTo(a.updatedAt);
  });
  return copy;
}

class LocalAcademicNoteService implements AcademicNoteRepository {
  LocalAcademicNoteService({List<AcademicNote>? initialNotes})
      : _notes = _sortNotes(initialNotes ?? const []);

  static const int maxEntries = 100;
  List<AcademicNote> _notes;
  int _counter = 0;

  @override
  Future<List<AcademicNote>> fetchNotes() async =>
      List<AcademicNote>.unmodifiable(_sortNotes(_notes));

  @override
  Future<AcademicNote> createNote({
    required String title,
    required String content,
    required NoteCategory category,
    bool isPinned = false,
  }) async {
    _validateNote(title, content);
    _counter += 1;
    final note = AcademicNote(
      id: 'note-${DateTime.now().microsecondsSinceEpoch}-$_counter',
      title: title.trim(),
      content: content.trim(),
      category: category,
      isPinned: isPinned,
      updatedAt: DateTime.now(),
    );
    _notes = _sortNotes([note, ..._notes]);
    if (_notes.length > maxEntries) _notes = _notes.sublist(0, maxEntries);
    return note;
  }

  @override
  Future<AcademicNote> updateNote(AcademicNote note) async {
    _validateNote(note.title, note.content);
    final idx = _notes.indexWhere((item) => item.id == note.id);
    if (idx == -1) throw StateError('Catatan tidak ditemukan.');
    final updated = note.copyWith(
      title: note.title.trim(),
      content: note.content.trim(),
      updatedAt: DateTime.now(),
    );
    final next = List<AcademicNote>.from(_notes)..[idx] = updated;
    _notes = _sortNotes(next);
    return updated;
  }

  @override
  Future<void> deleteNote(String id) async {
    _notes = _notes.where((note) => note.id != id).toList();
  }

  @override
  Future<void> clearAllNotes() async {
    _notes = [];
  }
}

class SharedPreferencesAcademicNoteService implements AcademicNoteRepository {
  SharedPreferencesAcademicNoteService({
    String storageKey = defaultStorageKey,
    this.maxEntries = 100,
    Future<SharedPreferences> Function()? preferencesProvider,
  })  : _storageKey = storageKey,
        _preferencesProvider =
            preferencesProvider ?? SharedPreferences.getInstance;

  static const String defaultStorageKey = 'tanya_umrah_academic_notes_v1';
  static final SharedPreferencesAcademicNoteService instance =
      SharedPreferencesAcademicNoteService();

  final String _storageKey;
  final int maxEntries;
  final Future<SharedPreferences> Function() _preferencesProvider;
  int _counter = 0;

  @override
  Future<List<AcademicNote>> fetchNotes() async {
    final prefs = await _preferencesProvider();
    final notes = AcademicNote.decodeList(prefs.getString(_storageKey));
    return List<AcademicNote>.unmodifiable(_sortNotes(notes));
  }

  @override
  Future<AcademicNote> createNote({
    required String title,
    required String content,
    required NoteCategory category,
    bool isPinned = false,
  }) async {
    _validateNote(title, content);
    final prefs = await _preferencesProvider();
    final current = AcademicNote.decodeList(prefs.getString(_storageKey));
    _counter += 1;
    final note = AcademicNote(
      id: 'note-${DateTime.now().microsecondsSinceEpoch}-$_counter',
      title: title.trim(),
      content: content.trim(),
      category: category,
      isPinned: isPinned,
      updatedAt: DateTime.now(),
    );
    final sorted = _sortNotes([note, ...current]);
    final trimmed =
        sorted.length > maxEntries ? sorted.sublist(0, maxEntries) : sorted;
    final saved = await prefs.setString(
      _storageKey,
      AcademicNote.encodeList(trimmed),
    );
    if (!saved) throw StateError('Gagal menyimpan catatan ke lokal.');
    return note;
  }

  @override
  Future<AcademicNote> updateNote(AcademicNote note) async {
    _validateNote(note.title, note.content);
    final prefs = await _preferencesProvider();
    final current = AcademicNote.decodeList(prefs.getString(_storageKey));
    final idx = current.indexWhere((item) => item.id == note.id);
    if (idx == -1) throw StateError('Catatan tidak ditemukan.');
    final updated = note.copyWith(
      title: note.title.trim(),
      content: note.content.trim(),
      updatedAt: DateTime.now(),
    );
    current[idx] = updated;
    final saved = await prefs.setString(
      _storageKey,
      AcademicNote.encodeList(_sortNotes(current)),
    );
    if (!saved) throw StateError('Gagal memperbarui catatan di lokal.');
    return updated;
  }

  @override
  Future<void> deleteNote(String id) async {
    final prefs = await _preferencesProvider();
    final current = AcademicNote.decodeList(prefs.getString(_storageKey));
    final updated = current.where((item) => item.id != id).toList();
    if (updated.length == current.length) return;
    final saved = await prefs.setString(
      _storageKey,
      AcademicNote.encodeList(updated),
    );
    if (!saved) throw StateError('Gagal menghapus catatan dari lokal.');
  }

  @override
  Future<void> clearAllNotes() async {
    final prefs = await _preferencesProvider();
    final removed = await prefs.remove(_storageKey);
    if (!removed && prefs.containsKey(_storageKey)) {
      throw StateError('Gagal menghapus semua catatan lokal.');
    }
  }
}
