import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static const _keyRouterPass = 'router_pass_secure';

  static Future<void> saveRouterPass(String pass) async {
    await _storage.write(key: _keyRouterPass, value: pass);
  }

  static Future<String?> readRouterPass() async {
    return await _storage.read(key: _keyRouterPass);
  }

  static Future<void> deleteRouterPass() async {
    await _storage.delete(key: _keyRouterPass);
  }

  // تشفير نص بسيط بـ SHA-256 (للاستخدام في مقارنة الـ PIN أو أي حاجة)
  static String hash(String input) {
    return sha256.convert(utf8.encode(input)).toString();
  }
}
