import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';

// ... (نفس دوال parseTime و isExpiredReal اللي فوق)

class MikrotikService {
  Socket? _socket;
  List<int> _buf = [];

  Future<List<Map<String,String>>> run(String host, String user, String pass, String cmd, [List<String> args = const []]) async {
    _buf = [];
    try {
      // محاولة الاتصال
      _socket = await Socket.connect(host, 8728, timeout: const Duration(seconds: 5));
    } on SocketException catch (e) {
      throw Exception('تعذر الاتصال بالراوتر. تأكد من الواي فاي و IP.');
    }

    try {
      _socket!.listen((d) { _buf.addAll(d); });
      final chalHex = await _loginStep(user);
      
      List<int> hexToBytes(String hex) {
        final out = <int>[];
        for (int i = 0; i < hex.length; i += 2) out.add(int.parse(hex.substring(i, i + 2), radix: 16));
        return out;
      }
      
      final respHash = md5.convert([0, ...utf8.encode(pass), ...hexToBytes(chalHex)]).toString();
      await _send(['/login', '=name=$user', '=response=00$respHash']);
      
      final loginRes = await _readSentence();
      if (loginRes.any((m) => m['__type__'] == '!trap')) {
        throw Exception('يوزر أو باسورد الراوتر غلط');
      }
      
      await _send([cmd, ...args]);
      final result = await _readAll();
      return result;
    } catch (e) {
      rethrow; // نرمي الخطأ الحقيقي عشان يظهر في الشاشة
    } finally {
      try { await _socket?.close(); } catch (_) {}
      _socket = null;
      _buf = [];
    }
  }

  // ... (باقي الدوال زي _loginStep و _send و _readSentence و _readAll و _tryParse و disableExpiredUsers و deleteDisabledUsers زي ما هي)
}
