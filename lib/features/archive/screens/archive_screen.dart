import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../pdf_export/screens/pdf_export_screen.dart';
import '../../pdf_export/services/pdf_generator_service.dart';
import '../../profile/providers/profile_provider.dart';
import '../../sessions/providers/sessions_provider.dart';
import '../../sessions/screens/session_detail_screen.dart';
import '../../sessions/screens/session_form_screen.dart';

class ArchiveScreen extends ConsumerStatefulWidget {
  const ArchiveScreen({super.key});

  @override
  ConsumerState<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends ConsumerState<ArchiveScreen> {
  int? _filterClassId;
  String? _filterDate;
  final _unitCtrl = TextEditingController();
  final _resourceCtrl = TextEditingController();

  @override
  void dispose() {
    _unitCtrl.dispose();
    _resourceCtrl.dispose();
    super.dispose();
  }

  void _applyFilters() {
    ref.read(sessionsProvider.notifier).loadSessions(
          classId: _filterClassId,
          date: _filterDate,
          unitQuery: _unitCtrl.text,
          resourceQuery: _resourceCtrl.text,
        );
  }

  void _resetFilters() {
    setState(() {
      _filterClassId = null;
      _filterDate = null;
      _unitCtrl.clear();
      _resourceCtrl.clear();
    });
    _applyFilters();
  }

  @override
  Widget build(BuildContext context) {
    final sessionsAsync = ref.watch(sessionsProvider);
    final profileState = ref.watch(profileProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('أرشيف الدفتر اليومي'),
        actions: [
          IconButton(
            tooltip: 'استخراج الدفتر PDF',
            icon: const Icon(Icons.picture_as_pdf_outlined, color: AppColors.goldBright),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PdfExportScreen()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          ExpansionTile(
            title: const Text('البحث والتصفية', style: TextStyle(fontWeight: FontWeight.bold)),
            leading: const Icon(Icons.filter_list, color: AppColors.gold),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int?>(
                            value: _filterClassId,
                            decoration: const InputDecoration(labelText: 'القسم'),
                            items: [
                              const DropdownMenuItem(value: null, child: Text('كل الأقسام')),
                              ...profileState.classes.map(
                                (c) => DropdownMenuItem(value: c.id, child: Text(c.name)),
                              ),
                            ],
                            onChanged: (v) {
                              setState(() => _filterClassId = v);
                              _applyFilters();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.calendar_today, size: 18),
                            label: Text(_filterDate ?? 'اختر التاريخ'),
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: DateTime.now(),
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2035),
                              );
                              if (picked != null) {
                                setState(() => _filterDate = DateFormat('yyyy-MM-dd').format(picked));
                                _applyFilters();
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _unitCtrl,
                            decoration: const InputDecoration(labelText: 'المقطع التعلمي'),
                            onChanged: (_) => _applyFilters(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _resourceCtrl,
                            decoration: const InputDecoration(labelText: 'المورد المعرفي'),
                            onChanged: (_) => _applyFilters(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: _resetFilters,
                        icon: const Icon(Icons.refresh),
                        label: const Text('إعادة ضبط الفلاتر'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Expanded(
            child: sessionsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('حدث خطأ: $err')),
              data: (sessions) {
                if (sessions.isEmpty) {
                  return const Center(
                    child: Text('لا توجد حصص مطابقة لخيارات البحث.'),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: sessions.length,
                  itemBuilder: (ctx, i) {
                    final s = sessions[i];
                    return Card(
                      child: ListTile(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => SessionDetailScreen(session: s)),
                        ),
                        leading: CircleAvatar(
                          backgroundColor: AppColors.navyPrimary,
                          child: Text(
                            s.className ?? '؟',
                            style: const TextStyle(color: AppColors.goldBright, fontSize: 12),
                          ),
                        ),
                        title: Text(s.knowledgeResource, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(
                          '${s.sessionDate} • ${s.startTime}-${s.endTime}
${s.learningUnit} | حضور: ${s.presentCount} / غياب: ${s.absentCount}',
                        ),
                        isThreeLine: true,
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) async {
                            if (action == 'edit') {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => SessionFormScreen(existingSession: s)),
                              );
                            } else if (action == 'pdf') {
                              await PdfGeneratorService.exportAndPreview(
                                profile: profileState.profile,
                                sessions: [s],
                                includeNotes: true,
                                includeImages: true,
                                includeStats: true,
                                title: 'بطاقة حصة - ${s.sessionDate}',
                              );
                            } else if (action == 'delete' && s.id != null) {
                              await ref.read(sessionsProvider.notifier).deleteSession(s.id!);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('تعديل / إضافة صور')),
                            PopupMenuItem(value: 'pdf', child: Text('طباعة منفردة PDF')),
                            PopupMenuItem(value: 'delete', child: Text('حذف الحصة')),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
