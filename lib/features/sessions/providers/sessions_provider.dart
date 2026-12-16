import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_helper.dart';
import '../models/session_model.dart';

class SessionsNotifier extends StateNotifier<AsyncValue<List<SessionModel>>> {
  SessionsNotifier() : super(const AsyncValue.loading()) {
    loadSessions();
  }

  Future<void> loadSessions({
    int? classId,
    String? date,
    String? unitQuery,
    String? resourceQuery,
  }) async {
    state = const AsyncValue.loading();
    try {
      final db = await DatabaseHelper.instance.database;
      final whereParts = <String>[];
      final args = <dynamic>[];

      if (classId != null) {
        whereParts.add('s.class_id = ?');
        args.add(classId);
      }
      if (date != null && date.isNotEmpty) {
        whereParts.add('s.session_date = ?');
        args.add(date);
      }
      if (unitQuery != null && unitQuery.trim().isNotEmpty) {
        whereParts.add('s.learning_unit LIKE ?');
        args.add('%${unitQuery.trim()}%');
      }
      if (resourceQuery != null && resourceQuery.trim().isNotEmpty) {
        whereParts.add('s.knowledge_resource LIKE ?');
        args.add('%${resourceQuery.trim()}%');
      }

      final whereSql = whereParts.isEmpty ? '' : 'WHERE ${whereParts.join(' AND ')}';
      final rows = await db.rawQuery('''
        SELECT s.*, c.name AS class_name
        FROM sessions s
        LEFT JOIN classes c ON s.class_id = c.id
        $whereSql
        ORDER BY s.session_date DESC, s.start_time DESC
      ''', args);

      final result = <SessionModel>[];
      for (final row in rows) {
        final sid = row['id'] as int;
        final attRows = await db.query(
          'session_attachments',
          where: 'session_id = ?',
          whereArgs: [sid],
          orderBy: 'sort_order ASC',
        );
        result.add(SessionModel.fromMap(
          row,
          attachments: attRows.map(SessionAttachment.fromMap).toList(),
        ));
      }
      state = AsyncValue.data(result);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<int> saveSession(SessionModel session, List<String> imagePaths) async {
    final db = await DatabaseHelper.instance.database;
    int sessionId = session.id ?? 0;

    await db.transaction((txn) async {
      if (session.id == null) {
        sessionId = await txn.insert('sessions', session.toMap());
      } else {
        sessionId = session.id!;
        await txn.update(
          'sessions',
          session.toMap(),
          where: 'id = ?',
          whereArgs: [sessionId],
        );
        await txn.delete('session_attachments', where: 'session_id = ?', whereArgs: [sessionId]);
      }

      for (int i = 0; i < imagePaths.length; i++) {
        await txn.insert('session_attachments', {
          'session_id': sessionId,
          'file_path': imagePaths[i],
          'caption': '',
          'sort_order': i,
          'created_at': DateTime.now().toIso8601String(),
        });
      }
    });

    await DatabaseHelper.instance.clearDraft();
    await loadSessions();
    return sessionId;
  }

  Future<void> deleteSession(int id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('sessions', where: 'id = ?', whereArgs: [id]);
    await loadSessions();
  }
}

final sessionsProvider = StateNotifierProvider<SessionsNotifier, AsyncValue<List<SessionModel>>>(
  (ref) => SessionsNotifier(),
);
