import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/google_drive_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busy = false;

  void _backup() async {
    setState(() => _busy = true);
    bool success = await GoogleDriveService.backupData();
    setState(() => _busy = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'تم النسخ الاحتياطي بنجاح ✅' : 'فشل النسخ الاحتياطي ❌'),
          backgroundColor: success ? AppColors.success : AppColors.error,
        ),
      );
    }
  }

  void _restore() async {
    setState(() => _busy = true);
    bool success = await GoogleDriveService.restoreData();
    setState(() => _busy = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'تم استعادة البيانات بنجاح ✅ (أعد تشغيل التطبيق)' : 'فشل الاستعادة ❌'),
          backgroundColor: success ? AppColors.success : AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('الإعدادات والمزامنة')),
      body: _busy
        ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
        : ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('المزامنة والنسخ الاحتياطي', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),
              _buildTile(Icons.cloud_upload, 'حفظ نسخة احتياطية (Google Drive)', _backup),
              _buildTile(Icons.cloud_download, 'استعادة نسخة احتياطية', _restore),
            ],
          ),
    );
  }

  Widget _buildTile(IconData icon, String title, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.black12)),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(title, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
        trailing: const Icon(Icons.arrow_forward_ios, color: AppColors.textLight, size: 16),
        onTap: onTap,
      ),
    );
  }
}
