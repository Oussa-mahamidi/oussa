import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/duration_utils.dart';
import '../../pdf_export/services/pdf_generator_service.dart';
import '../../profile/providers/profile_provider.dart';
import '../models/session_model.dart';
import '../providers/sessions_provider.dart';
import 'session_form_screen.dart';

class SessionDetailScreen extends ConsumerWidget {
  final SessionModel session;
  const SessionDetailScreen({super.key, required this.session});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).profile;

    return Scaffold(
      appBar: AppBar(
        title: Text(session.knowledgeResource),
        actions: [
          IconButton(
            tooltip: 'طباعة الحصة PDF',
            icon: const Icon(Icons.print_outlined),
            onPressed: () async {
              await PdfGeneratorService.exportAndPreview(
                profile: profile,
                sessions: [session],
                includeNotes: true,
                includeImages: true,
                includeStats: true,
                title: 'بطاقة حصة يومية - ${session.sessionDate}',
              );
            },
          ),
          IconButton(
            tooltip: 'تعديل الحصة',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => SessionFormScreen(existingSession: session),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'حذف الحصة',
            icon: const Icon(Icons.delete_outline, color: AppColors.goldBright),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('تأكيد الحذف'),
                  content: const Text('هل أنت متأكد من حذف هذه الحصة نهائياً؟'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
                    ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف')),
                  ],
                ),
              );
              if (confirm == true && session.id != null) {
                await ref.read(sessionsProvider.notifier).deleteSession(session.id!);
                if (context.mounted) Navigator.pop(context);
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              title: Text('${session.className ?? ''} • ${session.subjectName}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(
                '${session.sessionDate} | ${session.startTime} - ${session.endTime} (${DurationUtils.formatArabicDuration(session.durationMinutes)})
المقطع: ${session.learningUnit}',
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('حضور: ${session.presentCount}', style: const TextStyle(color: AppColors.success)),
                  Text('غياب: ${session.absentCount}', style: const TextStyle(color: AppColors.danger)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          _DetailBlock('النشاط', session.activityText),
          _DetailBlock('الحوصلة', session.summaryText),
          _DetailBlock('المثال', session.exampleText),
          _DetailBlock('التطبيق', session.applicationText),
          _DetailBlock('ملاحظات الأستاذ', session.teacherNotes),
          if (session.attachments.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('الصور المرفقة:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: session.attachments.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemBuilder: (ctx, i) {
                final file = File(session.attachments[i].filePath);
                if (!file.existsSync()) return const SizedBox.shrink();
                return ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(file, fit: BoxFit.cover),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailBlock extends StatelessWidget {
  final String title;
  final String text;
  const _DetailBlock(this.title, this.text);

  @override
  Widget build(BuildContext context) {
    if (text.trim().isEmpty) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.gold)),
            const SizedBox(height: 6),
            Text(text),
          ],
        ),
      ),
    );
  }
}
