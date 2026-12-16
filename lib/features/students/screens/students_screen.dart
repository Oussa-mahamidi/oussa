import 'dart:io';
import 'package:excel/excel.dart' as xls;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/theme/app_theme.dart';
import '../../profile/providers/profile_provider.dart';

class StudentsScreen extends ConsumerStatefulWidget {
  const StudentsScreen({super.key});

  @override
  ConsumerState<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends ConsumerState<StudentsScreen> {
  int? _selectedClassId;
  List<Map<String, dynamic>> _students = [];

  Future<void> _loadStudents() async {
    if (_selectedClassId == null) return;
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'students',
      where: 'class_id = ?',
      whereArgs: [_selectedClassId],
      orderBy: 'full_name ASC',
    );
    if (mounted) setState(() => _students = rows);
  }

  Future<void> _importExcel() async {
    if (_selectedClassId == null) return;
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
    );
    if (picked == null || picked.files.single.path == null) return;

    final bytes = File(picked.files.single.path!).readAsBytesSync();
    final excel = xls.Excel.decodeBytes(bytes);
    final db = await DatabaseHelper.instance.database;

    int imported = 0;
    for (final table in excel.tables.keys) {
      final sheet = excel.tables[table];
      if (sheet == null) continue;
      for (int r = 1; r < sheet.maxRows; r++) {
        final cellVal = sheet.rows[r].isNotEmpty ? sheet.rows[r][0]?.value?.toString().trim() : null;
        if (cellVal != null && cellVal.isNotEmpty) {
          await db.insert('students', {
            'class_id': _selectedClassId,
            'full_name': cellVal,
            'created_at': DateTime.now().toIso8601String(),
          });
          imported++;
        }
      }
      break;
    }

    await _loadStudents();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم استيراد $imported تلميذ بنجاح')),
      );
    }
  }

  Future<void> _addManualStudent() async {
    if (_selectedClassId == null) return;
    final ctrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة تلميذ'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'الاسم واللقب'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              if (ctrl.text.trim().isEmpty) return;
              final db = await DatabaseHelper.instance.database;
              await db.insert('students', {
                'class_id': _selectedClassId,
                'full_name': ctrl.text.trim(),
                'created_at': DateTime.now().toIso8601String(),
              });
              if (ctx.mounted) Navigator.pop(ctx);
              await _loadStudents();
            },
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final classes = ref.watch(profileProvider).classes;
    if (_selectedClassId == null && classes.isNotEmpty) {
      _selectedClassId = classes.first.id;
      Future.microtask(_loadStudents);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة التلاميذ والأقسام'),
        actions: [
          IconButton(
            tooltip: 'استيراد من Excel (.xlsx)',
            icon: const Icon(Icons.table_view_outlined, color: AppColors.goldBright),
            onPressed: _importExcel,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addManualStudent,
        child: const Icon(Icons.person_add),
      ),
      body: classes.isEmpty
          ? const Center(child: Text('أضف قسماً من الملف الشخصي أولاً.'))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: DropdownButtonFormField<int>(
                    value: _selectedClassId,
                    decoration: const InputDecoration(labelText: 'اختر القسم'),
                    items: classes
                        .map((c) => DropdownMenuItem(value: c.id, child: Text('${c.name} (${c.levelName})')))
                        .toList(),
                    onChanged: (v) {
                      setState(() => _selectedClassId = v);
                      _loadStudents();
                    },
                  ),
                ),
                Expanded(
                  child: _students.isEmpty
                      ? const Center(child: Text('لا يوجد تلاميذ مسجلون في هذا القسم. يمكنك استيراد Excel.'))
                      : ListView.builder(
                          itemCount: _students.length,
                          itemBuilder: (ctx, i) {
                            final st = _students[i];
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: AppColors.navyPrimary,
                                child: Text('${i + 1}', style: const TextStyle(color: AppColors.goldBright)),
                              ),
                              title: Text(st['full_name'] as String),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                                onPressed: () async {
                                  final db = await DatabaseHelper.instance.database;
                                  await db.delete('students', where: 'id = ?', whereArgs: [st['id']]);
                                  await _loadStudents();
                                },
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
