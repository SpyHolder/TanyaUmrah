import 'dart:convert';

enum NoteCategory {
  tugas('Tugas'),
  kuliah('Kuliah'),
  krs('KRS'),
  lainnya('Lainnya');

  const NoteCategory(this.label);
  final String label;

  static NoteCategory fromName(String? value) {
    return NoteCategory.values.firstWhere(
      (category) => category.name == value,
      orElse: () => NoteCategory.lainnya,
    );
  }
}

class AcademicNote {
  const AcademicNote({
    required this.id,
    required this.title,
    required this.content,
    required this.category,
    required this.updatedAt,
    this.isPinned = false,
  });

  final String id;
  final String title;
  final String content;
  final NoteCategory category;
  final DateTime updatedAt;
  final bool isPinned;

  AcademicNote copyWith({
    String? id,
    String? title,
    String? content,
    NoteCategory? category,
    DateTime? updatedAt,
    bool? isPinned,
  }) {
    return AcademicNote(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      category: category ?? this.category,
      updatedAt: updatedAt ?? this.updatedAt,
      isPinned: isPinned ?? this.isPinned,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'content': content,
        'category': category.name,
        'isPinned': isPinned,
        'updatedAt': updatedAt.toIso8601String(),
      };

  static AcademicNote? tryFromJson(Map<String, dynamic> json) {
    final id = (json['id'] as String? ?? '').trim();
    final title = (json['title'] as String? ?? '').trim();
    final content = (json['content'] as String? ?? '').trim();
    if (id.isEmpty || title.isEmpty || content.isEmpty) return null;
    return AcademicNote(
      id: id,
      title: title,
      content: content,
      category: NoteCategory.fromName(json['category'] as String?),
      isPinned: json['isPinned'] as bool? ?? false,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  static String encodeList(List<AcademicNote> notes) =>
      jsonEncode(notes.map((n) => n.toJson()).toList());

  static List<AcademicNote> decodeList(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map<String, dynamic>)
            if (AcademicNote.tryFromJson(item) case final note?) note,
      ];
    } on FormatException {
      return const [];
    }
  }
}
