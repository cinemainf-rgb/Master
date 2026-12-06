import 'dart:convert';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hive_flutter/hive_flutter.dart';

class GoogleDriveService {
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [drive.DriveApi.driveAppdataScope],
    // serverClientId: 'حط الكود بتاعك هنا لو حبيت'
  );

  static Future<bool> backupData() async {
    try {
      final account = await _googleSignIn.signInSilently() ?? await _googleSignIn.signIn();
      if (account == null) return false;

      final authHeaders = await account.authHeaders;
      final authenticateClient = GoogleAuthClient(authHeaders);
      final driveApi = drive.DriveApi(authenticateClient);

      final prefs = await SharedPreferences.getInstance();
      final Map<String, dynamic> allData = {};
      
      for (var key in prefs.getKeys()) {
        allData['pref_$key'] = prefs.get(key);
      }

      final boxes = ['wallets', 'customers', 'transactions', 'products', 'expenses', 'settings', 'net_cards'];
      for (var boxName in boxes) {
        if (Hive.isBoxOpen(boxName)) {
          final box = Hive.box(boxName);
          final map = <String, dynamic>{};
          for (var key in box.keys) { map[key.toString()] = box.get(key); }
          allData['box_$boxName'] = map;
        }
      }

      final fileContent = utf8.encode(jsonEncode(allData));
      final fileList = await driveApi.files.list(q: "name='fazlaka_backup.json' and trashed=false", spaces: 'appDataFolder');
      final drive.File file = drive.File()..name = 'fazlaka_backup.json'..parents = ['appDataFolder'];

      if (fileList.files != null && fileList.files!.isNotEmpty) {
        await driveApi.files.update(drive.File(), fileList.files!.first.id!, uploadMedia: drive.Media(Stream.value(fileContent), fileContent.length));
      } else {
        await driveApi.files.create(file, uploadMedia: drive.Media(Stream.value(fileContent), fileContent.length));
      }
      return true;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> restoreData() async {
    try {
      final account = await _googleSignIn.signInSilently() ?? await _googleSignIn.signIn();
      if (account == null) return false;

      final authHeaders = await account.authHeaders;
      final driveApi = drive.DriveApi(GoogleAuthClient(authHeaders));

      final fileList = await driveApi.files.list(q: "name='fazlaka_backup.json' and trashed=false", spaces: 'appDataFolder');
      if (fileList.files == null || fileList.files!.isEmpty) return false;

      final file = await driveApi.files.get(fileList.files!.first.id!, downloadOptions: drive.DownloadOptions.fullMedia) as drive.File;
      final media = file as drive.Media;
      final List<int> dataStore = [];
      await for (var data in media.stream) { dataStore.addAll(data); }

      final allData = jsonDecode(utf8.decode(dataStore)) as Map<String, dynamic>;
      final prefs = await SharedPreferences.getInstance();
      
      for (var entry in allData.entries) {
        if (entry.key.startsWith('pref_')) {
          String actualKey = entry.key.substring(5);
          if (entry.value is bool) await prefs.setBool(actualKey, entry.value);
          if (entry.value is int) await prefs.setInt(actualKey, entry.value);
          if (entry.value is double) await prefs.setDouble(actualKey, entry.value);
          if (entry.value is String) await prefs.setString(actualKey, entry.value);
        } else if (entry.key.startsWith('box_')) {
          String boxName = entry.key.substring(4);
          if (Hive.isBoxOpen(boxName)) {
            final box = Hive.box(boxName);
            await box.clear();
            final map = Map<String, dynamic>.from(entry.value);
            for (var k in map.keys) { await box.put(k, map[k]); }
          }
        }
      }
      return true;
    } catch (e) {
      return false;
    }
  }
}

class GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _client = http.Client();
  GoogleAuthClient(this._headers);
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) => _client.send(request..headers.addAll(_headers));
}
