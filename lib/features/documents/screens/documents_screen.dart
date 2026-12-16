import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/theme/app_theme.dart';

class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({super.key});

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  List<Map<String, dynamic>> _docs = [];

  @override
  void initState() {
    super.initState();
    _loadDocs();
  }

  Future<void> _loadDocs() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query('pedagogical_documents', orderBy: 'added_at DESC');
    if (mounted) setState(() => _docs = rows);
  }

  Future<void> _importPdf() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (res == null || res.files.single.path == null) return;
    final src = File(res.files.single.path!);
    final appDir = await getApplicationDocumentsDirectory();
    final docsDir = Directory(p.join(appDir.path, 'pedagogical_docs'));
    if (!await docsDir.exists()) await docsDir.create(recursive: true);

    final destPath = p.join(docsDir.path, '${DateTime.now().millisecondsSinceEpoch}_${res.files.single.name}');
    await src.copy(destPath);

    final db = await DatabaseHelper.instance.database;
    await db.insert('pedagogical_documents', {
      'title': res.files.single.name,
      'category': 'وثيقة بيداغوجية',
      'level_name': '',
      'file_path': destPath,
      'added_at': DateTime.now().toIso8601String(),
    });
    await _loadDocs();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الوثائق البيداغوجية (PDF)')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _importPdf,
        icon: const Icon(Icons.upload_file),
        label: const Text('استيراد PDF'),
      ),
      body: _docs.isEmpty
          ? const Center(child: Text('لا توجد وثائق مستوردة بعد (التدرج السنوي، المنهاج، المذكرات...).'))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _docs.length,
              itemBuilder: (ctx, i) {
                final d = _docs[i];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.picture_as_pdf, color: AppColors.gold, size: 32),
                    title: Text(d['title'] as String),
                    subtitle: Text(d['category'] as String),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.share),
                          onPressed: () => Share.shareXFiles([XFile(d['file_path'] as String)]),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                          onPressed: () async {
                            final db = await DatabaseHelper.instance.database;
                            await db.delete('pedagogical_documents', where: 'id = ?', whereArgs: [d['id']]);
                            await _loadDocs();
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
