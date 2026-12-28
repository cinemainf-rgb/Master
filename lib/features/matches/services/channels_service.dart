import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/match_models.dart';

class BroadcastInfo {
  final String? commentator;
  final String? tvChannel;
  const BroadcastInfo({this.commentator, this.tvChannel});
}

class ChannelsService {
  static String? _goalSatHtml;
  static DateTime? _goalSatAt;
  static String? _koooraHtml;
  static DateTime? _koooraAt;

  static const _headers = {
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 Chrome/120 Mobile Safari/537.36',
    'Accept-Language': 'en,ar;q=0.8',
  };

  // الأقمار اللي تهمك بس، بالموقع
  static const Map<String, String> _sats = {
    '7.0w': 'Nilesat',
    '26.0e': 'Badr',
    '25.5e': 'Eshail',
    '16.0e': 'Eutelsat 16',
    '13.0e': 'Hotbird',
    '4.0w': 'Amos',
    '1.9e': 'BulgariaSat',
    '19.2e': 'Astra 19.2',
    '23.5e': 'Astra 23.5',
    '28.2e': 'Astra 28.2',
    '30.0w': 'Hispasat',
    '42.0e': 'Turksat',
    '5.0w': 'Eutelsat 5W',
  };

  static Future<String?> _fetch(String url, bool goalSat) async {
    final cached = goalSat ? _goalSatHtml : _koooraHtml;
    final at = goalSat ? _goalSatAt : _koooraAt;
    if (cached != null &&
        at != null &&
        DateTime.now().difference(at).inMinutes < 30) {
      return cached;
    }
    try {
      final res = await http
          .get(Uri.parse(url), headers: _headers)
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return cached;
      if (goalSat) {
        _goalSatHtml = res.body;
        _goalSatAt = DateTime.now();
      } else {
        _koooraHtml = res.body;
        _koooraAt = DateTime.now();
      }
      return res.body;
    } catch (_) {
      return cached;
    }
  }

  static String _norm(String s) {
    var t = s.toLowerCase();
    const acc = {
      'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'é': 'e', 'è': 'e',
      'ê': 'e', 'í': 'i', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ú': 'u',
      'ü': 'u', 'ö': 'o', 'ä': 'a', 'ç': 'c', 'ñ': 'n', 'ş': 's',
      'ğ': 'g', 'ı': 'i', '&amp;': 'and', '&': 'and',
    };
    acc.forEach((k, v) => t = t.replaceAll(k, v));
    t = t.replaceAll(RegExp(r'[^a-z0-9 ]'), ' ');
    t = t.replaceAll(
        RegExp(r'\b(fc|cf|sc|ac|afc|club|de|the)\b'), ' ');
    return t.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static String _core(String team) {
    final words = _norm(team).split(' ').where((w) => w.length > 2).toList();
    return words.isEmpty ? _norm(team) : words.first;
  }

  static Future<List<MatchChannel>> fetchChannelsForMatch(
      LiveMatch match) async {
    final html = await _fetch('https://goalsat.com/', true);
    if (html == null) return [];

    final plain = _norm(_stripTags(html));
    final home = _core(match.homeTeam);
    final away = _core(match.awayTeam);

    var start = -1;
    var searchFrom = 0;
    while (true) {
      final i = plain.indexOf(home, searchFrom);
      if (i < 0) break;
      final windowEnd = (i + 300).clamp(0, plain.length);
      if (plain.substring(i, windowEnd).contains(away)) {
        start = i;
        break;
      }
      searchFrom = i + home.length;
    }
    if (start < 0) return [];

    // جزء الماتش لحد بداية الماتش اللي بعده
    var end = plain.indexOf('upcoming', start + home.length + 10);
    // أول upcoming بعد الفريقين هي بتاعة الماتش ده، اللي بعدها بداية غيره
    if (end > 0) {
      final next = plain.indexOf('upcoming', end + 8);
      // القنوات بعد upcoming، فخد لحد قبل ماتش تاني بمسافة معقولة
      end = next > 0 ? next : (start + 4000).clamp(0, plain.length);
    } else {
      end = (start + 4000).clamp(0, plain.length);
    }
    final seg = plain.substring(start, end.clamp(start, plain.length));

    // أسماء القنوات من نصوص alt في الصفحة الأصلية
    final names = <String>[];
    final homeRaw = match.homeTeam.split(' ').first;
    final rawIdx = html.toLowerCase().indexOf(homeRaw.toLowerCase());
    if (rawIdx >= 0) {
      final rawSeg = html.substring(
          rawIdx, (rawIdx + 12000).clamp(0, html.length));
      for (final m in RegExp(r'alt="([^"]{3,60})"').allMatches(rawSeg)) {
        final n = m.group(1)!.trim();
        if (_looksLikeChannel(n) && !names.contains(n)) names.add(n);
      }
    }

    final out = <MatchChannel>[];
    final seen = <String>{};
    final satRe = RegExp(
        r'([0-9]{1,2}\.[0-9])\s*([ew])\b[^0-9]{0,40}?frequency\s*([0-9]{2}\.[0-9]{3})\s*([hv])\s*sr\s*([0-9]{4,5})');
    var idx = 0;
    for (final m in satRe.allMatches(seg)) {
      final posKey = '${m.group(1)}${m.group(2)}';
      final satName = _sats[posKey];
      if (satName == null) continue;
      final freq = '${m.group(3)} ${m.group(4)!.toUpperCase()} ${m.group(5)}';
      final chName = idx < names.length ? names[idx] : satName;
      idx++;
      final key = '$chName|$satName|$freq';
      if (!seen.add(key)) continue;
      out.add(MatchChannel(
        name: chName,
        satellite: satName,
        position:
            '${m.group(1)}° ${m.group(2) == 'e' ? 'East' : 'West'}',
        isFree: _isFree(chName),
        channels: [chName],
        frequency: freq,
        logoColor: _colorFor(chName),
        logoText: _logoText(chName),
      ));
    }
    return out;
  }

  static bool _looksLikeChannel(String n) {
    final t = n.toLowerCase();
    const keys = [
      'sport', 'bein', 'arena', 'sky', 'dazn', 'canal', 'nova',
      'klub', 'tring', 'supersport', 'ssc', 'on sport', 'trt',
      'diema', 'max sport', 'movistar', 'viaplay', 'tnt', 'espn',
      'arryadia', 'watania', 'dubai', 'abu dhabi', 'sharjah',
    ];
    return keys.any(t.contains);
  }

  static bool _isFree(String n) {
    final t = n.toLowerCase();
    return t.contains('trt') ||
        t.contains('arryadia') ||
        t.contains('watania') ||
        t.contains('dubai') ||
        t.contains('abu dhabi') ||
        t.contains('sharjah') ||
        t.contains('on sport');
  }

  static Color _colorFor(String n) {
    final t = n.toLowerCase();
    if (t.contains('bein')) return const Color(0xFF5E35B1);
    if (t.contains('arena')) return const Color(0xFF283593);
    if (t.contains('super')) return const Color(0xFF0277BD);
    if (t.contains('tring')) return const Color(0xFFC62828);
    if (t.contains('on sport')) return const Color(0xFF111111);
    if (t.contains('ssc')) return const Color(0xFF00695C);
    if (t.contains('sky')) return const Color(0xFF001E62);
    if (t.contains('canal')) return const Color(0xFF111111);
    return const Color(0xFF0B3D3A);
  }

  static String _logoText(String n) {
    final t = n.toLowerCase();
    if (t.contains('bein')) return 'beIN';
    if (t.contains('arena')) return 'ARENA';
    if (t.contains('tring')) return 'TRING';
    if (t.contains('super')) return 'SS';
    if (t.contains('on sport')) return 'ON';
    if (t.contains('ssc')) return 'SSC';
    final w = n.split(' ').first;
    return w.length > 6 ? w.substring(0, 6).toUpperCase() : w.toUpperCase();
  }

  static String _stripTags(String html) {
    var t = html.replaceAll(
        RegExp(r'<script[^>]*>.*?</script>', dotAll: true), ' ');
    t = t.replaceAll(RegExp(r'<style[^>]*>.*?</style>', dotAll: true), ' ');
    t = t.replaceAll(RegExp(r'<[^>]+>'), ' ');
    return t.replaceAll('&nbsp;', ' ');
  }

  // ===== المعلق والقناة العربية =====
  static const Map<String, String> _ar = {
    'al ahly': 'الأهلي', 'al ittihad': 'الاتحاد', 'zamalek': 'الزمالك',
    'el gouna': 'الجونة', 'ghazl': 'غزل المحلة',
    'al mokawloon': 'المقاولون', 'abu qir': 'أبو قير',
    'el qanah': 'القناة', 'petrojet': 'بتروجيت', 'zed': 'زد',
    'smouha': 'سموحة', 'pyramids': 'بيراميدز', 'ceramica': 'سيراميكا',
    'el geish': 'طلائع الجيش', 'ismaily': 'الإسماعيلي',
    'al masry': 'المصري', 'enppi': 'إنبي', 'pharco': 'فاركو',
    'porto': 'بورتو', 'benfica': 'بنفيكا', 'sporting': 'سبورتينغ',
    'real madrid': 'ريال مدريد', 'barcelona': 'برشلونة',
    'manchester city': 'مانشستر سيتي',
    'manchester united': 'مانشستر يونايتد',
    'liverpool': 'ليفربول', 'arsenal': 'أرسنال', 'chelsea': 'تشيلسي',
    'bayern': 'بايرن', 'paris': 'باريس', 'inter': 'إنتر',
    'milan': 'ميلان', 'juventus': 'يوفنتوس', 'napoli': 'نابولي',
  };

  static String? _arabicName(String team) {
    final n = _norm(team);
    for (final e in _ar.entries) {
      if (n.contains(e.key)) return e.value;
    }
    return null;
  }

  static Future<BroadcastInfo> fetchBroadcastInfo(LiveMatch match) async {
    final homeAr = _arabicName(match.homeTeam);
    final awayAr = _arabicName(match.awayTeam);
    if (homeAr == null || awayAr == null) return const BroadcastInfo();

    final html = await _fetch('https://www.kooora.com/', false);
    if (html == null) return const BroadcastInfo();
    final text = _stripTags(html).replaceAll(RegExp(r'\s+'), ' ');

    var from = 0;
    while (true) {
      final i = text.indexOf(homeAr, from);
      if (i < 0) break;
      final seg = text.substring(i, (i + 400).clamp(0, text.length));
      if (seg.contains(awayAr)) {
        String? channel;
        for (final c in [
          'أون سبورت بلس', 'أون سبورت ماكس', 'أون سبورت 1',
          'أون سبورت', 'beIN Sports', 'SSC', 'الرياضية المغربية',
        ]) {
          if (seg.contains(c)) {
            channel = c;
            break;
          }
        }
        String? commentator;
        final cm = RegExp(r'المعلق[:\s]*([\u0600-\u06FF]+ [\u0600-\u06FF]+)')
            .firstMatch(seg);
        if (cm != null) commentator = cm.group(1);
        return BroadcastInfo(commentator: commentator, tvChannel: channel);
      }
      from = i + homeAr.length;
    }
    return const BroadcastInfo();
  }
}
