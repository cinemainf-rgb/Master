import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/google_drive_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busy = false;

  void _changePin() {
    final pinCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('تغيير الرقم السري', style: TextStyle(color: AppColors.primary)),
        content: TextField(controller: pinCtrl, keyboardType: TextInputType.number, maxLength: 4, decoration: const InputDecoration(labelText: 'الرقم الجديد (4 أرقام)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              if (pinCtrl.text.length == 4) {
                await DbService.setAppPin(pinCtrl.text);
                if (context.mounted) Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تغيير الرقم السري ✅')));
              }
            },
            child: const Text('حفظ'),
          )
        ],
      ),
    );
  }

  void _backup() async {
    setState(() => _busy = true);
    bool success = await GoogleDriveService.backupData();
    setState(() => _busy = false);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(success ? 'تم النسخ الاحتياطي ✅' : 'فشل النسخ ❌'), backgroundColor: success ? AppColors.success : AppColors.error));
  }

  void _restore() async {
    setState(() => _busy = true);
    bool success = await GoogleDriveService.restoreData();
    setState(() => _busy = false);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(success ? 'تم الاستعادة ✅' : 'فشل الاستعادة ❌'), backgroundColor: success ? AppColors.success : AppColors.error));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/images/logo.png', height: 30),
            const SizedBox(width: 8),
            const Text('الإعدادات والمزامنة'),
          ],
        ),
      ),
      body: _busy ? const Center(child: CircularProgressIndicator(color: AppColors.primary)) : ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildTile(Icons.lock, 'تغيير الرقم السري', _changePin),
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
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.black12)),
      child: ListTile(leading: Icon(icon, color: AppColors.primary), title: Text(title, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)), trailing: const Icon(Icons.arrow_forward_ios, size: 16), onTap: onTap),
    );
  }
}
