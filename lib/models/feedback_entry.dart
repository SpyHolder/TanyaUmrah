import 'dart:convert';

enum FeedbackCategory {
  jawabanAi('Jawaban AI'),
  bug('Laporan Bug'),
  saran('Saran Fitur'),
  lainnya('Lainnya');

  const FeedbackCategory(this.label);
  final String label;

  static FeedbackCategory fromName(String? value) {
    return FeedbackCategory.values.firstWhere(
      (category) => category.name == value,
      orElse: () => FeedbackCategory.lainnya,
    );
  }
}

class FeedbackEntry {
  const FeedbackEntry({
    required this.id,
    required this.rating,
    required this.category,
    required this.message,
    required this.createdAt,
  });

  final String id;
  final int rating;
  final FeedbackCategory category;
  final String message;
  final DateTime createdAt;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'rating': rating,
      'category': category.name,
      'message': message,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory FeedbackEntry.fromJson(Map<String, dynamic> json) {
    return FeedbackEntry(
      id: json['id'] as String? ?? '',
      rating: (json['rating'] as num?)?.toInt() ?? 0,
      category: FeedbackCategory.fromName(json['category'] as String?),
      message: json['message'] as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  static String encodeList(List<FeedbackEntry> entries) {
    return jsonEncode(entries.map((entry) => entry.toJson()).toList());
  }

  static List<FeedbackEntry> decodeList(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final entries = <FeedbackEntry>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          final entry = FeedbackEntry.fromJson(item);
          if (entry.id.isNotEmpty &&
              entry.rating >= 1 &&
              entry.rating <= 5 &&
              entry.message.trim().isNotEmpty) {
            entries.add(entry);
          }
        }
      }
      return entries;
    } on FormatException {
      return const [];
    }
  }
}
