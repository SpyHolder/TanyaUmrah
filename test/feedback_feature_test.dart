import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tanya_umrah/models/feedback_entry.dart';
import 'package:tanya_umrah/screens/feedback_screen.dart';
import 'package:tanya_umrah/services/feedback_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FeedbackEntry', () {
    test('toJson dan fromJson menjaga integritas data', () {
      final original = FeedbackEntry(
        id: 'fb-1',
        rating: 5,
        category: FeedbackCategory.saran,
        message: 'Tampilan mudah digunakan.',
        createdAt: DateTime(2026, 12, 31, 10, 30),
      );

      final parsed = FeedbackEntry.fromJson(original.toJson());
      expect(parsed.id, original.id);
      expect(parsed.rating, 5);
      expect(parsed.category, FeedbackCategory.saran);
      expect(parsed.message, original.message);
      expect(parsed.createdAt, original.createdAt);
    });

    test('fromName fallback ke lainnya untuk kategori tidak dikenal', () {
      expect(
        FeedbackCategory.fromName('tidak_ada'),
        FeedbackCategory.lainnya,
      );
    });

    test('decodeList mengabaikan JSON rusak dan entri tidak valid', () {
      expect(FeedbackEntry.decodeList('{rusak'), isEmpty);

      const mixedJson = '''
      [
        {"id": "ok-1", "rating": 4, "category": "bug", "message": "Pesan valid panjang.", "createdAt": "2026-12-31T10:00:00.000"},
        {"id": "", "rating": 5, "category": "saran", "message": "ID kosong.", "createdAt": "2026-12-31T10:00:00.000"},
        {"id": "bad-rating", "rating": 9, "category": "saran", "message": "Rating salah.", "createdAt": "2026-12-31T10:00:00.000"},
        "bukan_map"
      ]
      ''';
      final decoded = FeedbackEntry.decodeList(mixedJson);
      expect(decoded.length, 1);
      expect(decoded.first.id, 'ok-1');
    });
  });

  group('LocalFeedbackService', () {
    test('submitFeedback menyimpan pesan yang sudah di-trim', () async {
      final service = LocalFeedbackService();
      final saved = await service.submitFeedback(
        rating: 4,
        category: FeedbackCategory.bug,
        message: '  Tombol kirim kadang lambat merespons.  ',
      );

      expect(saved.message, 'Tombol kirim kadang lambat merespons.');
      final list = await service.fetchFeedbacks();
      expect(list.length, 1);
      expect(list.first.id, saved.id);
    });

    test('menolak rating di luar rentang 1..5 atau pesan terlalu pendek/panjang',
        () async {
      final service = LocalFeedbackService();

      expect(
        () => service.submitFeedback(
          rating: 0,
          category: FeedbackCategory.lainnya,
          message: 'Pesan sudah lebih dari sepuluh karakter.',
        ),
        throwsA(isA<ArgumentError>()),
      );

      expect(
        () => service.submitFeedback(
          rating: 5,
          category: FeedbackCategory.lainnya,
          message: 'Pendek',
        ),
        throwsA(isA<ArgumentError>()),
      );

      expect(
        () => service.submitFeedback(
          rating: 5,
          category: FeedbackCategory.lainnya,
          message: 'a' * 501,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('deleteFeedback dan clearAllFeedbacks memperbarui daftar', () async {
      final service = LocalFeedbackService();
      final first = await service.submitFeedback(
        rating: 5,
        category: FeedbackCategory.saran,
        message: 'Feedback pertama yang cukup panjang.',
      );
      final second = await service.submitFeedback(
        rating: 3,
        category: FeedbackCategory.bug,
        message: 'Feedback kedua yang cukup panjang.',
      );

      await service.deleteFeedback(first.id);
      final afterDelete = await service.fetchFeedbacks();
      expect(afterDelete.map((e) => e.id), [second.id]);

      await service.clearAllFeedbacks();
      expect(await service.fetchFeedbacks(), isEmpty);
    });
  });

  group('SharedPreferencesFeedbackService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('menyimpan feedback permanen antar instance service', () async {
      final serviceA = SharedPreferencesFeedbackService();
      final saved = await serviceA.submitFeedback(
        rating: 5,
        category: FeedbackCategory.jawabanAi,
        message: 'Jawaban akademik sangat jelas dan cepat.',
      );

      final serviceB = SharedPreferencesFeedbackService();
      final loaded = await serviceB.fetchFeedbacks();
      expect(loaded.length, 1);
      expect(loaded.first.id, saved.id);
      expect(loaded.first.rating, 5);
    });

    test('menangani JSON lokal yang rusak tanpa crash', () async {
      SharedPreferences.setMockInitialValues({
        SharedPreferencesFeedbackService.defaultStorageKey: '{invalid_json',
      });

      final service = SharedPreferencesFeedbackService();
      expect(await service.fetchFeedbacks(), isEmpty);
    });

    test('deleteFeedback menghapus data secara permanen', () async {
      final serviceA = SharedPreferencesFeedbackService();
      final saved = await serviceA.submitFeedback(
        rating: 4,
        category: FeedbackCategory.bug,
        message: 'Tampilan agak lambat saat memuat jadwal.',
      );

      await serviceA.deleteFeedback(saved.id);
      final serviceB = SharedPreferencesFeedbackService();
      expect(await serviceB.fetchFeedbacks(), isEmpty);
    });

    test('clearAllFeedbacks membersihkan penyimpanan lokal', () async {
      final service = SharedPreferencesFeedbackService();
      await service.submitFeedback(
        rating: 5,
        category: FeedbackCategory.saran,
        message: 'Saran penambahan mode gelap di aplikasi.',
      );
      await service.submitFeedback(
        rating: 4,
        category: FeedbackCategory.lainnya,
        message: 'Navigasi menu profil sudah sangat jelas.',
      );

      await service.clearAllFeedbacks();
      expect(await service.fetchFeedbacks(), isEmpty);
    });

    test('membatasi jumlah entri maksimum sesuai maxEntries', () async {
      final service = SharedPreferencesFeedbackService(maxEntries: 3);
      for (var i = 1; i <= 4; i++) {
        await service.submitFeedback(
          rating: 4,
          category: FeedbackCategory.saran,
          message: 'Pesan pengujian batas kapasitas ke-$i.',
        );
      }

      final loaded = await service.fetchFeedbacks();
      expect(loaded.length, 3);
      expect(loaded.first.message, 'Pesan pengujian batas kapasitas ke-4.');
      expect(loaded.last.message, 'Pesan pengujian batas kapasitas ke-2.');
    });
  });

  group('FeedbackScreen widget', () {
    testWidgets('menampilkan error validasi jika rating dan pesan kosong',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: FeedbackScreen(repository: LocalFeedbackService()),
        ),
      );
      await tester.pumpAndSettle();

      final submitBtn = find.byKey(const Key('submit_feedback_button'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(
        find.text('Pilih rating bintang terlebih dahulu.'),
        findsOneWidget,
      );
      expect(find.text('Pesan feedback tidak boleh kosong.'), findsOneWidget);
    });

    testWidgets(
        'berhasil mengirim feedback, menampilkan ringkasan, dan tersimpan di riwayat',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: FeedbackScreen(repository: LocalFeedbackService()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('4 bintang'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('category_chip_saran')));
      await tester.pump();
      await tester.enterText(
        find.byType(TextFormField),
        'Tambahkan fitur pencarian riwayat chat.',
      );

      final submitBtn = find.byKey(const Key('submit_feedback_button'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(
        find.text('Terima kasih, feedback berhasil dikirim.'),
        findsOneWidget,
      );
      expect(find.text('4.0 / 5'), findsOneWidget);
      expect(
        find.text('Tambahkan fitur pencarian riwayat chat.'),
        findsOneWidget,
      );
    });

    testWidgets('filter kategori menyaring daftar riwayat feedback',
        (tester) async {
      final repo = LocalFeedbackService(
        initialEntries: [
          FeedbackEntry(
            id: 'fb-bug-1',
            rating: 2,
            category: FeedbackCategory.bug,
            message: 'Ada kendala saat membuka halaman dokumen.',
            createdAt: DateTime(2026, 12, 31, 9, 0),
          ),
          FeedbackEntry(
            id: 'fb-saran-1',
            rating: 5,
            category: FeedbackCategory.saran,
            message: 'Tambahkan pengingat jadwal otomatis.',
            createdAt: DateTime(2026, 12, 31, 10, 0),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(home: FeedbackScreen(repository: repo)),
      );
      await tester.pumpAndSettle();

      final bugFilter = find.byKey(const Key('filter_chip_bug'));
      await tester.ensureVisible(bugFilter);
      await tester.tap(bugFilter);
      await tester.pumpAndSettle();

      expect(
        find.text('Ada kendala saat membuka halaman dokumen.'),
        findsOneWidget,
      );
      expect(
        find.text('Tambahkan pengingat jadwal otomatis.'),
        findsNothing,
      );

      final allFilter = find.byKey(const Key('filter_chip_all'));
      await tester.ensureVisible(allFilter);
      await tester.tap(allFilter);
      await tester.pumpAndSettle();

      expect(
        find.text('Tambahkan pengingat jadwal otomatis.'),
        findsOneWidget,
      );
    });

    testWidgets('menghapus satu feedback melalui dialog konfirmasi',
        (tester) async {
      final repo = LocalFeedbackService(
        initialEntries: [
          FeedbackEntry(
            id: 'fb-test-1',
            rating: 4,
            category: FeedbackCategory.jawabanAi,
            message: 'Jawaban sudah cukup membantu mahasiswa.',
            createdAt: DateTime(2026, 12, 31, 11, 0),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(home: FeedbackScreen(repository: repo)),
      );
      await tester.pumpAndSettle();

      final deleteBtn = find.byKey(const Key('delete_feedback_fb-test-1'));
      await tester.ensureVisible(deleteBtn);
      await tester.tap(deleteBtn);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('confirm_delete_button')));
      await tester.pumpAndSettle();

      expect(
        find.text('Jawaban sudah cukup membantu mahasiswa.'),
        findsNothing,
      );
      expect(
        find.text('Belum ada feedback yang tersimpan di perangkat ini.'),
        findsOneWidget,
      );
    });

    testWidgets('menghapus semua riwayat feedback melalui dialog konfirmasi',
        (tester) async {
      final repo = LocalFeedbackService(
        initialEntries: [
          FeedbackEntry(
            id: 'fb-all-1',
            rating: 5,
            category: FeedbackCategory.saran,
            message: 'Saran pertama untuk riwayat pengujian.',
            createdAt: DateTime(2026, 12, 31, 11, 0),
          ),
          FeedbackEntry(
            id: 'fb-all-2',
            rating: 3,
            category: FeedbackCategory.bug,
            message: 'Laporan kedua untuk riwayat pengujian.',
            createdAt: DateTime(2026, 12, 31, 12, 0),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(home: FeedbackScreen(repository: repo)),
      );
      await tester.pumpAndSettle();

      final clearBtn = find.byKey(const Key('clear_all_feedback_button'));
      await tester.ensureVisible(clearBtn);
      await tester.tap(clearBtn);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('confirm_clear_all_button')));
      await tester.pumpAndSettle();

      expect(
        find.text('Belum ada feedback yang tersimpan di perangkat ini.'),
        findsOneWidget,
      );
    });
  });
}
