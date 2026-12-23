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
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('تغيير الرقم السري'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: oldPinCtrl, keyboardType: TextInputType.number, maxLength: 4, obscureText: true, decoration: const InputDecoration(labelText: 'الرقم القديم')),
            const SizedBox(height: 12),
            TextField(controller: newPinCtrl, keyboardType: TextInputType.number, maxLength: 4, obscureText: true, decoration: const InputDecoration(labelText: 'الرقم الجديد')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              final oldPin = oldPinCtrl.text.trim();
              final newPin = newPinCtrl.text.trim();
              if (oldPin.length != 4 || newPin.length != 4) return;
              if (DbService.getAppPin() != oldPin) return;
              await DbService.setAppPin(newPin);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('حفظ'),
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
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم النسخ الاحتياطي'), backgroundColor: AppColors.success));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: AppColors.error));
    }
  }

  Future<void> _restore() async {
    setState(() => _busy = true);
    String? error = await GoogleDriveService.restoreData();
    if (!mounted) return;
    setState(() => _busy = false);
    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم الاستعادة بنجاح'), backgroundColor: AppColors.success));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: AppColors.error));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('الإعدادات والمزامنة'),
      ),
      body: _busy ? const Center(child: CircularProgressIndicator()) : ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildTile(Icons.lock, 'تغيير الرقم السري', _changePin),
          const SizedBox(height: 12),
          SwitchListTile(
            secondary: const Icon(Icons.sms, color: AppColors.primary),
            title: const Text('مزامنة الرسايل تلقائياً'),
            value: _smsAuto,
            activeColor: AppColors.primary,
            onChanged: _busy ? null : _toggleSmsAuto,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode, color: AppColors.primary),
            title: const Text('الوضع الليلي'),
            value: ThemeService.isDark.value,
            activeColor: AppColors.primary,
            onChanged: (_) async {
              await ThemeService.toggle();
              if (mounted) setState(() {});
            },
          ),
          SwitchListTile(
            secondary: const Icon(Icons.visibility_off, color: AppColors.primary),
            title: const Text('إخفاء الأرقام'),
            value: PrivacyService.hide.value,
            activeColor: AppColors.primary,
            onChanged: (_) {
              PrivacyService.toggle();
              setState(() {});
            },
          ),
          SwitchListTile(
            secondary: const Icon(Icons.language, color: AppColors.primary),
            title: const Text('English'),
            value: LanguageService.isEnglish.value,
            activeColor: AppColors.primary,
            onChanged: (_) {
              LanguageService.toggleLanguage();
              setState(() {});
            },
          ),
          const SizedBox(height: 12),
          _buildTile(Icons.cloud_upload, 'نسخة احتياطية (Google Drive)', _backup),
          const SizedBox(height: 12),
          _buildTile(Icons.cloud_download, 'استعادة نسخة احتياطية', _restore),
        ],
      ),
    );
  }

  Widget _buildTile(IconData icon, String title, VoidCallback onTap) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(title, style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}
