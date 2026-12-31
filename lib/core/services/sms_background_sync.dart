import 'package:flutter/services.dart';

class SmsBackgroundSyncService {
  static const MethodChannel _channel =
      MethodChannel('com.fazlaka.master/sms_background');

  static Future<bool> isEnabled() async {
    try {
      final result = await _channel.invokeMethod<bool>('isEnabled');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> setEnabled(bool enabled) async {
    try {
      final result = await _channel
          .invokeMethod<bool>('setEnabled', {'enabled': enabled});
      return result ?? false;
    } catch (_) {
      return false;
    }
  }
}
