import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../profile/providers/profile_provider.dart';
import '../../sessions/providers/sessions_provider.dart';
import '../services/pdf_generator_service.dart';

class PdfExportScreen extends ConsumerStatefulWidget {
  const PdfExportScreen({super.key});

  @override
  ConsumerState<PdfExportScreen> createState() => _PdfExportScreenState();
}

class _PdfExportScreenState extends ConsumerState<PdfExportScreen> {
  int? _selectedClassId;
  bool _includeNotes = true;
  bool _includeImages = true;
  bool _includeStats = true;
  bool _isGenerating = false;

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileProvider);
    final sessions = ref.watch(sessionsProvider).valueOrNull ?? [];

    final filtered = _selectedClassId == null
        ? sessions
        : sessions.where((s) => s.classId == _selectedClassId).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('استخراج دفتر الأستاذ PDF')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<int?>(
            value: _selectedClassId,
            decoration: const InputDecoration(labelText: 'تصفية حسب القسم'),
            items: [
              const DropdownMenuItem(value: null, child: Text('جميع الأقسام')),
              ...profileState.classes.map(
                (c) => DropdownMenuItem(value: c.id, child: Text(c.name)),
              ),
            ],
            onChanged: (v) => setState(() => _selectedClassId = v),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            title: const Text('تضمين إحصائيات الحضور والغياب'),
            value: _includeStats,
            onChanged: (v) => setState(() => _includeStats = v),
          ),
          SwitchListTile(
            title: const Text('تضمين ملاحظات الأستاذ'),
            value: _includeNotes,
            onChanged: (v) => setState(() => _includeNotes = v),
          ),
          SwitchListTile(
            title: const Text('تضمين الصور المرفقة'),
            value: _includeImages,
            onChanged: (v) => setState(() => _includeImages = v),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.summarize_outlined),
              title: Text('عدد الحصص المشمولة: ${filtered.length}'),
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _isGenerating || filtered.isEmpty
                ? null
                : () async {
                    setState(() => _isGenerating = true);
                    await PdfGeneratorService.exportAndPreview(
                      profile: profileState.profile,
                      sessions: filtered,
                      includeNotes: _includeNotes,
                      includeImages: _includeImages,
                      includeStats: _includeStats,
                    );
                    if (mounted) setState(() => _isGenerating = false);
                  },
            icon: const Icon(Icons.picture_as_pdf),
            label: Text(_isGenerating ? 'جاري التوليد...' : 'توليد ومعاينة / طباعة PDF'),
          ),
        ],
      ),
    );
  }
}
