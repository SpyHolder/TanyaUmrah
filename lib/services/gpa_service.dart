import 'package:shared_preferences/shared_preferences.dart';

import '../models/gpa_course.dart';

class GpaCalculator {
  const GpaCalculator._();

  static GpaSummary calculate({
    required int previousCredits,
    required double previousGpa,
    required List<GpaCourse> courses,
  }) {
    if (previousCredits < 0 || previousCredits > 200) {
      throw ArgumentError('Total SKS sebelumnya harus antara 0 sampai 200.');
    }
    if (previousGpa < 0.0 || previousGpa > 4.0) {
      throw ArgumentError('IPK sebelumnya harus antara 0.00 sampai 4.00.');
    }

    final semCredits = courses.fold<int>(0, (sum, c) => sum + c.credits);
    final semPoints = courses.fold<double>(0, (sum, c) => sum + c.qualityPoints);
    final semGpa = semCredits == 0 ? 0.0 : semPoints / semCredits;

    final totalCredits = previousCredits + semCredits;
    final prevPoints = previousCredits * previousGpa;
    final cumGpa =
        totalCredits == 0 ? 0.0 : (prevPoints + semPoints) / totalCredits;

    return GpaSummary(
      semesterCredits: semCredits,
      semesterGpa: semGpa,
      cumulativeCredits: totalCredits,
      cumulativeGpa: cumGpa,
    );
  }

  static TargetGpaResult calculateTarget({
    required int currentCredits,
    required double currentGpa,
    required double targetGpa,
    required int plannedCredits,
  }) {
    if (currentCredits < 0 || currentCredits > 200) {
      throw ArgumentError('Total SKS saat ini harus antara 0 sampai 200.');
    }
    if (currentGpa < 0.0 || currentGpa > 4.0) {
      throw ArgumentError('IPK saat ini harus antara 0.00 sampai 4.00.');
    }
    if (targetGpa < 0.0 || targetGpa > 4.0) {
      throw ArgumentError('Target IPK harus antara 0.00 sampai 4.00.');
    }
    if (plannedCredits < 1 || plannedCredits > 60) {
      throw ArgumentError('Rencana SKS berikutnya harus antara 1 sampai 60.');
    }

    final totalPointsNeeded = targetGpa * (currentCredits + plannedCredits);
    final currentPoints = currentCredits * currentGpa;
    final requiredGpa = (totalPointsNeeded - currentPoints) / plannedCredits;

    if (requiredGpa <= 0) {
      return const TargetGpaResult(
        requiredGpa: 0.0,
        isAchievable: true,
        alreadyReached: true,
        message: 'Target IPK sudah tercapai dengan capaian saat ini.',
      );
    }
    if (requiredGpa > 4.0) {
      return TargetGpaResult(
        requiredGpa: requiredGpa,
        isAchievable: false,
        alreadyReached: false,
        message:
            'Target belum memungkinkan dalam $plannedCredits SKS (butuh IPS ${requiredGpa.toStringAsFixed(2)} > 4.00).',
      );
    }
    return TargetGpaResult(
      requiredGpa: requiredGpa,
      isAchievable: true,
      alreadyReached: false,
      message:
          'Butuh minimal IPS ${requiredGpa.toStringAsFixed(2)} pada $plannedCredits SKS berikutnya.',
    );
  }
}

abstract class GpaRepository {
  Future<GpaSnapshot> loadSnapshot();
  Future<void> saveSnapshot(GpaSnapshot snapshot);
  Future<void> clearSnapshot();
}

class LocalGpaService implements GpaRepository {
  LocalGpaService({GpaSnapshot? initialSnapshot})
      : _snapshot = initialSnapshot ?? const GpaSnapshot();

  static const int maxCourses = 40;
  GpaSnapshot _snapshot;

  @override
  Future<GpaSnapshot> loadSnapshot() async => _snapshot;

  @override
  Future<void> saveSnapshot(GpaSnapshot snapshot) async {
    final capped = snapshot.courses.length > maxCourses
        ? snapshot.courses.sublist(0, maxCourses)
        : snapshot.courses;
    _snapshot = GpaSnapshot(
      previousCredits: snapshot.previousCredits.clamp(0, 200),
      previousGpa: snapshot.previousGpa.clamp(0.0, 4.0),
      courses: List<GpaCourse>.unmodifiable(capped),
    );
  }

  @override
  Future<void> clearSnapshot() async {
    _snapshot = const GpaSnapshot();
  }
}

class SharedPreferencesGpaService implements GpaRepository {
  SharedPreferencesGpaService({
    String storageKey = defaultStorageKey,
    this.maxCourses = 40,
    Future<SharedPreferences> Function()? preferencesProvider,
  })  : _storageKey = storageKey,
        _preferencesProvider =
            preferencesProvider ?? SharedPreferences.getInstance;

  static const String defaultStorageKey = 'tanya_umrah_gpa_snapshot_v1';
  static final SharedPreferencesGpaService instance =
      SharedPreferencesGpaService();

  final String _storageKey;
  final int maxCourses;
  final Future<SharedPreferences> Function() _preferencesProvider;

  @override
  Future<GpaSnapshot> loadSnapshot() async {
    final prefs = await _preferencesProvider();
    return GpaSnapshot.decode(prefs.getString(_storageKey));
  }

  @override
  Future<void> saveSnapshot(GpaSnapshot snapshot) async {
    final prefs = await _preferencesProvider();
    final capped = snapshot.courses.length > maxCourses
        ? snapshot.courses.sublist(0, maxCourses)
        : snapshot.courses;
    final cleanSnapshot = GpaSnapshot(
      previousCredits: snapshot.previousCredits.clamp(0, 200),
      previousGpa: snapshot.previousGpa.clamp(0.0, 4.0),
      courses: capped,
    );
    final saved = await prefs.setString(
      _storageKey,
      GpaSnapshot.encode(cleanSnapshot),
    );
    if (!saved) {
      throw StateError('Gagal menyimpan draf simulasi IPK.');
    }
  }

  @override
  Future<void> clearSnapshot() async {
    final prefs = await _preferencesProvider();
    final removed = await prefs.remove(_storageKey);
    if (!removed && prefs.containsKey(_storageKey)) {
      throw StateError('Gagal mereset simulasi IPK.');
    }
  }
}
