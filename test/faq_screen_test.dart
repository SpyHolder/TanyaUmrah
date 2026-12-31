import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tanya_umrah/screens/faq_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('pencarian menyaring pertanyaan FAQ', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: FaqScreen()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('faq_search_field')), 'IPK');
    await tester.pumpAndSettle();
    expect(
      find.text('Apakah Kalkulator IPK mengubah IPK resmi saya?'),
      findsOneWidget,
    );
    expect(
      find.text('Akun apa yang digunakan untuk masuk ke TanyaUmrah?'),
      findsNothing,
    );
  });

  testWidgets('filter kategori menyaring item FAQ', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: FaqScreen()));
    await tester.pumpAndSettle();
    final chip = find.byKey(const Key('faq_filter_data'));
    await tester.ensureVisible(chip);
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(
      find.text('Di mana Feedback, Catatan Akademik, dan draf IPK disimpan?'),
      findsOneWidget,
    );
  });

  testWidgets('ketuk pertanyaan membuka jawaban', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: FaqScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('faq_tile_faq-login')));
    await tester.pumpAndSettle();
    expect(find.textContaining('@student.umrah.ac.id'), findsOneWidget);
  });

  testWidgets('tombol Feedback membuka layar Feedback', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: FaqScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('faq_open_feedback_button')));
    await tester.pumpAndSettle();
    expect(find.text('Feedback Aplikasi'), findsOneWidget);
  });
}
