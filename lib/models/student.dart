class Student {
  final String nim;
  final String nama;
  final String email;
  final String? photoUrl;
  final String? fakultas;
  final String? prodi;
  final int? semester;
  final int? totalSks;
  final double? ipk;
  final List<String> mkLulus;
  final String? status;

  Student({
    required this.nim,
    required this.nama,
    required this.email,
    this.photoUrl,
    this.fakultas,
    this.prodi,
    this.semester,
    this.totalSks,
    this.ipk,
    this.mkLulus = const [],
    this.status,
  });

  static String? _cleanText(dynamic value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  factory Student.fromJson(Map<String, dynamic> json) {
    return Student(
      nim: json['nim']?.toString() ?? '',
      nama: _cleanText(json['nama']) ?? 'Mahasiswa UMRAH',
      email: json['email']?.toString() ?? '',
      photoUrl: _cleanText(json['photo_url']),
      fakultas: _cleanText(json['fakultas']),
      prodi: _cleanText(json['prodi']),
      semester: _parseInt(json['semester']),
      totalSks: _parseInt(json['total_sks']),
      ipk: _parseDouble(json['ipk']),
      mkLulus: json['mk_lulus'] != null
          ? List<String>.from(json['mk_lulus'])
          : const [],
      status: _cleanText(json['status']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nim': nim,
      'nama': nama,
      'email': email,
      'photo_url': photoUrl,
      'fakultas': fakultas,
      'prodi': prodi,
      'semester': semester,
      'total_sks': totalSks,
      'ipk': ipk,
      'mk_lulus': mkLulus,
      'status': status,
    };
  }

  bool get hasAcademicData =>
      fakultas != null ||
      prodi != null ||
      semester != null ||
      totalSks != null ||
      ipk != null ||
      status != null;

  // Calculate progress toward bachelor degree (standard: 144 SKS)
  double get graduationProgress => ((totalSks ?? 0) / 144.0).clamp(0.0, 1.0);
}
