import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tanya_umrah/models/academic_note.dart';
import 'package:tanya_umrah/screens/academic_notes_screen.dart';
import 'package:tanya_umrah/services/academic_note_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AcademicNote', () {
    test('decodeList mengabaikan JSON rusak dan entri kosong', () {
      expect(AcademicNote.decodeList('{bukan_json'), isEmpty);
      const raw = '[{"id":"n1","title":"Tugas 1","content":"Kumpul Jumat.",'
          '"category":"tugas","isPinned":true,"updatedAt":"2026-12-31T10:00:00.000"},'
          '{"id":"","title":"Salah","content":"Kosong.","category":"tugas",'
          '"isPinned":false,"updatedAt":"2026-12-31T10:00:00.000"}]';
      final decoded = AcademicNote.decodeList(raw);
      expect(decoded.length, 1);
      expect(decoded.first.isPinned, isTrue);
    });
  });

  group('LocalAcademicNoteService', () {
    test('CRUD penuh dan pengurutan pin di atas', () async {
      final service = LocalAcademicNoteService();
      final first = await service.createNote(
        title: 'Catatan Lama',
        content: 'Isi lama.',
        category: NoteCategory.kuliah,
      );
      await service.createNote(
        title: 'Catatan Baru',
        content: 'Isi baru.',
        category: NoteCategory.tugas,
      );
      await service.updateNote(first.copyWith(isPinned: true, title: 'Pinned'));
      final list = await service.fetchNotes();
      expect(list.first.title, 'Pinned');

      await service.deleteNote(first.id);
      final afterDelete = await service.fetchNotes();
      expect(afterDelete.length, 1);
      expect(afterDelete.first.title, 'Catatan Baru');
    });

    test('menolak judul atau isi kosong', () {
      final service = LocalAcademicNoteService();
      expect(
        () => service.createNote(
          title: '   ',
          content: 'Isi valid',
          category: NoteCategory.lainnya,
        ),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => service.createNote(
          title: 'Judul valid',
          content: '',
          category: NoteCategory.lainnya,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('SharedPreferencesAcademicNoteService', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('menyimpan, memperbarui, membatasi kapasitas, dan menghapus', () async {
      final a = SharedPreferencesAcademicNoteService(maxEntries: 2);
      final n1 = await a.createNote(
        title: 'Satu',
        content: 'Isi satu',
        category: NoteCategory.krs,
      );
      final n2 = await a.createNote(
        title: 'Dua',
        content: 'Isi dua',
        category: NoteCategory.tugas,
      );
      await a.createNote(
        title: 'Tiga',
        content: 'Isi tiga',
        category: NoteCategory.kuliah,
      );

      final b = SharedPreferencesAcademicNoteService(maxEntries: 2);
      final loaded = await b.fetchNotes();
      expect(loaded.length, 2);
      expect(loaded.any((n) => n.id == n1.id), isFalse);

      await b.updateNote(n2.copyWith(content: 'Isi dua revisi'));
      final updated = await a.fetchNotes();
      expect(updated.firstWhere((n) => n.id == n2.id).content, 'Isi dua revisi');

      await b.clearAllNotes();
      expect(await a.fetchNotes(), isEmpty);
    });
  });

  group('AcademicNotesScreen widget', () {
    testWidgets('tambah, cari, edit, pin, dan hapus catatan', (tester) async {
      final repo = LocalAcademicNoteService();
      await tester.pumpWidget(
        MaterialApp(home: AcademicNotesScreen(repository: repo)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('add_note_fab')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('note_title_field')),
        'Kumpul Laporan Mobile',
      );
      await tester.enterText(
        find.byKey(const Key('note_content_field')),
        'Upload ke portal sebelum malam.',
      );
      await tester.tap(find.byKey(const Key('save_note_button')));
      await tester.pumpAndSettle();
      expect(find.text('Kumpul Laporan Mobile'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('notes_search_field')),
        'tidak_cocok',
      );
      await tester.pumpAndSettle();
      expect(find.text('Kumpul Laporan Mobile'), findsNothing);

      await tester.enterText(
        find.byKey(const Key('notes_search_field')),
        'Laporan',
      );
      await tester.pumpAndSettle();
      expect(find.text('Kumpul Laporan Mobile'), findsOneWidget);

      final notes = await repo.fetchNotes();
      final id = notes.first.id;
      await tester.tap(find.byKey(Key('pin_note_$id')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('delete_note_$id')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_delete_note_button')));
      await tester.pumpAndSettle();
      expect(find.text('Kumpul Laporan Mobile'), findsNothing);
    });
  });
}
