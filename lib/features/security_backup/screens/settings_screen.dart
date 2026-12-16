import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../profile/providers/profile_provider.dart';
import '../../profile/screens/profile_screen.dart';
import '../../sessions/providers/sessions_provider.dart';
import '../services/backup_service.dart';
import '../services/security_service.dart';

final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.dark);

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _lockEnabled = false;

  @override
  void initState() {
    super.initState();
    _checkLock();
  }

  Future<void> _checkLock() async {
    final enabled = await SecurityService.isLockEnabled();
    if (mounted) setState(() => _lockEnabled = enabled);
  }

  Future<void> _configurePin() async {
    final ctrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعيين رمز قفل التطبيق (PIN)'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          maxLength: 6,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'أدخل 4 إلى 6 أرقام'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              if (ctrl.text.trim().length < 4) return;
              await SecurityService.setPin(ctrl.text.trim());
              if (ctx.mounted) Navigator.pop(ctx);
              await _checkLock();
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات والأمان')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.person_outline, color: AppColors.gold),
              title: const Text('الملف الشخصي والأقسام'),
              subtitle: const Text('تعديل بيانات الأستاذ والمؤسسة والأقسام المسندة'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              ),
            ),
          ),
          Card(
            child: SwitchListTile(
              secondary: const Icon(Icons.dark_mode_outlined, color: AppColors.gold),
              title: const Text('الوضع الليلي (أزرق داكن وذهبي)'),
              value: themeMode == ThemeMode.dark,
              onChanged: (isDark) {
                ref.read(themeModeProvider.notifier).state =
                    isDark ? ThemeMode.dark : ThemeMode.light;
              },
            ),
          ),
          Card(
            child: SwitchListTile(
              secondary: const Icon(Icons.lock_outline, color: AppColors.gold),
              title: const Text('قفل التطبيق برمز PIN / البصمة'),
              subtitle: const Text('حماية بيانات التلاميذ والحصص'),
              value: _lockEnabled,
              onChanged: (enable) async {
                if (enable) {
                  await _configurePin();
                } else {
                  await SecurityService.disableLock();
                  await _checkLock();
                }
              },
            ),
          ),
          const SizedBox(height: 12),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Text('النسخ الاحتياطي المحلي', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.backup_outlined, color: AppColors.gold),
                  title: const Text('تصدير نسخة احتياطية (.zip)'),
                  subtitle: const Text('حفظ قاعدة البيانات والصور والوثائق'),
                  onTap: () async {
                    await BackupService.exportBackupZip();
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.restore_outlined, color: AppColors.warning),
                  title: const Text('استعادة نسخة احتياطية'),
                  subtitle: const Text('استرجاع قاعدة البيانات والمرفقات من ملف .zip'),
                  onTap: () async {
                    final ok = await BackupService.restoreBackupZip();
                    if (!mounted) return;
                    if (ok) {
                      await ref.read(profileProvider.notifier).loadProfile();
                      await ref.read(sessionsProvider.notifier).loadSessions();
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('تمت استعادة النسخة الاحتياطية بنجاح')),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('ملف النسخة الاحتياطية غير صالح')),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
