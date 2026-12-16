import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import '../../../core/database/database_helper.dart';
import '../models/school_class.dart';
import '../models/teacher_profile.dart';

class ProfileState {
  final TeacherProfile? profile;
  final List<SchoolClass> classes;
  final bool isLoading;

  const ProfileState({
    this.profile,
    this.classes = const [],
    this.isLoading = true,
  });

  ProfileState copyWith({
    TeacherProfile? profile,
    List<SchoolClass>? classes,
    bool? isLoading,
  }) {
    return ProfileState(
      profile: profile ?? this.profile,
      classes: classes ?? this.classes,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class ProfileNotifier extends StateNotifier<ProfileState> {
  ProfileNotifier() : super(const ProfileState()) {
    loadProfile();
  }

  Future<void> loadProfile() async {
    state = state.copyWith(isLoading: true);
    final db = await DatabaseHelper.instance.database;
    final profileRows = await db.query('teacher_profile', where: 'id = 1');
    final classRows = await db.query('classes', orderBy: 'level_name ASC, name ASC');

    state = ProfileState(
      profile: profileRows.isNotEmpty ? TeacherProfile.fromMap(profileRows.first) : null,
      classes: classRows.map(SchoolClass.fromMap).toList(),
      isLoading: false,
    );
  }

  Future<void> saveProfile(TeacherProfile profile) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert(
      'teacher_profile',
      profile.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await loadProfile();
  }

  Future<void> addClass(String name, String levelName, String academicYear) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert('classes', {
      'name': name.trim(),
      'level_name': levelName,
      'academic_year': academicYear,
      'student_count_cached': 0,
      'created_at': DateTime.now().toIso8601String(),
    });
    await loadProfile();
  }

  Future<void> deleteClass(int classId) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('classes', where: 'id = ?', whereArgs: [classId]);
    await loadProfile();
  }
}

final profileProvider = StateNotifierProvider<ProfileNotifier, ProfileState>(
  (ref) => ProfileNotifier(),
);
