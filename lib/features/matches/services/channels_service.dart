import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;
import '../models/match_models.dart';

class ChannelsService {
  static const _cachePrefix = 'channels_v5_';
  static const _ttlHours = 3;

  static const Map<String, List<String>> _teamAliases = {
    'chelsea': ['chelsea', 'تشيلسي', 'تشلسي', 'تشيلسى'],
    'coventry': ['coventry', 'كوفنتري', 'كوفنتري سيتي'],
    'tottenham': ['tottenham', 'spurs', 'توتنهام', 'توتنهام هوتسبير'],
    'bournemouth': ['bournemouth', 'بورنموث'],
    'arsenal': ['arsenal', 'أرسنال', 'ارسنال'],
    'liverpool': ['liverpool', 'ليفربول'],
    'manchester united': ['manchester united', 'man utd', 'مانشستر يونايتد', 'مان يونايتد'],
    'manchester city': ['manchester city', 'man city', 'مانشستر سيتي', 'مان سيتي'],
    'real madrid': ['real madrid', 'ريال مدريد'],
    'barcelona': ['barcelona', 'barca', 'برشلونة', 'برشلونه'],
    'atletico madrid': ['atletico', 'أتلتيكو', 'اتليتكو'],
    'bayern munich': ['bayern', 'بايرن', 'بايرن ميونخ'],
    'borussia dortmund': ['dortmund', 'دورتموند'],
    'juventus': ['juventus', 'يوفنتوس', 'يوفي'],
    'inter': ['inter milan', 'internazionale', 'إنتر', 'انتر'],
    'ac milan': ['ac milan', 'ميلان'],
    'napoli': ['napoli', 'نابولي'],
    'psg': ['psg', 'paris saint', 'باريس سان جيرمان', 'باريس'],
    'newcastle': ['newcastle', 'نيوكاسل'],
    'aston villa': ['aston villa', 'أستون فيلا'],
    'west ham': ['west ham', 'وست هام'],
    'brighton': ['brighton', 'برايتون'],
    'everton': ['everton', 'إيفرتون'],
    'fulham': ['fulham', 'فولهام'],
    'crystal palace': ['crystal palace', 'كريستال بالاس'],
    'wolves': ['wolves', 'ولفرهامبتون'],
    'nottingham': ['nottingham', 'نوتينجهام', 'نوتنجهام'],
    'brentford': ['brentford', 'برينتفورد'],
    'leicester': ['leicester', 'ليستر'],
    'leeds': ['leeds', 'ليدز'],
    'southampton': ['southampton', 'ساوثهامبتون'],
    'burnley': ['burnley', 'بيرنلي'],
    'sheffield': ['sheffield', 'شيفيلد'],
    'sunderland': ['sunderland', 'سندرلاند'],
    'zamalek': ['zamalek', 'الزمالك'],
    'pyramids': ['pyramids', 'بيراميدز'],
    'al ahly': ['al ahly', 'الأهلي', 'الاهلي'],
    'enppi': ['enppi', 'إنبي', 'انبي'],
  };

  static MatchChannel _ch(String name, String sat, String pos, bool free,
          String freq, String pol, String sr, String q, Color color, String logo) =>
      MatchChannel(name: name, satellite: sat, position: pos, isFree: free,
          frequency: freq, polarity: pol, symbolRate: sr, quality: q,
          logoColor: color, logoText: logo);

  static final List<MatchChannel> _knownChannels = [
    _ch('【entity-beIN¦canonical_name=beIN】 Sports MENA 1', 'Nilesat', '7.0° West', false, '11823', 'V', '27500', 'HD', const Color(0xFF5E35B1), '【entity-beIN¦canonical_name=beIN】\n1'),
    _ch('【entity-beIN¦canonical_name=beIN】 Sports MENA 2', 'Nilesat', '7.0° West', false, '11823', 'V', '27500', 'HD', const Color(0xFF5E35B1), '【entity-beIN¦canonical_name=beIN】\n2'),
    _ch('【entity-beIN¦canonical_name=beIN】 XTRA 1', 'Nilesat', '7.0° West', true, '12604', 'H', '27500', 'HD', const Color(0xFF7B1FA2), 'XTRA\n1'),
    _ch('【entity-beIN¦canonical_name=beIN】 XTRA 2', 'Nilesat', '7.0° West', true, '12604', 'H', '27500', 'HD', const Color(0xFF7B1FA2), 'XTRA\n2'),
    _ch('ON Sport 1', 'Nilesat', '7.0° West', true, '11785', 'H', '27500', 'HD', const Color(0xFFC62828), 'ON\n1'),
    _ch('ON Sport Max', 'Nilesat', '7.0° West', true, '11785', 'H', '27500', 'HD', const Color(0xFFC62828), 'ON\nMAX'),
    _ch('Dubai Sports 1', 'Nilesat', '7.0° West', true, '11785', 'V', '27500', 'HD', const Color(0xFF00897B), 'DUBAI\n1'),
    _ch('AD Sports 1', 'Nilesat', '7.0° West', true, '12091', 'V', '27500', 'HD', const Color(0xFFD32F2F), 'AD\n1'),
    _ch('Al Kass 1', 'Nilesat', '7.0° West', true, '11938', 'V', '27500', 'HD', const Color(0xFF6A1B9A), 'KASS\n1'),
    _ch('【entity-Al Ahly TV¦canonical_name=Al Ahly TV】', 'Nilesat', '7.0° West', true, '11843', 'H', '27500', 'SD', const Color(0xFFB71C1C), 'AHLY'),
    _ch('【entity-MBC Action¦canonical_name=MBC Action】', 'Nilesat', '7.0° West', true, '11258', 'H', '27500', 'HD', const Color(0xFFE65100), 'MBC\nACT'),
    for (int i = 1; i <= 7; i++)
      _ch('【entity-beIN¦canonical_name=beIN】 Sports MENA $i', 'Badr', '26.0° East', false, '11547', 'H', '27500', 'HD', const Color(0xFF5E35B1), '【entity-beIN¦canonical_name=beIN】\n$i'),
    for (int i = 1; i <= 3; i++)
      _ch('【entity-beIN¦canonical_name=beIN】 Sports Premium $i', 'Badr', '26.0° East', false, '11547', 'H', '27500', 'FHD', const Color(0xFF4A148C), '【entity-beIN¦canonical_name=beIN】\nPRE$i'),
    _ch('【entity-beIN¦canonical_name=beIN】 Sports English 1', 'Badr', '26.0° East', false, '11547', 'H', '27500', 'HD', const Color(0xFF4527A0), '【entity-beIN¦canonical_name=beIN】\nEN1'),
    _ch('SSC 1', 'Badr', '26.0° East', true, '11411', 'H', '30000', 'HD', const Color(0xFF00695C), 'SSC\n1'),
    _ch('SSC Extra 1', 'Badr', '26.0° East', false, '11411', 'H', '30000', 'HD', const Color(0xFF004D40), 'SSC\nEX1'),
    _ch('KSA Sports 1', 'Badr', '26.0° East', true, '11270', 'V', '27500', 'HD', const Color(0xFF2E7D32), 'KSA\n1'),
    _ch('IRIB Varzesh', 'Badr', '26.0° East', true, '11881', 'V', '27500', 'HD', const Color(0xFF1565C0), 'IRIB\nVAR'),
    // يوتلسات 16: سوبر سبورت ألبانيا + ترينج
    for (int i = 1; i <= 6; i++)
      _ch('SuperSport Albania $i', 'Eutelsat 16', '16.0° East', false, '10845', 'H', '30000', 'HD', const Color(0xFF0277BD), 'SS AL\n$i'),
    for (int i = 1; i <= 4; i++)
      _ch('Tring Sport $i', 'Eutelsat 16', '16.0° East', false, '11262', 'H', '30000', 'HD', const Color(0xFF6A1B9A), 'TRING\n$i'),
    for (final i in [1, 2, 3, 4, 6])
      _ch('Arena Sport $i', 'Eutelsat 16', '16.0° East', false, '10720', 'H', '27500', 'HD', const Color(0xFF283593), 'ARENA\n$i'),
    _ch('Sport Klub 1', 'Eutelsat 16', '16.0° East', false, '11554', 'V', '30000', 'HD', const Color(0xFF37474F), 'SK\n1'),
    _ch('Sport 1 Hungary', 'Amos', '4.0° West', false, '10723', 'V', '30000', 'HD', const Color(0xFF1565C0), 'SPORT\n1'),
    _ch('Sport 2 Hungary', 'Amos', '4.0° West', false, '10723', 'V', '30000', 'HD', const Color(0xFF1565C0), 'SPORT\n2'),
    for (int i = 1; i <= 4; i++)
      _ch('Max Sport $i', 'BulgariaSat', '1.9° East', false, '12380', 'H', '30000', 'HD', const Color(0xFFAD1457), 'MAX\n$i'),
    _ch('Diema Sport 1', 'BulgariaSat', '1.9° East', false, '12456', 'H', '30000', 'HD', const Color(0xFF00695C), 'DIEMA\n1'),
    _ch('Diema Sport 2', 'BulgariaSat', '1.9° East', false, '12456', 'H', '30000', 'HD', const Color(0xFF00695C), 'DIEMA\n2'),
    _ch('Sky Sport Serie A', 'Hotbird', '13.0° East', false, '11958', 'V', '27500', 'HD', const Color(0xFF001E62), 'SKY\nITA'),
    _ch('Nova Sport 1', 'Hotbird', '13.0° East', false, '12054', 'H', '27500', 'HD', const Color(0xFF00695C), 'NOVA\n1'),
    _ch('Sky Sports Premier League', 'Astra', '28.2° East', false, '12012', 'V', '27500', 'HD', const Color(0xFF001E62), 'SKY\nPL'),
    _ch('Sky Sports Main Event', 'Astra', '28.2° East', false, '12110', 'H', '27500', 'HD', const Color(0xFF001E62), 'SKY\nME'),
    _ch('TNT Sports 1', 'Astra', '28.2° East', false, '11426', 'V', '27500', 'HD', const Color(0xFF000000), 'TNT\n1'),
    _ch('Sky Sport 【entity-Bundesliga¦canonical_name=Bundesliga】', 'Astra', '19.2° East', false, '11720', 'H', '27500', 'HD', const Color(0xFF001E62), 'SKY\nBUN'),
    _ch('【entity-Canal+ Sport¦canonical_name=Canal+ Sport】', 'Astra', '19.2° East', false, '11817', 'V', '29700', 'HD', const Color(0xFF111111), 'C+'),
    _ch('【entity-Canal+ Foot¦canonical_name=Canal+ Foot】', 'Astra', '19.2° East', false, '12012', 'V', '29700', 'HD', const Color(0xFF111111), 'C+\nFOOT'),
    _ch('DAZN 1 España', 'Astra', '19.2° East', false, '10788', 'V', '22000', 'HD', const Color(0xFF111111), 'DAZN\nES'),
    _ch('【entity-Movistar¦canonical_name=Movistar+】+ LaLiga', 'Astra', '19.2° East', false, '10788', 'V', '22000', 'HD', const Color(0xFF00A8E8), 'M+\nLAL'),
    _ch('Persiana Sport', 'Yahsat', '52.5° East', true, '11958', 'V', '27500', 'HD', const Color(0xFF004D40), 'PERS\nSPORT'),
  ];

  static Future<List<MatchChannel>> fetchChannelsForMatch(LiveMatch match) async {
    final box = Hive.box('channels_cache');
    final cacheKey = '$_cachePrefix${match.id}';
    final cached = _readCache(box, cacheKey);
    if (cached != null) return cached;
    final all = <MatchChannel>[];
    try {
      final results = await Future.wait([_fetchFromR1tec(match), _fetchFromBloggerFeed(match)]);
      for (final list in results) { all.addAll(list); }
    } catch (_) {}
    all.addAll(_leagueCoreChannels(match));
    var result = _sortByPriority(_dedupe(all));
    if (result.isEmpty) {
      final stale = _readCache(box, cacheKey, ignoreTtl: true);
      if (stale != null) return stale;
      result = _sortByPriority(_dedupe(_leagueCoreChannels(match)));
    }
    if (result.isNotEmpty) {
      await box.put(cacheKey, jsonEncode({'ts': DateTime.now().millisecondsSinceEpoch, 'channels': result.map(_channelToJson).toList()}));
    }
    return result;
  }

  static List<MatchChannel> _byNames(List<String> names) =>
      _knownChannels.where((c) => names.contains(c.name)).toList();

  static List<MatchChannel> _leagueCoreChannels(LiveMatch match) {
    switch (match.leagueId) {
      case 'eng.1': case 'eng.fa': case 'eng.league_cup': case 'eng.2':
        return _byNames(['【entity-beIN Sports MENA 1¦canonical_name=beIN】', '【entity-beIN Sports Premium 1¦canonical_name=beIN】', '【entity-beIN Sports English 1¦canonical_name=beIN】',
          'SuperSport Albania 1', 'SuperSport Albania 2', 'Arena Sport 1', 'Sport 1 Hungary',
          'Diema Sport 1', 'Sky Sports Premier League', 'Sky Sports Main Event', '【entity-Canal+ Foot¦canonical_name=Canal+ Foot】']);
      case 'esp.1':
        return _byNames(['【entity-beIN Sports MENA 1¦canonical_name=beIN】', '【entity-beIN Sports MENA¦canonical_name=beIN】 2', 'SuperSport Albania 1',
          'Arena Sport 2', '【entity-Movistar¦canonical_name=Movistar+】+ LaLiga', 'DAZN 1 España']);
      case 'ita.1':
        return _byNames(['【entity-beIN Sports MENA¦canonical_name=beIN】 3', 'Tring Sport 1', 'SuperSport Albania 3',
          'Arena Sport 3', 'Sky Sport Serie A']);
      case 'ger.1':
        return _byNames(['【entity-beIN Sports MENA¦canonical_name=beIN】 4', 'Tring Sport 2', 'SuperSport Albania 4',
          'Sky Sport 【entity-Bundesliga¦canonical_name=Bundesliga】']);
      case 'fra.1':
        return _byNames(['【entity-beIN Sports MENA¦canonical_name=beIN】 2', 'SuperSport Albania 5', '【entity-Canal+ Sport¦canonical_name=Canal+ Sport】']);
      case 'uefa.champions': case 'uefa.europa': case 'uefa.europa.conf':
        return _byNames(['【entity-beIN Sports MENA 1¦canonical_name=beIN】', '【entity-beIN Sports MENA¦canonical_name=beIN】 2', '【entity-beIN Sports Premium 1¦canonical_name=beIN】',
          'Tring Sport 1', 'SuperSport Albania 1', 'Arena Sport 1', 'Max Sport 1']);
      case 'egy.1':
        return _byNames(['ON Sport 1', 'ON Sport Max']);
      case 'ksa.1':
        return _byNames(['SSC 1', 'SSC Extra 1', 'KSA Sports 1']);
      default:
        return _byNames(['【entity-beIN Sports MENA 1¦canonical_name=beIN】', '【entity-beIN Sports MENA¦canonical_name=beIN】 2']);
    }
  }

  static List<MatchChannel> _sortByPriority(List<MatchChannel> list) {
    int rank(MatchChannel c) {
      final pos = c.position.toLowerCase();
      final sat = c.satellite.toLowerCase();
      if (sat.contains('nilesat')) return 0;
      if (sat.contains('badr')) return 1;
      if (pos.contains('16.0')) return 2;
      if (sat.contains('amos')) return 3;
      if (sat.contains('bulgaria')) return 4;
      if (sat.contains('hotbird')) return 5;
      return 6;
    }
    final indexed = list.asMap().entries.toList();
    indexed.sort((a, b) {
      final r = rank(a.value).compareTo(rank(b.value));
      return r != 0 ? r : a.key.compareTo(b.key);
    });
    return indexed.map((e) => e.value).toList();
  }

  static List<MatchChannel>? _readCache(Box box, String key, {bool ignoreTtl = false}) {
    final raw = box.get(key);
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw.toString()) as Map<String, dynamic>;
      final ts = (map['ts'] as num?)?.toInt() ?? 0;
      if (!ignoreTtl && DateTime.now().millisecondsSinceEpoch - ts > _ttlHours * 3600 * 1000) return null;
      final list = (map['channels'] as List? ?? [])
          .map((j) => _channelFromJson(j as Map<String, dynamic>)).toList();
      return list.isEmpty ? null : list;
    } catch (_) { return null; }
  }

  static Future<List<MatchChannel>> _fetchFromR1tec(LiveMatch match) async {
    final out = <MatchChannel>[];
    final ymd = match.kickoff.toIso8601String().substring(0, 10);
    for (final u in [
      'https://fixtures-api.r1tec.workers.dev/api/v1/matches/$ymd',
      'https://raw.githubusercontent.com/montadera-del/sat-schedule/main/matches.json',
    ]) {
      try {
        final res = await http.get(Uri.parse(u)).timeout(const Duration(seconds: 8));
        if (res.statusCode != 200) continue;
        final data = jsonDecode(res.body);
        final list = data is List ? data : (data['matches'] as List? ?? []);
        for (final item in list) {
          final map = item as Map<String, dynamic>;
          final home = (map['home'] ?? map['home_team'] ?? '').toString().toLowerCase();
          final away = (map['away'] ?? map['away_team'] ?? '').toString().toLowerCase();
          if (!_teamsMatch(home, away, match)) continue;
          for (final ch in (map['channels'] as List? ?? [])) {
            final cMap = ch is Map ? ch : {'name': ch.toString()};
            final name = _cleanName((cMap['name'] ?? cMap['channel'] ?? '').toString());
            if (name.isEmpty || _isStreaming(name)) continue;
            final known = _findKnown(name);
            if (known != null) { out.add(known); continue; }
            final sat = _extractSatellite('${cMap['satellite'] ?? ''} ${cMap['position'] ?? ''}')
                ?? _satelliteForChannel(name);
            out.add(_buildFromRaw(name: name, satellite: sat.satellite, position: sat.position,
              isFree: cMap['is_free'] == true || cMap['free'] == true || _defaultFreeByName(name)));
          }
        }
      } catch (_) {}
    }
    return out;
  }

  static Future<List<MatchChannel>> _fetchFromBloggerFeed(LiveMatch match) async {
    try {
      final url = Uri.parse('https://fixturessat.blogspot.com/feeds/posts/default?alt=json&max-results=50');
      final res = await http.get(url).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return [];
      final data = jsonDecode(res.body);
      final entries = data['feed']?['entry'] as List? ?? [];
      final homeAliases = _aliasesForTeam(match.homeTeam);
      final awayAliases = _aliasesForTeam(match.awayTeam);
      final out = <MatchChannel>[];
      for (final entry in entries) {
        final eMap = entry as Map<String, dynamic>;
        final title = (eMap['title']?['\$t'] ?? '').toString();
        final content = (eMap['content']?['\$t'] ?? '').toString();
        final lower = _normalizeAr('$title $content');
        // لازم الفريقين الاتنين، فريق واحد = قنوات ماتشات تانية بتتسحب
        final hasHome = homeAliases.any((a) => lower.contains(_normalizeAr(a)));
        final hasAway = awayAliases.any((a) => lower.contains(_normalizeAr(a)));
        if (!hasHome || !hasAway) continue;
        out.addAll(_parseChannelsFromHtml(content));
      }
      return out;
    } catch (_) { return []; }
  }

  static String _cleanName(String s) => s
      .replaceAll(RegExp(r'【entity-[^】]*】'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static bool _isStreaming(String name) {
    final n = name.toLowerCase();
    return n.contains('connect') || n.contains('tod') || n.contains('shahid');
  }

  static List<MatchChannel> _parseChannelsFromHtml(String html) {
    final text = html
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p>|</div>|</li>|</h\d>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]+>'), ' ')
        .replaceAll('&nbsp;', ' ').replaceAll('&amp;', '&')
        .replaceAll(RegExp(r'\s+'), ' ').trim();
    final channelRegex = RegExp(
      r'(beIN(?:\s+Sports)?(?:\s+(?:MENA|Premium|English|France|XTRA)\s*\d*)?'
      r'|Tring\s+Sport\s*\d*'
      r'|SuperSport(?:\s+Albania)?\s*\d*'
      r'|Canal\+\s*(?:Sport|Foot|Live\s*\d*)?'
      r'|Sky\s+(?:Sports?|Sport)\s*[A-Za-z0-9 ]*'
      r'|TNT\s+Sports\s*\d*|DAZN(?:\s*\d)?(?:\s+[A-Za-z]+)?'
      r'|SSC(?:\s+Extra\s*\d+)?\s*\d*|Dubai\s+Sports\s*\d*|AD\s+Sports\s*\d*'
      r'|KSA\s+Sports\s*\d*|Al\s+Kass\s*\d*|IRIB\s+[A-Za-z0-9]+'
      r'|Persiana(?:\s+Sport)?\s*\d*|Arena\s+Sport\s*\d*|Nova\s+Sport\s*\d*'
      r'|Sport\s*Klub\s*\d*|Max\s+Sport\s*\d*|Diema\s+Sport\s*\d*'
      r'|Sport\s+[12]\s+Hungary|Movistar(?:\+|\s+LaLiga)?\s*\d*'
      r'|ON\s+(?:Time\s+)?Sport(?:s)?\s*(?:Max|\d*)?|Al\s+Ahly\s+TV|MBC\s+Action)',
      caseSensitive: false,
    );
    final names = channelRegex.allMatches(text)
        .map((m) => _cleanName(m.group(0)!))
        .where((s) => s.length >= 3 && !_isStreaming(s))
        .toSet().toList();
    final out = <MatchChannel>[];
    for (final rawName in names) {
      final known = _findKnown(rawName);
      if (known != null) { out.add(known); continue; }
      final idx = text.toLowerCase().indexOf(rawName.toLowerCase());
      final snippet = idx >= 0
          ? text.substring((idx - 60).clamp(0, text.length), (idx + 140).clamp(0, text.length))
          : text;
      final sat = _extractSatellite(snippet) ?? _satelliteForChannel(rawName);
      out.add(_buildFromRaw(name: rawName, satellite: sat.satellite, position: sat.position,
          isFree: _defaultFreeByName(rawName)));
    }
    return out;
  }

  static ({String satellite, String position})? _extractSatellite(String s) {
    final map = <(RegExp, ({String satellite, String position}))>[
      (RegExp(r'نايل\s*سات|Nilesat|7\.?0?\s*°?\s*W', caseSensitive: false), (satellite: 'Nilesat', position: '7.0° West')),
      (RegExp(r'عرب\s*سات|بدر|Badr|Arabsat|26\.?0?\s*°?\s*E', caseSensitive: false), (satellite: 'Badr', position: '26.0° East')),
      (RegExp(r'يوتلسات\s*16|Eutelsat\s*16|16\.?0?\s*°?\s*E', caseSensitive: false), (satellite: 'Eutelsat 16', position: '16.0° East')),
      (RegExp(r'أموس|اموس|Amos|4\.?0?\s*°?\s*W', caseSensitive: false), (satellite: 'Amos', position: '4.0° West')),
      (RegExp(r'بلغاري|BulgariaSat|1\.9\s*°?\s*E', caseSensitive: false), (satellite: 'BulgariaSat', position: '1.9° East')),
      (RegExp(r'هوت\s*بيرد|Hotbird|13\.?0?\s*°?\s*E', caseSensitive: false), (satellite: 'Hotbird', position: '13.0° East')),
      (RegExp(r'28\.2\s*°?\s*E', caseSensitive: false), (satellite: 'Astra', position: '28.2° East')),
      (RegExp(r'Astra|أسترا|19\.2\s*°?\s*E', caseSensitive: false), (satellite: 'Astra', position: '19.2° East')),
      (RegExp(r'ياه\s*سات|Yahsat|52\.5\s*°?\s*E', caseSensitive: false), (satellite: 'Yahsat', position: '52.5° East')),
    ];
    for (final item in map) { if (item.$1.hasMatch(s)) return item.$2; }
    return null;
  }

  static MatchChannel? _findKnown(String name) {
    final n = _normalize(_cleanName(name));
    for (final c in _knownChannels) { if (_normalize(c.name) == n) return c; }
    // beIN برقم بس من غير MENA = MENA بنفس الرقم
    final beinNum = RegExp(r'^bein(?: sports)? (\d+)$').firstMatch(n)?.group(1);
    if (beinNum != null) {
      return _knownChannels.firstWhere((c) => c.name == 'beIN Sports MENA $beinNum' && c.satellite == 'Badr',
          orElse: () => _knownChannels.first);
    }
    if (n.contains('tring')) {
      final num = RegExp(r'(\d+)').firstMatch(n)?.group(1) ?? '1';
      return _knownChannels.firstWhere((c) => c.name == 'Tring Sport $num',
          orElse: () => _knownChannels.firstWhere((c) => c.name.startsWith('Tring')));
    }
    if (n.contains('supersport')) {
      final num = RegExp(r'(\d+)').firstMatch(n)?.group(1) ?? '1';
      return _knownChannels.firstWhere((c) => c.name == 'SuperSport Albania $num',
          orElse: () => _knownChannels.firstWhere((c) => c.name.startsWith('SuperSport Albania')));
    }
    for (final c in _knownChannels) {
      if (n.contains(_normalize(c.name)) || _normalize(c.name).contains(n)) return c;
    }
    return null;
  }

  static ({String satellite, String position}) _satelliteForChannel(String name) {
    final n = name.toLowerCase();
    if (n.contains('tring') || n.contains('supersport') || n.contains('arena') || n.contains('sport klub')) {
      return (satellite: 'Eutelsat 16', position: '16.0° East');
    }
    if (n.contains('mena') || n.contains('premium') || n.contains('english') || n.contains('ssc') ||
        n.contains('ksa') || n.contains('irib')) return (satellite: 'Badr', position: '26.0° East');
    if (n.contains('dubai') || n.contains('ad sports') || n.contains('on sport') ||
        n.contains('ahly') || n.contains('mbc') || n.contains('xtra')) {
      return (satellite: 'Nilesat', position: '7.0° West');
    }
    if (n.contains('max sport') || n.contains('diema')) return (satellite: 'BulgariaSat', position: '1.9° East');
    if (n.contains('hungary')) return (satellite: 'Amos', position: '4.0° West');
    if (n.contains('nova') || n.contains('serie')) return (satellite: 'Hotbird', position: '13.0° East');
    if (n.contains('canal+') || n.contains('movistar') || n.contains('dazn') || n.contains('bundesliga')) {
      return (satellite: 'Astra', position: '19.2° East');
    }
    if (n.contains('sky') || n.contains('tnt')) return (satellite: 'Astra', position: '28.2° East');
    if (n.contains('persiana')) return (satellite: 'Yahsat', position: '52.5° East');
    return (satellite: 'Nilesat', position: '7.0° West');
  }

  static bool _defaultFreeByName(String name) {
    final n = name.toLowerCase();
    const freeKeys = ['irib', 'persiana', 'dubai sports', 'ad sports 1', 'ksa sports 1',
      'al kass', 'on sport', 'al ahly', 'mbc action', 'xtra', 'ssc 1'];
    return freeKeys.any((k) => n.contains(k));
  }

  static (Color, String) _styleForName(String name) {
    final n = name.toLowerCase();
    if (n.contains('bein')) return (const Color(0xFF5E35B1), 'beIN');
    if (n.contains('tring')) return (const Color(0xFF6A1B9A), 'TRING');
    if (n.contains('supersport')) return (const Color(0xFF0277BD), 'SS AL');
    if (n.contains('sky')) return (const Color(0xFF001E62), 'SKY');
    if (n.contains('canal+')) return (const Color(0xFF111111), 'C+');
    if (n.contains('ssc')) return (const Color(0xFF00695C), 'SSC');
    if (n.contains('on sport')) return (const Color(0xFFC62828), 'ON');
    if (n.contains('arena')) return (const Color(0xFF283593), 'ARENA');
    if (n.contains('max sport')) return (const Color(0xFFAD1457), 'MAX');
    if (n.contains('diema')) return (const Color(0xFF00695C), 'DIEMA');
    return (const Color(0xFF0B3D3A), 'TV');
  }

  static MatchChannel _buildFromRaw({required String name, required String satellite,
      required String position, required bool isFree}) {
    final style = _styleForName(name);
    return MatchChannel(name: name, satellite: satellite, position: position, isFree: isFree,
        quality: 'HD', logoColor: style.$1, logoText: style.$2);
  }

  static List<String> _aliasesForTeam(String team) {
    final low = team.toLowerCase();
    final out = <String>[low];
    for (final entry in _teamAliases.entries) {
      if (low.contains(entry.key) || entry.key.contains(low)) { out.addAll(entry.value); break; }
    }
    final first = low.split(' ').first;
    if (first.length >= 4) out.add(first);
    return out.toSet().toList();
  }

  static bool _teamsMatch(String h, String a, LiveMatch m) {
    bool ok(String t, List<String> aliases) =>
        t.isNotEmpty && aliases.any((al) => t.contains(al) || al.contains(t));
    return ok(h, _aliasesForTeam(m.homeTeam)) && ok(a, _aliasesForTeam(m.awayTeam));
  }

  static String _normalize(String s) => s.toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9\u0600-\u06FF\s+]'), '')
      .replaceAll(RegExp(r'\s+'), ' ').trim();

  static String _normalizeAr(String s) => _normalize(s)
      .replaceAll('أ', 'ا').replaceAll('إ', 'ا').replaceAll('آ', 'ا')
      .replaceAll('ة', 'ه').replaceAll('ى', 'ي');

  static List<MatchChannel> _dedupe(List<MatchChannel> list) {
    final seen = <String>{};
    final out = <MatchChannel>[];
    for (final c in list) {
      if (seen.add('${_normalize(c.name)}_${_normalize(c.position)}')) out.add(c);
    }
    return out;
  }

  static Map<String, dynamic> _channelToJson(MatchChannel c) => {
    'name': c.name, 'sat': c.satellite, 'pos': c.position, 'free': c.isFree,
    'freq': c.frequency, 'pol': c.polarity, 'sr': c.symbolRate, 'q': c.quality,
    'lc': c.logoColor?.value, 'lt': c.logoText,
  };

  static MatchChannel _channelFromJson(Map<String, dynamic> j) => MatchChannel(
    name: j['name'] ?? '', satellite: j['sat'] ?? 'Nilesat', position: j['pos'] ?? '7.0° West',
    isFree: j['free'] == true, frequency: j['freq'], polarity: j['pol'],
    symbolRate: j['sr'], quality: j['q'],
    logoColor: j['lc'] != null ? Color(j['lc'] as int) : null, logoText: j['lt'],
  );
}
