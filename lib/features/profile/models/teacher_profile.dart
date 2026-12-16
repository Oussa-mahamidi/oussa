import 'dart:convert';

class TeacherProfile {
  final int id;
  final String fullName;
  final String schoolName;
  final String provinceOrInspectorate;
  final String educationStage;
  final String subjectName;
  final String academicYear;
  final List<String> selectedLevels;
  final String? teacherPhotoPath;
  final String? schoolLogoPath;
  final String updatedAt;

  const TeacherProfile({
    this.id = 1,
    required this.fullName,
    this.schoolName = '',
    this.provinceOrInspectorate = '',
    this.educationStage = 'متوسط',
    required this.subjectName,
    this.academicYear = '2026/2027',
    this.selectedLevels = const [],
    this.teacherPhotoPath,
    this.schoolLogoPath,
    required this.updatedAt,
  });

  factory TeacherProfile.fromMap(Map<String, dynamic> map) {
    final rawLevels = map['selected_levels_json'] as String? ?? '[]';
    final decoded = jsonDecode(rawLevels) as List<dynamic>;
    return TeacherProfile(
      id: map['id'] as int? ?? 1,
      fullName: map['full_name'] as String? ?? '',
      schoolName: map['school_name'] as String? ?? '',
      provinceOrInspectorate: map['province_or_inspectorate'] as String? ?? '',
      educationStage: map['education_stage'] as String? ?? 'متوسط',
      subjectName: map['subject_name'] as String? ?? '',
      academicYear: map['academic_year'] as String? ?? '2026/2027',
      selectedLevels: decoded.map((e) => e.toString()).toList(),
      teacherPhotoPath: map['teacher_photo_path'] as String?,
      schoolLogoPath: map['school_logo_path'] as String?,
      updatedAt: map['updated_at'] as String? ?? DateTime.now().toIso8601String(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': 1,
      'full_name': fullName,
      'school_name': schoolName,
      'province_or_inspectorate': provinceOrInspectorate,
      'education_stage': educationStage,
      'subject_name': subjectName,
      'academic_year': academicYear,
      'selected_levels_json': jsonEncode(selectedLevels),
      'teacher_photo_path': teacherPhotoPath,
      'school_logo_path': schoolLogoPath,
      'updated_at': updatedAt,
    };
  }
}
