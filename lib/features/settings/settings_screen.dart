import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/google_drive_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/privacy_service.dart';
import '../../core/services/sms_background_sync.dart';
import '../../core/services/theme_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busy = false;
  bool _smsAuto = false;

  @override
  void initState() {
    super.initState();
    _loadSmsAuto();
  }

  Future<void> _loadSmsAuto() async {
    final v = await SmsBackgroundSyncService.isEnabled();
    if (mounted) setState(() => _smsAuto = v);
  }

  Future<void> _toggleSmsAuto(bool v) async {
    final ok = await SmsBackgroundSyncService.setEnabled(v);
    if (mounted) setState(() => _smsAuto = ok ? v : !v);
  }

  void _changePin() {
    final oldPinCtrl = TextEditingController();
    final newPinCtrl = TextEditingController();
    final confirmPinCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ThemeService.card(context),
        title: Text(LanguageService.tr('تغيير الرقم السري', 'Change PIN'), style: TextStyle(color: ThemeService.text(context))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: oldPinCtrl,
              keyboardType: TextInputType.number,
              maxLength: 4,
              obscureText: true,
              decoration: InputDecoration(labelText: LanguageService.tr('الرقم القديم', 'Old PIN'), counterText: ''),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: newPinCtrl,
              keyboardType: TextInputType.number,
              maxLength: 4,
              obscureText: true,
              decoration: InputDecoration(labelText: LanguageService.tr('الرقم الجديد', 'New PIN'), counterText: ''),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: confirmPinCtrl,
              keyboardType: TextInputType.number,
              maxLength: 4,
              obscureText: true,
              decoration: InputDecoration(labelText: LanguageService.tr('تأكيد الرقم الجديد', 'Confirm New PIN'), counterText: ''),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(LanguageService.tr('إلغاء', 'Cancel'))),
          ElevatedButton(
            onPressed: () async {
              final oldPin = oldPinCtrl.text.trim();
              final newPin = newPinCtrl.text.trim();
              final confirmPin = confirmPinCtrl.text.trim();

              if (oldPin.length != 4) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('الرقم القديم لازم 4 أرقام', 'Old PIN must be 4 digits')), backgroundColor: AppColors.error));
                }
                return;
              }
              if (newPin.length != 4) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('الرقم الجديد لازم 4 أرقام', 'New PIN must be 4 digits')), backgroundColor: AppColors.error));
                }
                return;
              }
              if (newPin != confirmPin) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('الرقم الجديد والتأكيد مش متطابقين', 'New PIN and confirmation do not match')), backgroundColor: AppColors.error));
                }
                return;
              }
              if (newPin == oldPin) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('الرقم الجديد نفس القديم', 'New PIN is same as old')), backgroundColor: AppColors.error));
                }
                return;
              }

              final ok = await DbService.verifyPin(oldPin);
              if (!ok) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('الرقم القديم غلط', 'Old PIN is wrong')), backgroundColor: AppColors.error));
                }
                return;
              }

              await DbService.setAppPin(newPin);
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('تم تغيير الرقم السري ✅', 'PIN changed ✅')), backgroundColor: AppColors.success));
              }
            },
            child: Text(LanguageService.tr('حفظ', 'Save')),
          )
        ],
      ),
    );
  }

  Future<void> _backup() async {
    setState(() => _busy = true);
    String? error = await GoogleDriveService.backupData();
    if (!mounted) return;
    setState(() => _busy = false);
    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('تم النسخ الاحتياطي ✅', 'Backup done ✅')), backgroundColor: AppColors.success));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${LanguageService.tr('فشل', 'Failed')}: $error'), backgroundColor: AppColors.error));
    }
  }

  Future<void> _restore() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: ThemeService.card(c),
        title: Text(LanguageService.tr('استعادة النسخة؟', 'Restore Backup?'), style: const TextStyle(color: AppColors.error)),
        content: Text(LanguageService.tr(
          'هيتم مسح كل البيانات الحالية واستبدالها بالنسخة المحفوظة على Google Drive.\nهل أنت متأكد؟',
          'All current data will be deleted and replaced with the backup on Google Drive.\nAre you sure?',
        )),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(LanguageService.tr('إلغاء', 'Cancel'))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(c, true),
            child: Text(LanguageService.tr('نعم، استعادة', 'Yes, Restore'), style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _busy = true);
    String? error = await GoogleDriveService.restoreData();
    if (!mounted) return;
    setState(() => _busy = false);
    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(LanguageService.tr('تم الاستعادة بنجاح ✅ (أعد تشغيل التطبيق)', 'Restored successfully ✅ (Restart the app)')),
        backgroundColor: AppColors.success,
      ));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${LanguageService.tr('فشل', 'Failed')}: $error'), backgroundColor: AppColors.error));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ThemeService.isDark,
      builder: (context, isDark, _) {
        return Scaffold(
          backgroundColor: ThemeService.bg(context),
          appBar: AppBar(
            title: Text(LanguageService.tr('الإعدادات والمزامنة', 'Settings & Sync'), style: TextStyle(color: ThemeService.text(context))),
          ),
          body: _busy ? const Center(child: CircularProgressIndicator()) : ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildTile(Icons.lock, LanguageService.tr('تغيير الرقم السري', 'Change PIN'), _changePin),
              const SizedBox(height: 12),
              SwitchListTile(
                secondary: const Icon(Icons.sms, color: AppColors.primary),
                title: Text(LanguageService.tr('مزامنة الرسايل تلقائياً', 'Auto SMS Sync'), style: TextStyle(color: ThemeService.text(context))),
                value: _smsAuto,
                activeColor: AppColors.primary,
                onChanged: _busy ? null : _toggleSmsAuto,
              ),
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode, color: AppColors.primary),
                title: Text(LanguageService.tr('الوضع الليلي', 'Dark Mode'), style: TextStyle(color: ThemeService.text(context))),
                value: isDark,
                activeColor: AppColors.primary,
                onChanged: (_) => ThemeService.toggle(),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.visibility_off, color: AppColors.primary),
                title: Text(LanguageService.tr('إخفاء الأرقام', 'Hide Numbers'), style: TextStyle(color: ThemeService.text(context))),
                value: PrivacyService.hide.value,
                activeColor: AppColors.primary,
                onChanged: (_) {
                  PrivacyService.toggle();
                  setState(() {});
                },
              ),
              SwitchListTile(
                secondary: const Icon(Icons.language, color: AppColors.primary),
                title: Text(LanguageService.tr('English', 'العربية'), style: TextStyle(color: ThemeService.text(context))),
                value: LanguageService.isEnglish.value,
                activeColor: AppColors.primary,
                onChanged: (_) {
                  LanguageService.toggleLanguage();
                  setState(() {});
                },
              ),
              const SizedBox(height: 12),
              _buildTile(Icons.cloud_upload, LanguageService.tr('نسخة احتياطية (Google Drive)', 'Backup (Google Drive)'), _backup),
              const SizedBox(height: 12),
              _buildTile(Icons.cloud_download, LanguageService.tr('استعادة نسخة احتياطية', 'Restore Backup'), _restore),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTile(IconData icon, String title, VoidCallback onTap) {
    return Container(
      decoration: BoxDecoration(color: ThemeService.card(context), borderRadius: BorderRadius.circular(12), border: Border.all(color: ThemeService.border(context))),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(title, style: TextStyle(color: ThemeService.text(context), fontWeight: FontWeight.bold)),
        trailing: Icon(Icons.arrow_forward_ios, size: 16, color: ThemeService.text(context)),
        onTap: onTap,
      ),
    );
  }
}
