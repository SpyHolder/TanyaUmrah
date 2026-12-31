import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tanya_umrah/models/feedback_entry.dart';
import 'package:tanya_umrah/screens/feedback_screen.dart';
import 'package:tanya_umrah/services/feedback_service.dart';

void main() {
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

    test('menolak rating di luar rentang 1..5 atau pesan terlalu pendek',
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

    testWidgets('berhasil mengirim feedback dan menampilkannya di riwayat',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: FeedbackScreen(repository: LocalFeedbackService()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('4 bintang'));
      await tester.pump();
      await tester.tap(find.text('Saran Fitur'));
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
      expect(
        find.text('Tambahkan fitur pencarian riwayat chat.'),
        findsOneWidget,
      );
    });
  });
}
