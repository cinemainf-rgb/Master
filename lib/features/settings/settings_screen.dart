import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/google_drive_service.dart';
import '../../core/services/snack_service.dart';
import '../../core/services/sms_background_sync.dart';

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
    if (mounted) {
      if (ok) {
        SnackService.info(context, 'تم ${v ? "تشغيل" : "إيقاف"} المزامنة التلقائية');
      } else {
        SnackService.error(context, 'تعذر التغيير');
      }
    }
  }

  void _changePin() {
    final oldPinCtrl = TextEditingController();
    final newPinCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('تغيير الرقم السري', style: TextStyle(color: AppColors.primary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: oldPinCtrl,
              keyboardType: TextInputType.number,
              maxLength: 4,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'الرقم القديم'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: newPinCtrl,
              keyboardType: TextInputType.number,
              maxLength: 4,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'الرقم الجديد (4 أرقام)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              final oldPin = oldPinCtrl.text.trim();
              final newPin = newPinCtrl.text.trim();

              if (oldPin.length != 4) {
                SnackService.error(context, 'اكتب الرقم القديم صح (4 أرقام)');
                return;
              }
              if (newPin.length != 4) {
                SnackService.error(context, 'الرقم الجديد لازم 4 أرقام');
                return;
              }
              if (oldPin == newPin) {
                SnackService.error(context, 'الرقم الجديد زي القديم');
                return;
              }

              final savedPin = DbService.getAppPin();
              if (savedPin != oldPin) {
                SnackService.error(context, 'الرقم القديم غلط');
                return;
              }

              await DbService.setAppPin(newPin);
              if (context.mounted) Navigator.pop(context);
              if (context.mounted) SnackService.success(context, 'تم تغيير الرقم السري');
            },
            child: const Text('حفظ'),
          )
        ],
      ),
    );
  }

  void _backup() async {
    setState(() => _busy = true);
    String? error = await GoogleDriveService.backupData();
    if (!mounted) return;
    setState(() => _busy = false);

    if (error == null) {
      SnackService.success(context, 'تم النسخ الاحتياطي');
    } else {
      SnackService.error(context, 'فشل: $error');
    }
  }

  void _restore() async {
    setState(() => _busy = true);
    String? error = await GoogleDriveService.restoreData();
    if (!mounted) return;
    setState(() => _busy = false);

    if (error == null) {
      SnackService.success(context, 'تم الاستعادة بنجاح (أعد تشغيل التطبيق)');
    } else {
      SnackService.error(context, 'فشل: $error');
    }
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
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildTile(Icons.lock, 'تغيير الرقم السري', _changePin),
              const SizedBox(height: 12),
              SwitchListTile(
                secondary: const Icon(Icons.sms, color: AppColors.primary),
                title: const Text('مزامنة الرسايل تلقائياً', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                subtitle: const Text('تسجيل رسايل المحافظ أول ما توصل', style: TextStyle(color: AppColors.textLight, fontSize: 12)),
                value: _smsAuto,
                activeColor: AppColors.primary,
                onChanged: _busy ? null : _toggleSmsAuto,
              ),
              const SizedBox(height: 12),
              _buildTile(
                Icons.cloud_upload,
                'نسخة احتياطية (Google Drive)',
                _busy ? null : _backup,
                trailing: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary)) : null,
              ),
              const SizedBox(height: 12),
              _buildTile(Icons.cloud_download, 'استعادة نسخة احتياطية', _busy ? null : _restore),
            ],
          ),
          if (_busy)
            Container(
              color: Colors.white.withOpacity(0.6),
              child: const Center(child: CircularProgressIndicator(color: AppColors.primary)),
            ),
        ],
      ),
    );
  }

  Widget _buildTile(IconData icon, String title, VoidCallback? onTap, {Widget? trailing}) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.black12)),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(title, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
        trailing: trailing ?? const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}
