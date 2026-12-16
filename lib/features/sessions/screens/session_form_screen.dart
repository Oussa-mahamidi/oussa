import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/duration_utils.dart';
import '../../profile/providers/profile_provider.dart';
import '../models/session_model.dart';
import '../providers/sessions_provider.dart';

class SessionFormScreen extends ConsumerStatefulWidget {
  final SessionModel? existingSession;
  final Map<String, dynamic>? draftPayload;

  const SessionFormScreen({
    super.key,
    this.existingSession,
    this.draftPayload,
  });

  @override
  ConsumerState<SessionFormScreen> createState() => _SessionFormScreenState();
}

class _SessionFormScreenState extends ConsumerState<SessionFormScreen>
    with WidgetsBindingObserver {
  final _formKey = GlobalKey<FormState>();
  final _subjectCtrl = TextEditingController();
  final _unitCtrl = TextEditingController();
  final _resourceCtrl = TextEditingController();
  final _activityCtrl = TextEditingController();
  final _summaryCtrl = TextEditingController();
  final _exampleCtrl = TextEditingController();
  final _applicationCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  int? _selectedClassId;
  late DateTime _sessionDate;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;
  int _presentCount = 28;
  int _absentCount = 0;
  List<String> _imagePaths = [];
  Timer? _autoSaveTimer;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    final now = DateTime.now();
    if (widget.existingSession != null) {
      final s = widget.existingSession!;
      _selectedClassId = s.classId;
      _subjectCtrl.text = s.subjectName;
      _unitCtrl.text = s.learningUnit;
      _resourceCtrl.text = s.knowledgeResource;
      _sessionDate = DateTime.tryParse(s.sessionDate) ?? now;
      _startTime = DurationUtils.parseTimeOfDay(s.startTime);
      _endTime = DurationUtils.parseTimeOfDay(s.endTime);
      _presentCount = s.presentCount;
      _absentCount = s.absentCount;
      _activityCtrl.text = s.activityText;
      _summaryCtrl.text = s.summaryText;
      _exampleCtrl.text = s.exampleText;
      _applicationCtrl.text = s.applicationText;
      _notesCtrl.text = s.teacherNotes;
      _imagePaths = s.attachments.map((e) => e.filePath).toList();
    } else if (widget.draftPayload != null) {
      final d = widget.draftPayload!;
      _selectedClassId = d['class_id'] as int?;
      _subjectCtrl.text = d['subject_name'] as String? ?? '';
      _unitCtrl.text = d['learning_unit'] as String? ?? '';
      _resourceCtrl.text = d['knowledge_resource'] as String? ?? '';
      _sessionDate = DateTime.tryParse(d['session_date'] as String? ?? '') ?? now;
      _startTime = DurationUtils.parseTimeOfDay(d['start_time'] as String? ?? '08:00');
      _endTime = DurationUtils.parseTimeOfDay(d['end_time'] as String? ?? '09:00');
      _presentCount = d['present_count'] as int? ?? 0;
      _absentCount = d['absent_count'] as int? ?? 0;
      _activityCtrl.text = d['activity_text'] as String? ?? '';
      _summaryCtrl.text = d['summary_text'] as String? ?? '';
      _exampleCtrl.text = d['example_text'] as String? ?? '';
      _applicationCtrl.text = d['application_text'] as String? ?? '';
      _notesCtrl.text = d['teacher_notes'] as String? ?? '';
      _imagePaths = (d['images'] as List<dynamic>? ?? []).map((e) => e.toString()).toList();
    } else {
      _sessionDate = now;
      _startTime = TimeOfDay(hour: now.hour, minute: now.minute);
      _endTime = TimeOfDay(hour: (now.hour + 1) % 24, minute: now.minute);
    }

    _scheduleAutoSave();
  }

  @override
  void dispose() {
    _autoSaveTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _subjectCtrl.dispose();
    _unitCtrl.dispose();
    _resourceCtrl.dispose();
    _activityCtrl.dispose();
    _summaryCtrl.dispose();
    _exampleCtrl.dispose();
    _applicationCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      _saveDraftNow();
    }
  }

  void _scheduleAutoSave() {
    _autoSaveTimer?.cancel();
    _autoSaveTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _saveDraftNow();
    });
  }

  Future<void> _saveDraftNow() async {
    if (_isSaving) return;
    await DatabaseHelper.instance.saveDraft({
      'class_id': _selectedClassId,
      'subject_name': _subjectCtrl.text,
      'learning_unit': _unitCtrl.text,
      'knowledge_resource': _resourceCtrl.text,
      'session_date': DateFormat('yyyy-MM-dd').format(_sessionDate),
      'start_time': DurationUtils.formatTimeOfDay(_startTime),
      'end_time': DurationUtils.formatTimeOfDay(_endTime),
      'present_count': _presentCount,
      'absent_count': _absentCount,
      'activity_text': _activityCtrl.text,
      'summary_text': _summaryCtrl.text,
      'example_text': _exampleCtrl.text,
      'application_text': _applicationCtrl.text,
      'teacher_notes': _notesCtrl.text,
      'images': _imagePaths,
    }, editingSessionId: widget.existingSession?.id);
  }

  Future<void> _pickImages(bool fromCamera) async {
    final picker = ImagePicker();
    final appDir = await getApplicationDocumentsDirectory();
    final attachDir = Directory(p.join(appDir.path, 'attachments'));
    if (!await attachDir.exists()) {
      await attachDir.create(recursive: true);
    }

    if (fromCamera) {
      final photo = await picker.pickImage(source: ImageSource.camera, imageQuality: 85);
      if (photo != null) {
        final dest = p.join(attachDir.path, 'img_${DateTime.now().millisecondsSinceEpoch}${p.extension(photo.path)}');
        await File(photo.path).copy(dest);
        setState(() => _imagePaths.add(dest));
      }
    } else {
      final photos = await picker.pickMultiImage(imageQuality: 85);
      for (final photo in photos) {
        final dest = p.join(attachDir.path, 'img_${DateTime.now().millisecondsSinceEpoch}_${_imagePaths.length}${p.extension(photo.path)}');
        await File(photo.path).copy(dest);
        _imagePaths.add(dest);
      }
      if (photos.isNotEmpty) setState(() {});
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedClassId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى اختيار القسم أولاً')),
      );
      return;
    }

    final dateStr = DateFormat('yyyy-MM-dd').format(_sessionDate);
    final startStr = DurationUtils.formatTimeOfDay(_startTime);
    final endStr = DurationUtils.formatTimeOfDay(_endTime);
    final duration = DurationUtils.calculateMinutes(_startTime, _endTime);

    final overlap = await DatabaseHelper.instance.findOverlappingSession(
      classId: _selectedClassId!,
      sessionDate: dateStr,
      startTime: startStr,
      endTime: endStr,
      excludeSessionId: widget.existingSession?.id,
    );

    if (overlap != null && mounted) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('تنبيه: تداخل في التوقيت'),
          content: Text(
            'توجد حصة مسجلة مسبقاً لنفس القسم بتاريخ $dateStr من ${overlap['start_time']} إلى ${overlap['end_time']}. هل تريد الحفظ رغم ذلك؟',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('تعديل التوقيت'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حفظ على أي حال'),
            ),
          ],
        ),
      );
      if (proceed != true) return;
    }

    setState(() => _isSaving = true);
    final nowIso = DateTime.now().toIso8601String();
    final session = SessionModel(
      id: widget.existingSession?.id,
      classId: _selectedClassId!,
      subjectName: _subjectCtrl.text.trim(),
      learningUnit: _unitCtrl.text.trim(),
      knowledgeResource: _resourceCtrl.text.trim(),
      sessionDate: dateStr,
      startTime: startStr,
      endTime: endStr,
      durationMinutes: duration,
      presentCount: _presentCount,
      absentCount: _absentCount,
      activityText: _activityCtrl.text.trim(),
      summaryText: _summaryCtrl.text.trim(),
      exampleText: _exampleCtrl.text.trim(),
      applicationText: _applicationCtrl.text.trim(),
      teacherNotes: _notesCtrl.text.trim(),
      createdAt: widget.existingSession?.createdAt ?? nowIso,
      updatedAt: nowIso,
    );

    await ref.read(sessionsProvider.notifier).saveSession(session, _imagePaths);
    if (!mounted) return;
    setState(() => _isSaving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم حفظ الحصة بنجاح')),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileProvider);
    if (_subjectCtrl.text.isEmpty && profileState.profile != null) {
      _subjectCtrl.text = profileState.profile!.subjectName;
    }
    if (_selectedClassId == null && profileState.classes.isNotEmpty) {
      _selectedClassId = profileState.classes.first.id;
    }

    final durationMins = DurationUtils.calculateMinutes(_startTime, _endTime);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existingSession == null ? 'حصة جديدة' : 'تعديل الحصة'),
        actions: [
          IconButton(
            tooltip: 'حفظ مسودة',
            icon: const Icon(Icons.save_as_outlined),
            onPressed: () async {
              await _saveDraftNow();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم حفظ المسودة تلقائياً')),
                );
              }
            },
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _SectionCard(
              title: 'معلومات الحصة',
              icon: Icons.info_outline,
              child: Column(
                children: [
                  DropdownButtonFormField<int>(
                    value: _selectedClassId,
                    decoration: const InputDecoration(labelText: 'القسم *'),
                    items: profileState.classes
                        .map((c) => DropdownMenuItem(value: c.id, child: Text('${c.name} (${c.levelName})')))
                        .toList(),
                    onChanged: (v) => setState(() => _selectedClassId = v),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _subjectCtrl,
                    decoration: const InputDecoration(labelText: 'المادة *'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'مطلوب' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _unitCtrl,
                    decoration: const InputDecoration(labelText: 'المقطع التعلمي *'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'مطلوب' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _resourceCtrl,
                    decoration: const InputDecoration(labelText: 'المورد المعرفي *'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'مطلوب' : null,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.calendar_today, size: 18),
                          label: Text(DateFormat('yyyy-MM-dd').format(_sessionDate)),
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: _sessionDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) setState(() => _sessionDate = picked);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.access_time, size: 18),
                          label: Text('البداية: ${DurationUtils.formatTimeOfDay(_startTime)}'),
                          onPressed: () async {
                            final picked = await showTimePicker(context: context, initialTime: _startTime);
                            if (picked != null) setState(() => _startTime = picked);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.access_time_filled, size: 18),
                          label: Text('النهاية: ${DurationUtils.formatTimeOfDay(_endTime)}'),
                          onPressed: () async {
                            final picked = await showTimePicker(context: context, initialTime: _endTime);
                            if (picked != null) setState(() => _endTime = picked);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Chip(
                      avatar: const Icon(Icons.timer_outlined, size: 18),
                      label: Text('المدة المحسوبة: ${DurationUtils.formatArabicDuration(durationMins)}'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _SectionCard(
              title: 'الحضور والغياب',
              icon: Icons.people_outline,
              child: Row(
                children: [
                  Expanded(
                    child: _CounterBox(
                      label: 'الحاضرون',
                      value: _presentCount,
                      color: AppColors.success,
                      onChanged: (v) => setState(() => _presentCount = v),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _CounterBox(
                      label: 'الغائبون',
                      value: _absentCount,
                      color: AppColors.danger,
                      onChanged: (v) => setState(() => _absentCount = v),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _SectionCard(
              title: 'محتوى الحصة',
              icon: Icons.edit_note,
              child: Column(
                children: [
                  TextFormField(
                    controller: _activityCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'النشاط'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _summaryCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'الحوصلة'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _exampleCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'المثال'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _applicationCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'التطبيق'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _notesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'ملاحظات الأستاذ حول سير الحصة والصعوبات'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _SectionCard(
              title: 'الصور والمرفقات (السبورة والكراس والوثائق)',
              icon: Icons.photo_library_outlined,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickImages(true),
                          icon: const Icon(Icons.camera_alt),
                          label: const Text('التقاط صورة'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickImages(false),
                          icon: const Icon(Icons.photo_library),
                          label: const Text('إرفاق عدة صور'),
                        ),
                      ),
                    ],
                  ),
                  if (_imagePaths.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _imagePaths.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                      ),
                      itemBuilder: (ctx, i) {
                        return Stack(
                          fit: StackFit.expand,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.file(File(_imagePaths[i]), fit: BoxFit.cover),
                            ),
                            Positioned(
                              top: 4,
                              left: 4,
                              child: CircleAvatar(
                                radius: 13,
                                backgroundColor: Colors.black54,
                                child: IconButton(
                                  padding: EdgeInsets.zero,
                                  icon: const Icon(Icons.close, size: 15, color: Colors.white),
                                  onPressed: () => setState(() => _imagePaths.removeAt(i)),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _isSaving ? null : _submit,
              icon: const Icon(Icons.check_circle_outline),
              label: Text(_isSaving ? 'جاري الحفظ...' : 'حفظ الحصة'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  const _SectionCard({required this.title, required this.icon, required this.child});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppColors.gold),
                const SizedBox(width: 8),
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
            const Divider(height: 20),
            child,
          ],
        ),
      ),
    );
  }
}

class _CounterBox extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  final ValueChanged<int> onChanged;
  const _CounterBox({
    required this.label,
    required this.value,
    required this.color,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Column(
        children: [
          Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: value > 0 ? () => onChanged(value - 1) : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text('$value', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              IconButton(
                onPressed: () => onChanged(value + 1),
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
