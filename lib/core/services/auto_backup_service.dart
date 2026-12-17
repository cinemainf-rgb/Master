import 'package:shared_preferences/shared_preferences.dart';
import 'google_drive_service.dart';

class AutoBackupService {
  static const _lastKey = 'last_auto_backup';

  static Future<void> checkAndRun() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final lastStr = sp.getString(_lastKey);
      final now = DateTime.now();

      if (lastStr != null) {
        final last = DateTime.tryParse(lastStr);
        if (last != null && now.difference(last).inHours < 24) return;
      }

      final err = await GoogleDriveService.backupData();
      if (err == null) {
        await sp.setString(_lastKey, now.toIso8601String());
      }
    } catch (_) {}
  }
}
