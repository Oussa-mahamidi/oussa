import 'dart:io';
import 'package:archive/archive_io.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/database/database_helper.dart';

class BackupService {
  static Future<String> exportBackupZip() async {
    final db = await DatabaseHelper.instance.database;
    await db.rawQuery('PRAGMA wal_checkpoint(FULL)');

    final appDir = await getApplicationDocumentsDirectory();
    final tempDir = await getTemporaryDirectory();
    final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;
    final zipPath = p.join(tempDir.path, 'daftar_backup_$timestamp.zip');

    final encoder = ZipFileEncoder();
    encoder.create(zipPath);

    final dbFile = File(await DatabaseHelper.instance.getDatabasePath());
    if (await dbFile.exists()) {
      await encoder.addFile(dbFile, DatabaseHelper.dbName);
    }

    for (final folderName in ['attachments', 'profile_media', 'pedagogical_docs']) {
      final dir = Directory(p.join(appDir.path, folderName));
      if (await dir.exists()) {
        await encoder.addDirectory(dir, includeDirName: true);
      }
    }

    encoder.close();
    await Share.shareXFiles([XFile(zipPath)], text: 'نسخة احتياطية - دفتر الأستاذ الإلكتروني');
    return zipPath;
  }

  static Future<bool> restoreBackupZip() async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip'],
    );
    if (picked == null || picked.files.single.path == null) return false;

    final bytes = File(picked.files.single.path!).readAsBytesSync();
    final archive = ZipDecoder().decodeBytes(bytes);

    final hasDb = archive.any((f) => f.name == DatabaseHelper.dbName);
    if (!hasDb) return false;

    await DatabaseHelper.instance.closeAndReset();
    final appDir = await getApplicationDocumentsDirectory();

    for (final file in archive) {
      final outPath = p.join(appDir.path, file.name);
      if (file.isFile) {
        final outFile = File(outPath);
        await outFile.parent.create(recursive: true);
        await outFile.writeAsBytes(file.content as List<int>);
      }
    }

    await DatabaseHelper.instance.database;
    return true;
  }
}
