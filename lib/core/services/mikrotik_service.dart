import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';

int parseTime(String s) {
  if (s.isEmpty) return 0;
  if (s.contains(':')) {
    int days = 0;
    String rest = s;
    if (s.contains('d')) {
      final parts = s.split('d');
      days = int.tryParse(parts[0]) ?? 0;
      rest = parts.length > 1 ? parts[1] : '0:0:0';
    }
    final p = rest.split(':');
    int h = 0, m = 0, sec = 0;
    if (p.length == 3) { h = int.tryParse(p[0]) ?? 0; m = int.tryParse(p[1]) ?? 0; sec = int.tryParse(p[2]) ?? 0; }
    else if (p.length == 2) { m = int.tryParse(p[0]) ?? 0; sec = int.tryParse(p[1]) ?? 0; }
    return days * 86400 + h * 3600 + m * 60 + sec;
  }
  int total = 0;
  final reg = RegExp(r'(\d+)([dhms])');
  for (final m in reg.allMatches(s)) {
    final v = int.tryParse(m.group(1) ?? '0') ?? 0;
    final u = m.group(2);
    if (u == 'd') total += v * 86400;
    if (u == 'h') total += v * 3600;
    if (u == 'm') total += v * 60;
    if (u == 's') total += v;
  }
  if (total == 0) total = int.tryParse(s) ?? 0;
  return total;
}

int daysForProfile(String p) {
  if (p == '20') return 3;
  if (p == '50') return 15;
  if (p == '100') return 30;
  if (p == '200') return 30;
  return 30;
}

String quotaFor(String p) => p == '20' ? '2' : p == '50' ? '8' : p == '100' ? '20' : p == '200' ? '45' : '2';
String bytesFor(String p) => p == '20' ? '2147483648' : p == '50' ? '8589934592' : p == '100' ? '21474836480' : p == '200' ? '48318382080' : '2147483648';

bool isExpiredReal(Map<String,String> u) {
  final profile = u['profile'] ?? '';
  final days = daysForProfile(profile);
  final comment = u['comment'] ?? '';
  if (comment.contains('created:')) {
    try {
      final dateStr = comment.split('created:')[1].split(' ')[0].split('|')[0].trim();
      final created = DateTime.parse(dateStr);
      final diffDays = DateTime.now().difference(created).inDays;
      if (diffDays >= days) return true;
      return false;
    } catch (_) {}
  }
  final limitTime = u['limit-uptime'] ?? '';
  final up = u['uptime'] ?? '';
  if (limitTime.isNotEmpty) {
    final limitSec = parseTime(limitTime);
    final upSec = parseTime(up);
    if (limitSec > 0 && upSec >= limitSec) return true;
  }
  final limitBytesStr = u['limit-bytes-total'] ?? '';
  if (limitBytesStr.isNotEmpty) {
    final limitBytes = int.tryParse(limitBytesStr) ?? 0;
    final inBytes = int.tryParse(u['bytes-in'] ?? '0') ?? 0;
    final outBytes = int.tryParse(u['bytes-out'] ?? '0') ?? 0;
    if (limitBytes > 0 && (inBytes + outBytes) >= limitBytes) return true;
  }
  return false;
}

int remainingDays(Map<String,String> u) {
  final profile = u['profile'] ?? '';
  final days = daysForProfile(profile);
  final comment = u['comment'] ?? '';
  if (comment.contains('created:')) {
    try {
      final dateStr = comment.split('created:')[1].split(' ')[0].split('|')[0].trim();
      final created = DateTime.parse(dateStr);
      final diff = DateTime.now().difference(created).inDays;
      final left = days - diff;
      return left < 0 ? 0 : left;
    } catch (_) { return days; }
  }
  return days;
}

class MikrotikService {
  Socket? _socket;
  List<int> _buf = [];

  Future<List<Map<String,String>>> run(String host, String user, String pass, String cmd, [List<String> args = const []]) async {
    _buf = [];
    try {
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
      rethrow; 
    } finally {
      try { await _socket?.close(); } catch (_) {}
      _socket = null;
      _buf = [];
    }
  }

  Future<String> _loginStep(String user) async {
    await _send(['/login', '=name=$user']);
    final res = await _readSentence();
    for (final m in res) { if (m.containsKey('ret')) return m['ret']!; }
    throw Exception('no challenge');
  }

  Future<void> _send(List<String> words) async {
    final out = <int>[];
    for (final w in words) {
      final b = utf8.encode(w);
      if (b.length < 0x80) { out.add(b.length); }
      else if (b.length < 0x4000) { out.add(0x80 | (b.length >> 8)); out.add(b.length & 0xFF); }
      else { out.add(0xC0 | (b.length >> 16)); out.add((b.length >> 8) & 0xFF); out.add(b.length & 0xFF); }
      out.addAll(b);
    }
    out.add(0);
    _socket!.add(out);
    await _socket!.flush();
  }

  Future<List<Map<String,String>>> _readSentence() async {
    while (true) {
      final parsed = _tryParse();
      if (parsed != null) return parsed;
      await Future.delayed(const Duration(milliseconds: 20));
    }
  }

  Future<List<Map<String,String>>> _readAll() async {
    final all = <Map<String,String>>[];
    while (true) {
      final s = await _readSentence();
      all.addAll(s);
      if (s.any((m) => m['__type__'] == '!done')) break;
    }
    return all;
  }

  List<Map<String,String>>? _tryParse() {
    int pos = 0;
    final result = <Map<String,String>>[];
    var cur = <String,String>{};
    while (pos < _buf.length) {
      int len = _buf[pos]; pos++;
      if (len == 0) {
        if (cur.isNotEmpty) { result.add(cur); cur = <String,String>{}; }
        _buf = _buf.sublist(pos);
        return result;
      }
      if ((len & 0x80) != 0) {
        if ((len & 0xC0) == 0x80) { if (pos >= _buf.length) return null; len = ((len & 0x3F) << 8) | _buf[pos]; pos++; }
        else if ((len & 0xE0) == 0xC0) { if (pos + 1 >= _buf.length) return null; len = ((len & 0x1F) << 16) | (_buf[pos] << 8) | _buf[pos+1]; pos += 2; }
        else return null;
      }
      if (pos + len > _buf.length) return null;
      final word = utf8.decode(_buf.sublist(pos, pos + len), allowMalformed: true);
      pos += len;
      if (word.startsWith('!')) { if (cur.isNotEmpty) { result.add(cur); cur = <String,String>{}; } cur['__type__'] = word; }
      else if (word.startsWith('=')) {
        final eq = word.indexOf('=', 1);
        if (eq > 0) cur[word.substring(1, eq)] = word.substring(eq + 1);
      } else if (word.startsWith('.')) {
        final eq = word.indexOf('=');
        if (eq > 0) cur[word.substring(0, eq)] = word.substring(eq + 1);
      }
    }
    return null;
  }

  Future<int> disableExpiredUsers(String host, String user, String pass) async {
    int disabled = 0;
    try {
      final users = await run(host, user, pass, '/ip/hotspot/user/print');
      for (final u in users) {
        if (!isExpiredReal(u)) continue;
        if ((u['disabled'] ?? 'false') == 'true') continue;
        final id = u['.id'] ?? '';
        if (id.isNotEmpty) {
          await run(host, user, pass, '/ip/hotspot/user/set', ['=numbers=$id', '=disabled=yes']);
          disabled++;
        }
      }
    } catch (_) {}
    return disabled;
  }

  Future<int> deleteDisabledUsers(String host, String user, String pass) async {
    int deleted = 0;
    try {
      final users = await run(host, user, pass, '/ip/hotspot/user/print');
      for (final u in users) {
        final isDis = (u['disabled'] ?? 'false') == 'true';
        if (!isDis) continue;
        final id = u['.id'] ?? '';
        if (id.isNotEmpty) {
          await run(host, user, pass, '/ip/hotspot/user/remove', ['=numbers=$id']);
          deleted++;
        }
      }
    } catch (_) {}
    return deleted;
  }
}
