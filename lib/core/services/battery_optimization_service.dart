import 'package:flutter/services.dart';

class BatteryOptimizationService {
  static const MethodChannel _channel =
      MethodChannel('com.fazlaka.master/battery');

  /// بيرجع true لو التطبيق مستثنى من توفير البطارية،
  /// أو لو المستخدم وافق على الاستثناء.
  static Future<bool> requestIgnoreBatteryOptimizations() async {
    try {
      final result = await _channel.invokeMethod<bool>('requestIgnore');
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      // لو المنصة مش أندرويد أو الـ channel مش متسجل
      return false;
    }
  }

  static Future<bool> isIgnoringBatteryOptimizations() async {
    try {
      final result =
          await _channel.invokeMethod<bool>('isIgnoringBatteryOptimizations');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }
}
