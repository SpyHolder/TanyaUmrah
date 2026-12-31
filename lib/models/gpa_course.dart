import 'dart:convert';

enum GradeScale {
  a('A', 4.0),
  aMinus('A-', 3.7),
  bPlus('B+', 3.3),
  b('B', 3.0),
  bMinus('B-', 2.7),
  cPlus('C+', 2.3),
  c('C', 2.0),
  d('D', 1.0),
  e('E', 0.0);

  const GradeScale(this.label, this.points);
  final String label;
  final double points;

  static GradeScale? tryFromName(String? value) {
    for (final grade in GradeScale.values) {
      if (grade.name == value) return grade;
    }
    return null;
  }
}

class GpaCourse {
  const GpaCourse({
    required this.id,
    required this.name,
    required this.credits,
    required this.grade,
  });

  final String id;
  final String name;
  final int credits;
  final GradeScale grade;

  double get qualityPoints => credits * grade.points;

  GpaCourse copyWith({
    String? id,
    String? name,
    int? credits,
    GradeScale? grade,
  }) {
    return GpaCourse(
      id: id ?? this.id,
      name: name ?? this.name,
      credits: credits ?? this.credits,
      grade: grade ?? this.grade,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'credits': credits,
      'grade': grade.name,
    };
  }

  static GpaCourse? tryFromJson(Map<String, dynamic> json) {
    final id = (json['id'] as String? ?? '').trim();
    final name = (json['name'] as String? ?? '').trim();
    final credits = (json['credits'] as num?)?.toInt() ?? 0;
    final grade = GradeScale.tryFromName(json['grade'] as String?);
    if (id.isEmpty || name.isEmpty || credits < 1 || credits > 6 || grade == null) {
      return null;
    }
    return GpaCourse(id: id, name: name, credits: credits, grade: grade);
  }

  static String encodeList(List<GpaCourse> courses) {
    return jsonEncode(courses.map((course) => course.toJson()).toList());
  }

  static List<GpaCourse> decodeList(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final result = <GpaCourse>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          final course = GpaCourse.tryFromJson(item);
          if (course != null) result.add(course);
        }
      }
      return result;
    } on FormatException {
      return const [];
    }
  }
}

class GpaSnapshot {
  const GpaSnapshot({
    this.previousCredits = 0,
    this.previousGpa = 0.0,
    this.courses = const [],
  });

  final int previousCredits;
  final double previousGpa;
  final List<GpaCourse> courses;

  Map<String, dynamic> toJson() {
    return {
      'previousCredits': previousCredits,
      'previousGpa': previousGpa,
      'courses': courses.map((course) => course.toJson()).toList(),
    };
  }

  static String encode(GpaSnapshot snapshot) => jsonEncode(snapshot.toJson());

  static GpaSnapshot decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const GpaSnapshot();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return const GpaSnapshot();
      final rawCredits = (decoded['previousCredits'] as num?)?.toInt() ?? 0;
      final rawGpa = (decoded['previousGpa'] as num?)?.toDouble() ?? 0.0;
      final rawCourses = decoded['courses'];
      final courses = <GpaCourse>[];
      if (rawCourses is List) {
        for (final item in rawCourses) {
          if (item is Map<String, dynamic>) {
            final parsed = GpaCourse.tryFromJson(item);
            if (parsed != null) courses.add(parsed);
          }
        }
      }
      return GpaSnapshot(
        previousCredits: rawCredits.clamp(0, 200),
        previousGpa: rawGpa.clamp(0.0, 4.0),
        courses: courses,
      );
    } on FormatException {
      return const GpaSnapshot();
    }
  }
}

class GpaSummary {
  const GpaSummary({
    required this.semesterCredits,
    required this.semesterGpa,
    required this.cumulativeCredits,
    required this.cumulativeGpa,
  });

  final int semesterCredits;
  final double semesterGpa;
  final int cumulativeCredits;
  final double cumulativeGpa;
}

class TargetGpaResult {
  const TargetGpaResult({
    required this.requiredGpa,
    required this.isAchievable,
    required this.alreadyReached,
    required this.message,
  });

  final double requiredGpa;
  final bool isAchievable;
  final bool alreadyReached;
  final String message;
}
