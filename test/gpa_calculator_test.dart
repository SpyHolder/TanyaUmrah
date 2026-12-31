import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tanya_umrah/models/gpa_course.dart';
import 'package:tanya_umrah/screens/gpa_calculator_screen.dart';
import 'package:tanya_umrah/services/gpa_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('GpaCourse & GpaSnapshot', () {
    test('decodeList mengabaikan JSON rusak dan entri tidak valid', () {
      expect(GpaCourse.decodeList('{rusak'), isEmpty);
      const raw = '[{"id":"c1","name":"Basis Data","credits":3,"grade":"a"},'
          '{"id":"","name":"Kosong","credits":3,"grade":"a"},'
          '{"id":"c2","name":"SKS Salah","credits":9,"grade":"a"}]';
      final decoded = GpaCourse.decodeList(raw);
      expect(decoded.length, 1);
      expect(decoded.first.grade, GradeScale.a);
    });

    test('GpaSnapshot decode mengembalikan default aman saat rusak', () {
      final snap = GpaSnapshot.decode('bukan_json');
      expect(snap.previousCredits, 0);
      expect(snap.previousGpa, 0.0);
      expect(snap.courses, isEmpty);
    });
  });

  group('GpaCalculator', () {
    test('menghitung IPS dan IPK kumulatif dengan akurat', () {
      final summary = GpaCalculator.calculate(
        previousCredits: 40,
        previousGpa: 3.50,
        courses: const [
          GpaCourse(id: '1', name: 'A', credits: 3, grade: GradeScale.a),
          GpaCourse(id: '2', name: 'B', credits: 3, grade: GradeScale.bPlus),
          GpaCourse(id: '3', name: 'C', credits: 4, grade: GradeScale.b),
        ],
      );
      expect(summary.semesterCredits, 10);
      expect(summary.semesterGpa, closeTo(3.39, 0.001));
      expect(summary.cumulativeCredits, 50);
      expect(summary.cumulativeGpa, closeTo(3.478, 0.001));
    });

    test('menangani kosong dan menolak input di luar batas', () {
      final empty = GpaCalculator.calculate(
        previousCredits: 0,
        previousGpa: 0,
        courses: const [],
      );
      expect(empty.cumulativeGpa, 0.0);
      expect(
        () => GpaCalculator.calculate(
          previousCredits: 10,
          previousGpa: 4.5,
          courses: const [],
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('estimasi target IPK tercapai, sudah lewat, dan mustahil', () {
      final ok = GpaCalculator.calculateTarget(
        currentCredits: 80,
        currentGpa: 3.20,
        targetGpa: 3.30,
        plannedCredits: 20,
      );
      expect(ok.isAchievable, isTrue);
      expect(ok.requiredGpa, closeTo(3.70, 0.001));

      final hard = GpaCalculator.calculateTarget(
        currentCredits: 80,
        currentGpa: 3.20,
        targetGpa: 3.40,
        plannedCredits: 20,
      );
      expect(hard.isAchievable, isFalse);

      final done = GpaCalculator.calculateTarget(
        currentCredits: 80,
        currentGpa: 3.60,
        targetGpa: 2.50,
        plannedCredits: 20,
      );
      expect(done.alreadyReached, isTrue);
    });
  });

  group('SharedPreferencesGpaService', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('menyimpan dan mereset draf antar instance', () async {
      final a = SharedPreferencesGpaService();
      await a.saveSnapshot(
        const GpaSnapshot(
          previousCredits: 36,
          previousGpa: 3.45,
          courses: [
            GpaCourse(
              id: 'k1',
              name: 'Struktur Data',
              credits: 3,
              grade: GradeScale.aMinus,
            ),
          ],
        ),
      );
      final b = SharedPreferencesGpaService();
      final loaded = await b.loadSnapshot();
      expect(loaded.courses.length, 1);
      await b.clearSnapshot();
      expect((await a.loadSnapshot()).courses, isEmpty);
    });
  });

  group('GpaCalculatorScreen widget', () {
    testWidgets('tambah mata kuliah memperbarui IPS, IPK, dan target',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(home: GpaCalculatorScreen(repository: LocalGpaService())),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('prev_credits_field')), '20');
      await tester.enterText(find.byKey(const Key('prev_gpa_field')), '3.50');
      await tester.tap(find.byKey(const Key('add_course_fab')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('course_name_field')),
        'Pemrograman Mobile',
      );
      final gradeA = find.byKey(const Key('grade_chip_a'));
      await tester.ensureVisible(gradeA);
      await tester.tap(gradeA);
      final saveBtn = find.byKey(const Key('save_course_button'));
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(find.text('Pemrograman Mobile'), findsOneWidget);
      expect(find.text('4.00'), findsOneWidget);

      final targetField = find.byKey(const Key('target_gpa_field'));
      await tester.ensureVisible(targetField);
      await tester.enterText(targetField, '3.60');
      final calcBtn = find.byKey(const Key('calculate_target_button'));
      await tester.ensureVisible(calcBtn);
      await tester.tap(calcBtn);
      await tester.pumpAndSettle();
      expect(find.textContaining('3.64'), findsOneWidget);
    });
  });
}
