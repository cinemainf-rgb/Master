import 'package:shared_preferences/shared_preferences.dart';
import 'google_drive_service.dart';

class AutoBackupService {
  static const _lastKey = 'last_auto_backup';

  /// بيشتغل صامت — مش بيفتح شاشة جوجل.
  /// لو المستخدم مسجّل دخول → بياخد نسخة تلقائية.
  /// لو مش مسجّل → بيتجاهل.
  static Future<void> checkAndRun() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final lastStr = sp.getString(_lastKey);
      final now = DateTime.now();

      if (lastStr != null) {
        final last = DateTime.tryParse(lastStr);
        if (last != null && now.difference(last).inHours < 24) return;
      }

      final ok = await GoogleDriveService.silentBackup();
      if (ok) {
        await sp.setString(_lastKey, now.toIso8601String());
      }
    } catch (_) {}
  }
}
