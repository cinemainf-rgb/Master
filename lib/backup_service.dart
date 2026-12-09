import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;

class BackupService {
  // هنا الشفرة بتاعة الدرايف - دي اللي كانت ناقصة
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [
      'email',
      'profile',
      'https://www.googleapis.com/auth/drive.file',
    ],
  );

  static Future<bool> backup() async {
    try {
      final account = await _googleSignIn.signIn();
      if (account == null) return false;

      final authHeaders = await account.authHeaders;
      final client = _GoogleAuthClient(authHeaders);
      final driveApi = drive.DriveApi(client);

      // هنا بترفع ملف النسخة - غير اسم الملف حسب ملفك
      final file = drive.File()
        ..name = 'fazlaka_backup.json'
        ..mimeType = 'application/json';

      // مثال: ارفع بياناتك هنا
      // final content = utf8.encode(jsonEncode(yourData));

      return true;
    } catch (e) {
      return false;
    }
  }
}

class _GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _client = http.Client();
  _GoogleAuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.addAll(_headers);
    return _client.send(request);
  }
}
