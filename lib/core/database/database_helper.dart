import 'dart:convert';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  DatabaseHelper._internal();
  static final DatabaseHelper instance = DatabaseHelper._internal();

  static const String dbName = 'daftar_al_ostadh.db';
  static const int dbVersion = 1;

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<String> getDatabasePath() async {
    final dir = await getApplicationDocumentsDirectory();
    return join(dir.path, dbName);
  }

  Future<Database> _initDatabase() async {
    final path = await getDatabasePath();
    return openDatabase(
      path,
      version: dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
  }

  Future<void> closeAndReset() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE teacher_profile (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        full_name TEXT NOT NULL,
        school_name TEXT NOT NULL DEFAULT '',
        province_or_inspectorate TEXT NOT NULL DEFAULT '',
        education_stage TEXT NOT NULL DEFAULT 'متوسط',
        subject_name TEXT NOT NULL DEFAULT '',
        academic_year TEXT NOT NULL DEFAULT '2026/2027',
        selected_levels_json TEXT NOT NULL DEFAULT '[]',
        teacher_photo_path TEXT,
        school_logo_path TEXT,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE classes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        level_name TEXT NOT NULL,
        academic_year TEXT NOT NULL,
        student_count_cached INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE curriculum_units (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        level_name TEXT NOT NULL,
        unit_title TEXT NOT NULL,
        resource_title TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        class_id INTEGER NOT NULL,
        subject_name TEXT NOT NULL,
        learning_unit TEXT NOT NULL,
        knowledge_resource TEXT NOT NULL,
        session_date TEXT NOT NULL,
        start_time TEXT NOT NULL,
        end_time TEXT NOT NULL,
        duration_minutes INTEGER NOT NULL DEFAULT 60,
        present_count INTEGER NOT NULL DEFAULT 0,
        absent_count INTEGER NOT NULL DEFAULT 0,
        activity_text TEXT NOT NULL DEFAULT '',
        summary_text TEXT NOT NULL DEFAULT '',
        example_text TEXT NOT NULL DEFAULT '',
        application_text TEXT NOT NULL DEFAULT '',
        teacher_notes TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (class_id) REFERENCES classes(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_sessions_duplicate
      ON sessions (class_id, session_date, start_time, end_time)
    ''');

    await db.execute('''
      CREATE INDEX idx_sessions_search
      ON sessions (session_date, learning_unit, knowledge_resource)
    ''');

    await db.execute('''
      CREATE TABLE session_attachments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id INTEGER NOT NULL,
        file_path TEXT NOT NULL,
        caption TEXT NOT NULL DEFAULT '',
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        FOREIGN KEY (session_id) REFERENCES sessions(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE session_drafts (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        editing_session_id INTEGER,
        payload_json TEXT NOT NULL,
        last_saved_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE pedagogical_documents (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        category TEXT NOT NULL,
        level_name TEXT NOT NULL DEFAULT '',
        file_path TEXT NOT NULL,
        added_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE students (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        class_id INTEGER NOT NULL,
        full_name TEXT NOT NULL,
        birth_date TEXT,
        gender TEXT,
        registration_number TEXT,
        guardian_phone TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (class_id) REFERENCES classes(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE session_attendance (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id INTEGER NOT NULL,
        student_id INTEGER NOT NULL,
        status TEXT NOT NULL DEFAULT 'present',
        is_justified INTEGER NOT NULL DEFAULT 0,
        note TEXT NOT NULL DEFAULT '',
        UNIQUE (session_id, student_id),
        FOREIGN KEY (session_id) REFERENCES sessions(id) ON DELETE CASCADE,
        FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE student_notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        student_id INTEGER NOT NULL,
        session_id INTEGER,
        category TEXT NOT NULL DEFAULT 'سلوك',
        content TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE CASCADE,
        FOREIGN KEY (session_id) REFERENCES sessions(id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE assessment_criteria (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        max_score REAL NOT NULL DEFAULT 20.0,
        weight REAL NOT NULL DEFAULT 1.0,
        academic_year TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE student_assessments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        student_id INTEGER NOT NULL,
        criteria_id INTEGER NOT NULL,
        term INTEGER NOT NULL DEFAULT 1,
        score REAL NOT NULL DEFAULT 0.0,
        updated_at TEXT NOT NULL,
        UNIQUE (student_id, criteria_id, term),
        FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE CASCADE,
        FOREIGN KEY (criteria_id) REFERENCES assessment_criteria(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await db.insert('assessment_criteria', {
      'name': 'المشاركة والانضباط',
      'max_score': 5.0,
      'weight': 1.0,
      'academic_year': '2026/2027',
    });
    await db.insert('assessment_criteria', {
      'name': 'إنجاز الواجبات والكراس',
      'max_score': 5.0,
      'weight': 1.0,
      'academic_year': '2026/2027',
    });
    await db.insert('assessment_criteria', {
      'name': 'الأعمال التطبيقية',
      'max_score': 10.0,
      'weight': 1.0,
      'academic_year': '2026/2027',
    });
  }

  Future<Map<String, dynamic>?> findOverlappingSession({
    required int classId,
    required String sessionDate,
    required String startTime,
    required String endTime,
    int? excludeSessionId,
  }) async {
    final db = await database;
    final whereClause = excludeSessionId != null
        ? 'class_id = ? AND session_date = ? AND id != ? AND (start_time < ? AND end_time > ?)'
        : 'class_id = ? AND session_date = ? AND (start_time < ? AND end_time > ?)';
    final args = excludeSessionId != null
        ? [classId, sessionDate, excludeSessionId, endTime, startTime]
        : [classId, sessionDate, endTime, startTime];

    final rows = await db.query(
      'sessions',
      where: whereClause,
      whereArgs: args,
      limit: 1,
    );
    return rows.isNotEmpty ? rows.first : null;
  }

  Future<void> saveDraft(Map<String, dynamic> payload, {int? editingSessionId}) async {
    final db = await database;
    await db.insert(
      'session_drafts',
      {
        'id': 1,
        'editing_session_id': editingSessionId,
        'payload_json': jsonEncode(payload),
        'last_saved_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, dynamic>?> getDraft() async {
    final db = await database;
    final rows = await db.query('session_drafts', where: 'id = 1');
    if (rows.isEmpty) return null;
    final row = rows.first;
    return {
      'editing_session_id': row['editing_session_id'],
      'payload': jsonDecode(row['payload_json'] as String) as Map<String, dynamic>,
      'last_saved_at': row['last_saved_at'],
    };
  }

  Future<void> clearDraft() async {
    final db = await database;
    await db.delete('session_drafts', where: 'id = 1');
  }
}
