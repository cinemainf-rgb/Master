import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:hive/hive.dart';
import '../models/match_models.dart';

class ChannelsService {
  /// قاعدة بيانات أساسية للقنوات مع أقمارها (تُستخدم كـ Fallback)
  static const List<MatchChannel> _knownChannels = [
    MatchChannel(name: 'beIN Sports MENA 1', satellite: 'Nilesat', position: '7.0° West', isFree: false, frequency: '11823', polarity: 'V', symbolRate: '27500', quality: 'HD'),
    MatchChannel(name: 'beIN Sports MENA 2', satellite: 'Nilesat', position: '7.0° West', isFree: false, frequency: '11823', polarity: 'V', symbolRate: '27500', quality: 'HD'),
    MatchChannel(name: 'beIN Sports MENA 1', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'HD'),
    MatchChannel(name: 'beIN Sports MENA 2', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'HD'),
    MatchChannel(name: 'beIN Sports MENA 3', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'HD'),
    MatchChannel(name: 'beIN Sports MENA 4', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'HD'),
    MatchChannel(name: 'IRIB Varzesh', satellite: 'Badr', position: '26.0° East', isFree: true, frequency: '11881', polarity: 'V', symbolRate: '27500', quality: 'SD'),
    MatchChannel(name: 'Persiana Sport', satellite: 'Yahsat', position: '52.5° East', isFree: true, frequency: '11958', polarity: 'V', symbolRate: '27500', quality: 'HD'),
    MatchChannel(name: 'Dubai Sports 1', satellite: 'Nilesat', position: '7.0° West', isFree: true, frequency: '11785', polarity: 'V', symbolRate: '27500', quality: 'HD'),
    MatchChannel(name: 'Dubai Sports 2', satellite: 'Nilesat', position: '7.0° West', isFree: true, frequency: '11785', polarity: 'V', symbolRate: '27500', quality: 'HD'),
    MatchChannel(name: 'SSC 1', satellite: 'Arabsat', position: '26.0° East', isFree: false, frequency: '11411', polarity: 'H', symbolRate: '30000', quality: 'HD'),
    MatchChannel(name: 'Arena Sport 1', satellite: 'Eutelsat', position: '16.0° East', isFree: false, frequency: '10720', polarity: 'H', symbolRate: '27500', quality: 'HD'),
    MatchChannel(name: 'Canal+ Sport', satellite: 'Astra', position: '19.2° East', isFree: false, frequency: '11817', polarity: 'V', symbolRate: '29700', quality: 'HD'),
    MatchChannel(name: 'Sky Sports Premier League', satellite: 'Astra', position: '28.2° East', isFree: false, frequency: '12012', polarity: 'V', symbolRate: '27500', quality: 'HD'),
  ];

  /// خريطة دوري → قنوات محتملة (تُستخدم كـ fallback ذكي)
  static const Map<String, List<String>> _leagueChannelHints = {
    'eng.1': ['beIN Sports MENA 1', 'beIN Sports MENA 2', 'Sky Sports Premier League'],
    'esp.1': ['beIN Sports MENA 1', 'beIN Sports MENA 2'],
    'ita.1': ['beIN Sports MENA 3', 'beIN Sports MENA 4'],
    'ger.1': ['beIN Sports MENA 4', 'beIN Sports MENA 5'],
    'fra.1': ['beIN Sports MENA 2', 'beIN Sports MENA 6'],
    'uefa.champions': ['beIN Sports MENA 1', 'beIN Sports MENA 2', 'beIN Sports MENA 3'],
    'uefa.europa': ['beIN Sports MENA 4', 'beIN Sports MENA 5'],
  };

  static Future<List<MatchChannel>> fetchChannelsForMatch(LiveMatch match) async {
    final cacheKey = 'channels_${match.id}';
    final box = Hive.box('channels_cache');
    final cached = box.get(cacheKey);
    if (cached != null) {
      return (jsonDecode(cached as String) as List)
          .map((j) => _channelFromJson(j as Map<String, dynamic>))
          .toList();
    }

    // 1) نحاول نجيب من fixturessat blogspot
    final scraped = await _tryFetchFromFixtureSat(match);
    if (scraped.isNotEmpty) {
      await box.put(cacheKey, jsonEncode(scraped.map(_channelToJson).toList()));
      return scraped;
    }

    // 2) Fallback: hints حسب الدوري
    final hints = _leagueChannelHints[match.leagueId] ?? [];
    final fallback = _knownChannels
        .where((c) => hints.any((h) => c.name == h))
        .toList();

    if (fallback.isNotEmpty) {
      await box.put(cacheKey, jsonEncode(fallback.map(_channelToJson).toList()));
      return fallback;
    }

    return [];
  }

  /// محاولة Scraping من fixturessat blogspot
  static Future<List<MatchChannel>> _tryFetchFromFixtureSat(LiveMatch match) async {
    try {
      final url = Uri.parse('https://fixturessat.blogspot.com/');
      final res = await http.get(url).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return [];
      final body = res.body;

      // بحث بسيط عن اسم الفريقين + استخراج القنوات القريبة
      final homeWord = match.homeTeam.split(' ').first;
      final awayWord = match.awayTeam.split(' ').first;

      final homeIdx = body.toLowerCase().indexOf(homeWord.toLowerCase());
      final awayIdx = body.toLowerCase().indexOf(awayWord.toLowerCase());
      if (homeIdx == -1 || awayIdx == -1) return [];

      // نأخذ مقطع من HTML حول الماتش
      final start = (homeIdx < awayIdx ? homeIdx : awayIdx) - 200;
      final end = (homeIdx > awayIdx ? homeIdx : awayIdx) + 800;
      final snippet = body.substring(start.clamp(0, body.length), end.clamp(0, body.length));

      final channelNames = RegExp(r'(beIN[^<"]+|IRIB[^<"]+|Arena[^<"]+|Dubai Sports[^<"]+|SSC[^<"]+|Canal\+[^<"]+|Sky Sports[^<"]+|Persiana[^<"]+)')
          .allMatches(snippet)
          .map((m) => m.group(0)!.trim())
          .toSet()
          .take(6)
          .toList();

      final result = <MatchChannel>[];
      for (final cn in channelNames) {
        final known = _knownChannels.firstWhere(
          (c) => c.name.toLowerCase().contains(cn.toLowerCase()) ||
                 cn.toLowerCase().contains(c.name.toLowerCase()),
          orElse: () => MatchChannel(
            name: cn, satellite: 'Nilesat', position: '7.0° West',
            isFree: false,
          ),
        );
        result.add(known);
      }
      return result;
    } catch (_) {
      return [];
    }
  }

  static Map<String, dynamic> _channelToJson(MatchChannel c) => {
    'name': c.name, 'sat': c.satellite, 'pos': c.position, 'free': c.isFree,
    'freq': c.frequency, 'pol': c.polarity, 'sr': c.symbolRate, 'q': c.quality,
  };

  static MatchChannel _channelFromJson(Map<String, dynamic> j) => MatchChannel(
    name: j['name'], satellite: j['sat'], position: j['pos'], isFree: j['free'],
    frequency: j['freq'], polarity: j['pol'], symbolRate: j['sr'], quality: j['q'],
  );
}
