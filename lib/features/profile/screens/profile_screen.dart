import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../models/teacher_profile.dart';
import '../providers/profile_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  final bool isInitialSetup;
  const ProfileScreen({super.key, this.isInitialSetup = false});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _schoolCtrl = TextEditingController();
  final _provinceCtrl = TextEditingController();
  final _subjectCtrl = TextEditingController();

  String _academicYear = '2026/2027';
  String _stage = 'متوسط';
  List<String> _selectedLevels = [];
  String? _teacherPhotoPath;
  String? _schoolLogoPath;
  bool _initialized = false;

  static const Map<String, List<String>> _levelsByStage = {
    'ابتدائي': ['1 ابتدائي', '2 ابتدائي', '3 ابتدائي', '4 ابتدائي', '5 ابتدائي'],
    'متوسط': ['1 متوسط', '2 متوسط', '3 متوسط', '4 متوسط'],
    'ثانوي': ['1 ثانوي', '2 ثانوي', '3 ثانوي'],
  };

  static const List<String> _years = ['2025/2026', '2026/2027', '2027/2028'];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _schoolCtrl.dispose();
    _provinceCtrl.dispose();
    _subjectCtrl.dispose();
    super.dispose();
  }

  void _populateOnce(TeacherProfile? profile) {
    if (_initialized || profile == null) return;
    _nameCtrl.text = profile.fullName;
    _schoolCtrl.text = profile.schoolName;
    _provinceCtrl.text = profile.provinceOrInspectorate;
    _subjectCtrl.text = profile.subjectName;
    _academicYear = _years.contains(profile.academicYear) ? profile.academicYear : '2026/2027';
    _stage = _levelsByStage.containsKey(profile.educationStage) ? profile.educationStage : 'متوسط';
    _selectedLevels = List<String>.from(profile.selectedLevels);
    _teacherPhotoPath = profile.teacherPhotoPath;
    _schoolLogoPath = profile.schoolLogoPath;
    _initialized = true;
  }

  Future<String?> _pickAndCopyImage(ImageSource source, String prefix) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 85);
    if (picked == null) return null;
    final appDir = await getApplicationDocumentsDirectory();
    final mediaDir = Directory(p.join(appDir.path, 'profile_media'));
    if (!await mediaDir.exists()) {
      await mediaDir.create(recursive: true);
    }
    final fileName = '${prefix}_${DateTime.now().millisecondsSinceEpoch}${p.extension(picked.path)}';
    final savedFile = await File(picked.path).copy(p.join(mediaDir.path, fileName));
    return savedFile.path;
  }

  Future<void> _chooseTeacherPhoto() async {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('التقاط صورة بالكاميرا'),
              onTap: () async {
                Navigator.pop(ctx);
                final path = await _pickAndCopyImage(ImageSource.camera, 'teacher');
                if (path != null) setState(() => _teacherPhotoPath = path);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('اختيار من المعرض'),
              onTap: () async {
                Navigator.pop(ctx);
                final path = await _pickAndCopyImage(ImageSource.gallery, 'teacher');
                if (path != null) setState(() => _teacherPhotoPath = path);
              },
            ),
            if (_teacherPhotoPath != null)
              ListTile(
                leading: const Icon(Icons.delete, color: AppColors.danger),
                title: const Text('إزالة الصورة'),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _teacherPhotoPath = null);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _chooseSchoolLogo() async {
    final path = await _pickAndCopyImage(ImageSource.gallery, 'logo');
    if (path != null) setState(() => _schoolLogoPath = path);
  }

  Future<void> _showAddClassDialog() async {
    final classCtrl = TextEditingController();
    final availableLevels = _selectedLevels.isNotEmpty
        ? _selectedLevels
        : (_levelsByStage[_stage] ?? ['1 متوسط']);
    String selectedLevel = availableLevels.first;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('إضافة قسم مسند'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: selectedLevel,
                decoration: const InputDecoration(labelText: 'المستوى التعليمي'),
                items: availableLevels
                    .map((lvl) => DropdownMenuItem(value: lvl, child: Text(lvl)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setDialogState(() => selectedLevel = val);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: classCtrl,
                decoration: const InputDecoration(
                  labelText: 'اسم القسم (مثال: 1م1)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (classCtrl.text.trim().isEmpty) return;
                await ref
                    .read(profileProvider.notifier)
                    .addClass(classCtrl.text.trim(), selectedLevel, _academicYear);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('إضافة'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    final profile = TeacherProfile(
      fullName: _nameCtrl.text.trim(),
      schoolName: _schoolCtrl.text.trim(),
      provinceOrInspectorate: _provinceCtrl.text.trim(),
      educationStage: _stage,
      subjectName: _subjectCtrl.text.trim(),
      academicYear: _academicYear,
      selectedLevels: _selectedLevels,
      teacherPhotoPath: _teacherPhotoPath,
      schoolLogoPath: _schoolLogoPath,
      updatedAt: DateTime.now().toIso8601String(),
    );
    await ref.read(profileProvider.notifier).saveProfile(profile);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم حفظ بيانات الملف الشخصي بنجاح')),
    );
    if (!widget.isInitialSetup && Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileProvider);
    _populateOnce(profileState.profile);
    final stageLevels = _levelsByStage[_stage] ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isInitialSetup ? 'إعداد الملف الشخصي للأستاذ' : 'الملف الشخصي للأستاذ'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Column(
                  children: [
                    GestureDetector(
                      onTap: _chooseTeacherPhoto,
                      child: CircleAvatar(
                        radius: 46,
                        backgroundColor: AppColors.navyPrimary,
                        backgroundImage: _teacherPhotoPath != null && File(_teacherPhotoPath!).existsSync()
                            ? FileImage(File(_teacherPhotoPath!))
                            : null,
                        child: _teacherPhotoPath == null
                            ? const Icon(Icons.person, size: 42, color: AppColors.goldBright)
                            : null,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed: _chooseTeacherPhoto,
                      icon: const Icon(Icons.camera_alt, size: 18),
                      label: const Text('صورة الأستاذ'),
                    ),
                  ],
                ),
                Column(
                  children: [
                    GestureDetector(
                      onTap: _chooseSchoolLogo,
                      child: Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          color: AppColors.navyPrimary,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.gold, width: 1.5),
                          image: _schoolLogoPath != null && File(_schoolLogoPath!).existsSync()
                              ? DecorationImage(
                                  image: FileImage(File(_schoolLogoPath!)),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: _schoolLogoPath == null
                            ? const Icon(Icons.account_balance, size: 40, color: AppColors.goldBright)
                            : null,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed: _chooseSchoolLogo,
                      icon: const Icon(Icons.upload, size: 18),
                      label: const Text('شعار المؤسسة'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'الاسم واللقب *',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'يرجى إدخال اسم الأستاذ' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _schoolCtrl,
              decoration: const InputDecoration(
                labelText: 'اسم المؤسسة التربوية',
                prefixIcon: Icon(Icons.school_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _provinceCtrl,
              decoration: const InputDecoration(
                labelText: 'الولاية / المفتشية',
                prefixIcon: Icon(Icons.location_city_outlined),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _academicYear,
              decoration: const InputDecoration(
                labelText: 'السنة الدراسية',
                prefixIcon: Icon(Icons.calendar_today),
              ),
              items: _years.map((y) => DropdownMenuItem(value: y, child: Text(y))).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _academicYear = val);
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _stage,
              decoration: const InputDecoration(
                labelText: 'الطور التعليمي',
                prefixIcon: Icon(Icons.layers_outlined),
              ),
              items: _levelsByStage.keys
                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _stage = val;
                    _selectedLevels.clear();
                  });
                }
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _subjectCtrl,
              decoration: const InputDecoration(
                labelText: 'المادة المدرسة *',
                prefixIcon: Icon(Icons.menu_book_outlined),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'يرجى تحديد المادة' : null,
            ),
            const SizedBox(height: 16),
            const Text('المستوى التعليمي (يمكن اختيار عدة مستويات):',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: stageLevels.map((lvl) {
                final selected = _selectedLevels.contains(lvl);
                return FilterChip(
                  label: Text(lvl),
                  selected: selected,
                  selectedColor: AppColors.gold.withOpacity(0.3),
                  onSelected: (isSelected) {
                    setState(() {
                      if (isSelected) {
                        _selectedLevels.add(lvl);
                      } else {
                        _selectedLevels.remove(lvl);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('الأقسام المسندة:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                OutlinedButton.icon(
                  onPressed: _showAddClassDialog,
                  icon: const Icon(Icons.add),
                  label: const Text('إضافة قسم'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (profileState.classes.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(14),
                  child: Text('لم تتم إضافة أقسام بعد. أضف قسماً واحداً على الأقل لتسجيل الحصص.'),
                ),
              )
            else
              ...profileState.classes.map(
                (c) => Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.navyPrimary,
                      child: Icon(Icons.class_, color: AppColors.goldBright, size: 20),
                    ),
                    title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${c.levelName} • ${c.academicYear}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                      onPressed: () {
                        if (c.id != null) {
                          ref.read(profileProvider.notifier).deleteClass(c.id!);
                        }
                      },
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _saveProfile,
              icon: const Icon(Icons.save),
              label: const Text('حفظ البيانات'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
