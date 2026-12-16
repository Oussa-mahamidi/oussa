import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/theme/app_theme.dart';
import '../../profile/providers/profile_provider.dart';

class AssessmentScreen extends ConsumerStatefulWidget {
  const AssessmentScreen({super.key});

  @override
  ConsumerState<AssessmentScreen> createState() => _AssessmentScreenState();
}

class _AssessmentScreenState extends ConsumerState<AssessmentScreen> {
  int? _selectedClassId;
  int _selectedTerm = 1;
  List<Map<String, dynamic>> _students = [];
  List<Map<String, dynamic>> _criteria = [];
  Map<String, double> _scores = {};

  Future<void> _loadData() async {
    if (_selectedClassId == null) return;
    final db = await DatabaseHelper.instance.database;
    final students = await db.query('students', where: 'class_id = ?', whereArgs: [_selectedClassId]);
    final criteria = await db.query('assessment_criteria');
    final scoresRows = await db.query('student_assessments', where: 'term = ?', whereArgs: [_selectedTerm]);

    final map = <String, double>{};
    for (final r in scoresRows) {
      map['${r['student_id']}_${r['criteria_id']}'] = (r['score'] as num).toDouble();
    }

    if (mounted) {
      setState(() {
        _students = students;
        _criteria = criteria;
        _scores = map;
      });
    }
  }

  Future<void> _updateScore(int studentId, int criteriaId, double score) async {
    final db = await DatabaseHelper.instance.database;
    await db.rawInsert('''
      INSERT INTO student_assessments (student_id, criteria_id, term, score, updated_at)
      VALUES (?, ?, ?, ?, ?)
      ON CONFLICT(student_id, criteria_id, term)
      DO UPDATE SET score = excluded.score, updated_at = excluded.updated_at
    ''', [studentId, criteriaId, _selectedTerm, score, DateTime.now().toIso8601String()]);
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final classes = ref.watch(profileProvider).classes;
    if (_selectedClassId == null && classes.isNotEmpty) {
      _selectedClassId = classes.first.id;
      Future.microtask(_loadData);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('التقويم المستمر')),
      body: classes.isEmpty
          ? const Center(child: Text('أضف أقساماً وتلاميذ أولاً.'))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          value: _selectedClassId,
                          decoration: const InputDecoration(labelText: 'القسم'),
                          items: classes.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
                          onChanged: (v) {
                            setState(() => _selectedClassId = v);
                            _loadData();
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          value: _selectedTerm,
                          decoration: const InputDecoration(labelText: 'الفصل'),
                          items: const [
                            DropdownMenuItem(value: 1, child: Text('الفصل الأول')),
                            DropdownMenuItem(value: 2, child: Text('الفصل الثاني')),
                            DropdownMenuItem(value: 3, child: Text('الفصل الثالث')),
                          ],
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => _selectedTerm = v);
                              _loadData();
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _students.isEmpty
                      ? const Center(child: Text('لا يوجد تلاميذ في هذا القسم.'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: _students.length,
                          itemBuilder: (ctx, i) {
                            final st = _students[i];
                            final sid = st['id'] as int;
                            double total = 0;
                            for (final c in _criteria) {
                              total += _scores['${sid}_${c['id']}'] ?? 0;
                            }
                            return Card(
                              child: ExpansionTile(
                                title: Text(st['full_name'] as String,
                                    style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Text('مجموع التقويم: ${total.toStringAsFixed(1)} / 20',
                                    style: const TextStyle(color: AppColors.gold)),
                                children: _criteria.map((c) {
                                  final cid = c['id'] as int;
                                  final maxScore = (c['max_score'] as num).toDouble();
                                  final current = _scores['${sid}_$cid'] ?? 0.0;
                                  return ListTile(
                                    title: Text('${c['name']} (من $maxScore)'),
                                    subtitle: Slider(
                                      value: current.clamp(0, maxScore),
                                      min: 0,
                                      max: maxScore,
                                      divisions: (maxScore * 2).toInt(),
                                      label: current.toStringAsFixed(1),
                                      onChanged: (val) => _updateScore(sid, cid, val),
                                    ),
                                    trailing: Text(current.toStringAsFixed(1)),
                                  );
                                }).toList(),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
