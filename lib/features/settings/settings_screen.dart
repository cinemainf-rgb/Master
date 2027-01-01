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
        backgroundColor: ThemeService.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          LanguageService.tr('تغيير الرقم السري', 'Change PIN'),
          style: TextStyle(
            color: ThemeService.text(context),
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _pinField(oldPinCtrl,
                LanguageService.tr('الرقم القديم', 'Old PIN')),
            const SizedBox(height: 8),
            _pinField(newPinCtrl,
                LanguageService.tr('الرقم الجديد', 'New PIN')),
            const SizedBox(height: 8),
            _pinField(confirmPinCtrl,
                LanguageService.tr('تأكيد الرقم الجديد', 'Confirm New PIN')),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(LanguageService.tr('إلغاء', 'Cancel')),
          ),
          ElevatedButton(
            onPressed: () async {
              final oldPin = oldPinCtrl.text.trim();
              final newPin = newPinCtrl.text.trim();
              final confirmPin = confirmPinCtrl.text.trim();

              if (oldPin.length != 4) {
                _snack(
                    LanguageService.tr(
                        'الرقم القديم لازم 4 أرقام', 'Old PIN must be 4 digits'),
                    isError: true);
                return;
              }
              if (newPin.length != 4) {
                _snack(
                    LanguageService.tr(
                        'الرقم الجديد لازم 4 أرقام', 'New PIN must be 4 digits'),
                    isError: true);
                return;
              }
              if (newPin != confirmPin) {
                _snack(
                    LanguageService.tr(
                        'الرقم الجديد والتأكيد مش متطابقين',
                        'New PIN and confirmation do not match'),
                    isError: true);
                return;
              }
              if (newPin == oldPin) {
                _snack(
                    LanguageService.tr(
                        'الرقم الجديد نفس القديم', 'New PIN is same as old'),
                    isError: true);
                return;
              }

              final ok = await DbService.verifyPin(oldPin);
              if (!ok) {
                _snack(LanguageService.tr('الرقم القديم غلط', 'Old PIN is wrong'),
                    isError: true);
                return;
              }

              await DbService.setAppPin(newPin);
              if (mounted) {
                Navigator.pop(context);
                _snack(
                    LanguageService.tr(
                        'تم تغيير الرقم السري', 'PIN changed'),
                    isError: false);
              }
            },
            child: Text(LanguageService.tr('حفظ', 'Save')),
          ),
        ],
      ),
    );
  }

  Widget _pinField(TextEditingController ctrl, String label) {
    return TextField(
      controller: ctrl,
      keyboardType: TextInputType.number,
      maxLength: 4,
      obscureText: true,
      decoration: InputDecoration(
        labelText: label,
        counterText: '',
      ),
    );
  }

  void _adjustCashDialog() {
    final amountCtrl = TextEditingController(
      text: DbService.getCash().toStringAsFixed(0),
    );
    final reasonCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ThemeService.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.warning.withOpacity(0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.account_balance_wallet_rounded,
                  color: AppColors.warning, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                LanguageService.tr('تعديل رصيد الخزنة', 'Adjust Cash Balance'),
                style: TextStyle(
                  color: ThemeService.text(context),
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: ThemeService.bg(context),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: ThemeService.border(context)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      LanguageService.tr('الرصيد الحالي', 'Current'),
                      style: TextStyle(
                        color: ThemeService.textMuted(context),
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      '${DbService.getCash().toStringAsFixed(0)} ${LanguageService.tr('ج', 'EGP')}',
                      style: TextStyle(
                        color: ThemeService.text(context),
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                autofocus: true,
                style: TextStyle(
                    color: ThemeService.text(context), fontSize: 14),
                decoration: InputDecoration(
                  labelText:
                      LanguageService.tr('الرصيد الجديد', 'New Balance'),
                  prefixIcon: const Icon(Icons.attach_money_rounded,
                      color: AppColors.warning, size: 20),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonCtrl,
                style: TextStyle(
                    color: ThemeService.text(context), fontSize: 14),
                decoration: InputDecoration(
                  labelText: LanguageService.tr(
                      'السبب (اختياري)', 'Reason (optional)'),
                  hintText: LanguageService.tr(
                      'مثلاً: تصحيح رصيد', 'e.g., balance correction'),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.warning.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: AppColors.warning.withOpacity(0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded,
                        color: AppColors.warning, size: 14),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        LanguageService.tr(
                          'استخدم ده للتصحيح فقط — هيتم تعديل الخزنة مباشرة بدون عملية',
                          'Use only for corrections — will update cash directly without a transaction',
                        ),
                        style: const TextStyle(
                          color: AppColors.warning,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(LanguageService.tr('إلغاء', 'Cancel')),
          ),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: AppColors.warning),
            onPressed: () async {
              final newAmount = double.tryParse(amountCtrl.text) ?? -1;
              if (newAmount < 0) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(LanguageService.tr(
                      'اكتب رقم صحيح', 'Enter a valid number')),
                  backgroundColor: AppColors.error,
                ));
                return;
              }
              await DbService.adjustCash(
                newAmount: newAmount,
                reason: reasonCtrl.text.trim(),
              );
              if (context.mounted) Navigator.pop(context);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(LanguageService.tr(
                      'تم تعديل رصيد الخزنة', 'Cash balance adjusted')),
                  backgroundColor: AppColors.success,
                  behavior: SnackBarBehavior.floating,
                  margin: const EdgeInsets.all(16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ));
                setState(() {});
              }
            },
            child: Text(LanguageService.tr('حفظ', 'Save')),
          ),
        ],
      ),
    );
  }

  Future<void> _backup() async {
    setState(() => _busy = true);
    final error = await GoogleDriveService.backupData();
    if (!mounted) return;
    setState(() => _busy = false);
    if (error == null) {
      _snack(LanguageService.tr('تم النسخ الاحتياطي', 'Backup done'),
          isError: false);
    } else {
      _snack('${LanguageService.tr('فشل', 'Failed')}: $error', isError: true);
    }
  }

  Future<void> _restore() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: ThemeService.surface(c),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          LanguageService.tr('استعادة النسخة؟', 'Restore Backup?'),
          style: const TextStyle(
            color: AppColors.error,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          LanguageService.tr(
            'هيتم مسح كل البيانات الحالية واستبدالها بالنسخة المحفوظة على Google Drive.\nهل أنت متأكد؟',
            'All current data will be deleted and replaced with the backup on Google Drive.\nAre you sure?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(LanguageService.tr('إلغاء', 'Cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(c, true),
            child: Text(
              LanguageService.tr('نعم، استعادة', 'Yes, Restore'),
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _busy = true);
    final error = await GoogleDriveService.restoreData();
    if (!mounted) return;
    setState(() => _busy = false);
    if (error == null) {
      _snack(
        LanguageService.tr(
          'تم الاستعادة بنجاح (أعد تشغيل التطبيق)',
          'Restored successfully (Restart the app)',
        ),
        isError: false,
      );
    } else {
      _snack('${LanguageService.tr('فشل', 'Failed')}: $error', isError: true);
    }
  }

  void _snack(String msg, {required bool isError}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ThemeService.isDark,
      builder: (context, isDark, _) {
        return Scaffold(
          backgroundColor: ThemeService.bg(context),
          appBar: AppBar(
            title: Text(
              LanguageService.tr('الإعدادات والمزامنة', 'Settings & Sync'),
              style: TextStyle(
                color: ThemeService.text(context),
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
          ),
          body: _busy
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _sectionTitle(context,
                        LanguageService.tr('الأمان', 'Security')),
                    _buildTile(
                      context,
                      icon: Icons.lock_rounded,
                      title:
                          LanguageService.tr('تغيير الرقم السري', 'Change PIN'),
                      onTap: _changePin,
                    ),
                    const SizedBox(height: 20),
                    _sectionTitle(context,
                        LanguageService.tr('الخزنة', 'Cash')),
                    _buildTile(
                      context,
                      icon: Icons.account_balance_wallet_rounded,
                      title: LanguageService.tr(
                          'تعديل رصيد الخزنة', 'Adjust Cash Balance'),
                      onTap: _adjustCashDialog,
                    ),
                    const SizedBox(height: 10),
                    const SizedBox(height: 20),
                    _sectionTitle(context,
                        LanguageService.tr('المزامنة', 'Sync')),
                    _switchTile(
                      context,
                      icon: Icons.sms_rounded,
                      title: LanguageService.tr(
                          'مزامنة الرسايل تلقائياً', 'Auto SMS Sync'),
                      value: _smsAuto,
                      onChanged: _busy ? null : _toggleSmsAuto,
                    ),
                    const SizedBox(height: 20),
                    _sectionTitle(
                        context, LanguageService.tr('المظهر', 'Appearance')),
                    _switchTile(
                      context,
                      icon: Icons.dark_mode_rounded,
                      title:
                          LanguageService.tr('الوضع الليلي', 'Dark Mode'),
                      value: isDark,
                      onChanged: (_) => ThemeService.toggle(),
                    ),
                    _switchTile(
                      context,
                      icon: Icons.visibility_off_rounded,
                      title:
                          LanguageService.tr('إخفاء الأرقام', 'Hide Numbers'),
                      value: PrivacyService.hide.value,
                      onChanged: (_) {
                        PrivacyService.toggle();
                        setState(() {});
                      },
                    ),
                    _switchTile(
                      context,
                      icon: Icons.language_rounded,
                      title: LanguageService.tr('English', 'العربية'),
                      value: LanguageService.isEnglish.value,
                      onChanged: (_) {
                        LanguageService.toggleLanguage();
                        setState(() {});
                      },
                    ),
                    const SizedBox(height: 20),
                    _sectionTitle(
                        context, LanguageService.tr('النسخ الاحتياطي', 'Backup')),
                    _buildTile(
                      context,
                      icon: Icons.cloud_upload_rounded,
                      title: LanguageService.tr('نسخة احتياطية (Google Drive)',
                          'Backup (Google Drive)'),
                      onTap: _backup,
                    ),
                    const SizedBox(height: 10),
                    _buildTile(
                      context,
                      icon: Icons.cloud_download_rounded,
                      title: LanguageService.tr(
                          'استعادة نسخة احتياطية', 'Restore Backup'),
                      onTap: _restore,
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, left: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: AppColors.primary,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: ThemeService.surface(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ThemeService.border(context)),
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        leading: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.primary, size: 20),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: ThemeService.text(context),
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios_rounded,
          size: 14,
          color: ThemeService.textMuted(context),
        ),
        onTap: onTap,
      ),
    );
  }

  Widget _switchTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required bool value,
    required ValueChanged<bool>? onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: ThemeService.surface(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ThemeService.border(context)),
      ),
      child: SwitchListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        secondary: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.primary, size: 20),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: ThemeService.text(context),
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        value: value,
        activeColor: AppColors.primary,
        onChanged: onChanged,
      ),
    );
  }
}
