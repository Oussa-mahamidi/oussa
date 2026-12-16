import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/theme/app_theme.dart';
import '../../assessment/screens/assessment_screen.dart';
import '../../documents/screens/documents_screen.dart';
import '../../pdf_export/screens/pdf_export_screen.dart';
import '../../profile/providers/profile_provider.dart';
import '../../profile/screens/profile_screen.dart';
import '../../sessions/providers/sessions_provider.dart';
import '../../sessions/screens/session_form_screen.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  final ValueChanged<int> onNavigateTab;
  const DashboardScreen({super.key, required this.onNavigateTab});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  Map<String, dynamic>? _draft;

  @override
  void initState() {
    super.initState();
    _checkDraft();
  }

  Future<void> _checkDraft() async {
    final draft = await DatabaseHelper.instance.getDraft();
    if (mounted) setState(() => _draft = draft);
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileProvider);
    final profile = profileState.profile;
    final sessions = ref.watch(sessionsProvider).valueOrNull ?? [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('دفتر الأستاذ الإلكتروني'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline, color: AppColors.goldBright),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: AppColors.navyPrimary,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: AppColors.navyDark,
                    backgroundImage: profile?.teacherPhotoPath != null &&
                            File(profile!.teacherPhotoPath!).existsSync()
                        ? FileImage(File(profile.teacherPhotoPath!))
                        : null,
                    child: profile?.teacherPhotoPath == null
                        ? const Icon(Icons.person, color: AppColors.goldBright, size: 32)
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'مرحباً، الأستاذ ${profile?.fullName ?? ''}',
                          style: const TextStyle(
                            color: AppColors.goldBright,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${profile?.subjectName ?? ''} • ${profile?.educationStage ?? ''}',
                          style: const TextStyle(color: Colors.white70),
                        ),
                        Text(
                          '${profile?.schoolName ?? ''} • ${profile?.academicYear ?? ''}',
                          style: const TextStyle(color: Colors.white60, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_draft != null) ...[
            const SizedBox(height: 12),
            Card(
              color: AppColors.warning.withOpacity(0.15),
              child: ListTile(
                leading: const Icon(Icons.restore_page, color: AppColors.warning),
                title: const Text('توجد مسودة حصة غير محفوظة'),
                subtitle: const Text('تم حفظها تلقائياً عند الخروج'),
                trailing: Wrap(
                  spacing: 4,
                  children: [
                    TextButton(
                      onPressed: () async {
                        await DatabaseHelper.instance.clearDraft();
                        _checkDraft();
                      },
                      child: const Text('تجاهل'),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        final payload = _draft!['payload'] as Map<String, dynamic>;
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SessionFormScreen(draftPayload: payload),
                          ),
                        );
                        _checkDraft();
                      },
                      child: const Text('استكمال'),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'الحصص المسجلة',
                  value: '${sessions.length}',
                  icon: Icons.book_outlined,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  label: 'الأقسام المسندة',
                  value: '${profileState.classes.length}',
                  icon: Icons.groups_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text('الوصول السريع', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.4,
            children: [
              _QuickActionTile(
                title: 'حصة جديدة',
                icon: Icons.add_circle_outline,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SessionFormScreen()),
                ),
              ),
              _QuickActionTile(
                title: 'أرشيف الدفتر',
                icon: Icons.history,
                onTap: () => widget.onNavigateTab(2),
              ),
              _QuickActionTile(
                title: 'استخراج PDF',
                icon: Icons.picture_as_pdf_outlined,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PdfExportScreen()),
                ),
              ),
              _QuickActionTile(
                title: 'الوثائق البيداغوجية',
                icon: Icons.folder_copy_outlined,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const DocumentsScreen()),
                ),
              ),
              _QuickActionTile(
                title: 'التلاميذ والأقسام',
                icon: Icons.school_outlined,
                onTap: () => widget.onNavigateTab(3),
              ),
              _QuickActionTile(
                title: 'التقويم المستمر',
                icon: Icons.analytics_outlined,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AssessmentScreen()),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _StatCard({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Icon(icon, color: AppColors.gold, size: 28),
            const SizedBox(height: 6),
            Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            Text(label, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;
  const _QuickActionTile({required this.title, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppColors.gold, size: 32),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
