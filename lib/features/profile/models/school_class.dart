class SchoolClass {
  final int? id;
  final String name;
  final String levelName;
  final String academicYear;
  final int studentCountCached;
  final String createdAt;

  const SchoolClass({
    this.id,
    required this.name,
    required this.levelName,
    required this.academicYear,
    this.studentCountCached = 0,
    required this.createdAt,
  });

  factory SchoolClass.fromMap(Map<String, dynamic> map) {
    return SchoolClass(
      id: map['id'] as int?,
      name: map['name'] as String,
      levelName: map['level_name'] as String,
      academicYear: map['academic_year'] as String,
      studentCountCached: map['student_count_cached'] as int? ?? 0,
      createdAt: map['created_at'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'level_name': levelName,
      'academic_year': academicYear,
      'student_count_cached': studentCountCached,
      'created_at': createdAt,
    };
  }
}
