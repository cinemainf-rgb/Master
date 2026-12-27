import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;
import '../models/match_models.dart';

class ChannelsService {
  static const _cachePrefix = 'channels_v2_';
  static const _ttlHours = 6;

  // قاموس الفرق (إنجليزي -> مرادفات عربي/إنجليزي)
  static const Map<String, List<String>> _teamAliases = {
    'chelsea': ['chelsea', 'تشيلسي', 'تشلسي', 'تشيلسى'],
    'coventry': ['coventry', 'كوفنتري', 'كوفنتري سيتي'],
    'tottenham': ['tottenham', 'spurs', 'توتنهام', 'توتنهام هوتسبير'],
    'bournemouth': ['bournemouth', 'بورنموث', 'بورنموث'],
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
    'marseille': ['marseille', 'مارسيليا'],
    'newcastle': ['newcastle', 'نيوكاسل'],
    'aston villa': ['aston villa', 'أستون فيلا'],
    'west ham': ['west ham', 'وست هام'],
    'brighton': ['brighton', 'برايتون'],
    'everton': ['everton', 'إيفرتون'],
    'fulham': ['fulham', 'فولهام'],
    'crystal palace': ['crystal palace', 'كريستال بالاس'],
    'wolves': ['wolves', 'ولفرهامبتون'],
    'nottingham': ['nottingham', 'نوتينجهام'],
    'brentford': ['brentford', 'برينتفورد'],
    'leicester': ['leicester', 'ليستر'],
    'leeds': ['leeds', 'ليدز'],
    'southampton': ['southampton', 'ساوثهامبتون'],
    'burnley': ['burnley', 'بيرنلي'],
    'sheffield': ['sheffield', 'شيفيلد'],
    'sunderland': ['sunderland', 'سندرلاند'],
    'middlesbrough': ['middlesbrough', 'ميدلزبره'],
    'hull city': ['hull', 'هال سيتي'],
    'stoke': ['stoke', 'ستوك'],
    'swansea': ['swansea', 'سوانزي'],
    'cardiff': ['cardiff', 'كارديف'],
    'west brom': ['west brom', 'وست بروميتش'],
    'norwich': ['norwich', 'نورويتش'],
    'watford': ['watford', 'واتفورد'],
    'portsmouth': ['portsmouth', 'بورتسموث'],
    'derby': ['derby', 'ديربي'],
    'qpr': ['qpr', 'كوينز بارك'],
    'millwall': ['millwall', 'ميلوول'],
    'preston': ['preston', 'بريستون'],
    'blackburn': ['blackburn', 'بلاكبيرن'],
    'bristol': ['bristol', 'بريستول'],
    'luton': ['luton', 'لوتون'],
    'oxford': ['oxford', 'أوكسفورد'],
    'plymouth': ['plymouth', 'بليموث'],
  };

  // قاعدة قنوات موسعة مع الأقمار والترددات والألوان
  static const List<MatchChannel> _knownChannels = [
    // beIN MENA
    MatchChannel(name: 'beIN Sports MENA 1', satellite: 'Nilesat', position: '7.0° West', isFree: false, frequency: '11823', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF5E35B1), logoText: 'beIN\n1'),
    MatchChannel(name: 'beIN Sports MENA 2', satellite: 'Nilesat', position: '7.0° West', isFree: false, frequency: '11823', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF5E35B1), logoText: 'beIN\n2'),
    MatchChannel(name: 'beIN Sports MENA 1', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF5E35B1), logoText: 'beIN\n1'),
    MatchChannel(name: 'beIN Sports MENA 2', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF5E35B1), logoText: 'beIN\n2'),
    MatchChannel(name: 'beIN Sports MENA 3', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF5E35B1), logoText: 'beIN\n3'),
    MatchChannel(name: 'beIN Sports MENA 4', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF5E35B1), logoText: 'beIN\n4'),
    MatchChannel(name: 'beIN Sports MENA 5', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF5E35B1), logoText: 'beIN\n5'),
    MatchChannel(name: 'beIN Sports MENA 6', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF5E35B1), logoText: 'beIN\n6'),
    MatchChannel(name: 'beIN Sports MENA 7', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF5E35B1), logoText: 'beIN\n7'),
    MatchChannel(name: 'beIN Sports Premium 1', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'FHD', logoColor: Color(0xFF4A148C), logoText: 'beIN\nPRE1'),
    MatchChannel(name: 'beIN Sports Premium 2', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'FHD', logoColor: Color(0xFF4A148C), logoText: 'beIN\nPRE2'),
    MatchChannel(name: 'beIN Sports Premium 3', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'FHD', logoColor: Color(0xFF4A148C), logoText: 'beIN\nPRE3'),
    MatchChannel(name: 'beIN Sports English 1', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF4527A0), logoText: 'beIN\nEN1'),
    MatchChannel(name: 'beIN Sports English 2', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF4527A0), logoText: 'beIN\nEN2'),
    MatchChannel(name: 'beIN Sports 1 France', satellite: 'Eutelsat', position: '5.0° West', isFree: false, frequency: '12564', polarity: 'V', symbolRate: '29950', quality: 'HD', logoColor: Color(0xFF5E35B1), logoText: 'beIN\nFR1'),
    MatchChannel(name: 'beIN Sports 2 France', satellite: 'Eutelsat', position: '5.0° West', isFree: false, frequency: '12564', polarity: 'V', symbolRate: '29950', quality: 'HD', logoColor: Color(0xFF5E35B1), logoText: 'beIN\nFR2'),
    MatchChannel(name: 'beIN Sports 3 France', satellite: 'Eutelsat', position: '5.0° West', isFree: false, frequency: '12564', polarity: 'V', symbolRate: '29950', quality: 'HD', logoColor: Color(0xFF5E35B1), logoText: 'beIN\nFR3'),
    // beIN XTRA (مفتوحة)
    MatchChannel(name: 'beIN XTRA 1', satellite: 'Nilesat', position: '7.0° West', isFree: true, frequency: '12604', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF7B1FA2), logoText: 'XTRA\n1'),
    MatchChannel(name: 'beIN XTRA 2', satellite: 'Nilesat', position: '7.0° West', isFree: true, frequency: '12604', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF7B1FA2), logoText: 'XTRA\n2'),
    // Sky Sports
    MatchChannel(name: 'Sky Sports Premier League', satellite: 'Astra', position: '28.2° East', isFree: false, frequency: '12012', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF001E62), logoText: 'SKY\nPL'),
    MatchChannel(name: 'Sky Sports Main Event', satellite: 'Astra', position: '28.2° East', isFree: false, frequency: '12110', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF001E62), logoText: 'SKY\nME'),
    MatchChannel(name: 'Sky Sports Football', satellite: 'Astra', position: '28.2° East', isFree: false, frequency: '12012', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF001E62), logoText: 'SKY\nFB'),
    MatchChannel(name: 'Sky Sport Bundesliga', satellite: 'Astra', position: '19.2° East', isFree: false, frequency: '11720', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF001E62), logoText: 'SKY\nBUN'),
    MatchChannel(name: 'Sky Sport Serie A', satellite: 'Hotbird', position: '13.0° East', isFree: false, frequency: '11958', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF001E62), logoText: 'SKY\nITA'),
    // Canal+
    MatchChannel(name: 'Canal+ Sport', satellite: 'Astra', position: '19.2° East', isFree: false, frequency: '11817', polarity: 'V', symbolRate: '29700', quality: 'HD', logoColor: Color(0xFF111111), logoText: 'C+'),
    MatchChannel(name: 'Canal+ Foot', satellite: 'Astra', position: '19.2° East', isFree: false, frequency: '12012', polarity: 'V', symbolRate: '29700', quality: 'HD', logoColor: Color(0xFF111111), logoText: 'C+\nFOOT'),
    MatchChannel(name: 'Canal+ Live 6', satellite: 'Astra', position: '19.2° East', isFree: false, frequency: '11817', polarity: 'V', symbolRate: '29700', quality: 'HD', logoColor: Color(0xFF111111), logoText: 'C+L6'),
    // SSC (السعودية)
    MatchChannel(name: 'SSC 1', satellite: 'Arabsat', position: '26.0° East', isFree: true, frequency: '11411', polarity: 'H', symbolRate: '30000', quality: 'HD', logoColor: Color(0xFF00695C), logoText: 'SSC\n1'),
    MatchChannel(name: 'SSC 2', satellite: 'Arabsat', position: '26.0° East', isFree: false, frequency: '11411', polarity: 'H', symbolRate: '30000', quality: 'HD', logoColor: Color(0xFF00695C), logoText: 'SSC\n2'),
    MatchChannel(name: 'SSC Extra 1', satellite: 'Arabsat', position: '26.0° East', isFree: false, frequency: '11411', polarity: 'H', symbolRate: '30000', quality: 'HD', logoColor: Color(0xFF004D40), logoText: 'SSC\nEX1'),
    // قنوات مفتوحة عربية
    MatchChannel(name: 'Dubai Sports 1', satellite: 'Nilesat', position: '7.0° West', isFree: true, frequency: '11785', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF00897B), logoText: 'DUBAI\n1'),
    MatchChannel(name: 'Dubai Sports 2', satellite: 'Nilesat', position: '7.0° West', isFree: true, frequency: '11785', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF00897B), logoText: 'DUBAI\n2'),
    MatchChannel(name: 'Dubai Sports 3', satellite: 'Nilesat', position: '7.0° West', isFree: true, frequency: '11785', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF00897B), logoText: 'DUBAI\n3'),
    MatchChannel(name: 'AD Sports 1', satellite: 'Nilesat', position: '7.0° West', isFree: true, frequency: '12091', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFFD32F2F), logoText: 'AD\n1'),
    MatchChannel(name: 'AD Sports 2', satellite: 'Nilesat', position: '7.0° West', isFree: true, frequency: '12091', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFFD32F2F), logoText: 'AD\n2'),
    MatchChannel(name: 'KSA Sports 1', satellite: 'Arabsat', position: '26.0° East', isFree: true, frequency: '11270', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF2E7D32), logoText: 'KSA\n1'),
    MatchChannel(name: 'Al Kass 1', satellite: 'Nilesat', position: '7.0° West', isFree: true, frequency: '11938', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF6A1B9A), logoText: 'KASS\n1'),
    MatchChannel(name: 'Al Kass 2', satellite: 'Nilesat', position: '7.0° West', isFree: true, frequency: '11938', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF6A1B9A), logoText: 'KASS\n2'),
    MatchChannel(name: 'ON Time Sports 1', satellite: 'Nilesat', position: '7.0° West', isFree: true, frequency: '11785', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFFC62828), logoText: 'ON\n1'),
    MatchChannel(name: 'ON Time Sports 2', satellite: 'Nilesat', position: '7.0° West', isFree: true, frequency: '11785', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFFC62828), logoText: 'ON\n2'),
    MatchChannel(name: 'Al Ahly TV', satellite: 'Nilesat', position: '7.0° West', isFree: true, frequency: '11843', polarity: 'H', symbolRate: '27500', quality: 'SD', logoColor: Color(0xFFB71C1C), logoText: 'AHLY'),
    // قنوات إيرانية/فارسية مفتوحة
    MatchChannel(name: 'IRIB Varzesh', satellite: 'Badr', position: '26.0° East', isFree: true, frequency: '11881', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF1565C0), logoText: 'IRIB\nVAR'),
    MatchChannel(name: 'IRIB TV3', satellite: 'Badr', position: '26.0° East', isFree: true, frequency: '11881', polarity: 'V', symbolRate: '27500', quality: 'SD', logoColor: Color(0xFF1565C0), logoText: 'IRIB\n3'),
    MatchChannel(name: 'Persiana Sport', satellite: 'Yahsat', position: '52.5° East', isFree: true, frequency: '11958', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF004D40), logoText: 'PERS\nSPORT'),
    MatchChannel(name: 'Persiana 1', satellite: 'Yahsat', position: '52.5° East', isFree: true, frequency: '11958', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF004D40), logoText: 'PERS\n1'),
    // Arena Sport (البلقان)
    MatchChannel(name: 'Arena Sport 1', satellite: 'Eutelsat', position: '16.0° East', isFree: false, frequency: '10720', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF283593), logoText: 'ARENA\n1'),
    MatchChannel(name: 'Arena Sport 2', satellite: 'Eutelsat', position: '16.0° East', isFree: false, frequency: '10720', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF283593), logoText: 'ARENA\n2'),
    MatchChannel(name: 'Arena Sport 3', satellite: 'Eutelsat', position: '16.0° East', isFree: false, frequency: '10720', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF283593), logoText: 'ARENA\n3'),
    // DAZN & Movistar & ESPN
    MatchChannel(name: 'DAZN 1 España', satellite: 'Astra', position: '19.2° East', isFree: false, frequency: '10788', polarity: 'V', symbolRate: '22000', quality: 'HD', logoColor: Color(0xFF111111), logoText: 'DAZN\nES'),
    MatchChannel(name: 'DAZN 1 Portugal', satellite: 'Hispasat', position: '30.0° West', isFree: false, frequency: '12130', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF111111), logoText: 'DAZN\nPT'),
    MatchChannel(name: 'Movistar+ LaLiga', satellite: 'Astra', position: '19.2° East', isFree: false, frequency: '10788', polarity: 'V', symbolRate: '22000', quality: 'HD', logoColor: Color(0xFF00A8E8), logoText: 'M+\nLAL'),
    MatchChannel(name: 'ESPN', satellite: 'Intelsat', position: '22.0° West', isFree: false, frequency: '11501', polarity: 'H', symbolRate: '30000', quality: 'HD', logoColor: Color(0xFFD32F2F), logoText: 'ESPN'),
    MatchChannel(name: 'ESPN 2', satellite: 'Intelsat', position: '22.0° West', isFree: false, frequency: '11501', polarity: 'H', symbolRate: '30000', quality: 'HD', logoColor: Color(0xFFD32F2F), logoText: 'ESPN\n2'),
    // TNT / SuperSport / Star
    MatchChannel(name: 'TNT Sports 1', satellite: 'Astra', position: '28.2° East', isFree: false, frequency: '11426', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF000000), logoText: 'TNT\n1'),
    MatchChannel(name: 'SuperSport Premier League', satellite: 'Eutelsat', position: '36.0° East', isFree: false, frequency: '12245', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF0277BD), logoText: 'SS\nPL'),
    MatchChannel(name: 'Star Sports Select 1', satellite: 'Asiasat', position: '105.5° East', isFree: false, frequency: '3820', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF1A237E), logoText: 'STAR\n1'),
    // Nova / Sport Klub / Viaplay
    MatchChannel(name: 'Nova Sport 1', satellite: 'Astra', position: '23.5° East', isFree: false, frequency: '12168', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF00695C), logoText: 'NOVA\n1'),
    MatchChannel(name: 'Sport Klub 1', satellite: 'Eutelsat', position: '16.0° East', isFree: false, frequency: '11554', polarity: 'V', symbolRate: '30000', quality: 'HD', logoColor: Color(0xFF37474F), logoText: 'SK\n1'),
    MatchChannel(name: 'Viaplay Sports 1', satellite: 'Astra', position: '28.2° East', isFree: false, frequency: '11307', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF6A1B9A), logoText: 'VIA\n1'),
    // أخرى مفتوحة
    MatchChannel(name: 'MBC Action', satellite: 'Nilesat', position: '7.0° West', isFree: true, frequency: '11258', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFFE65100), logoText: 'MBC\nACT'),
  ];

  // ======================== API العام ========================

  static Future<List<MatchChannel>> fetchChannelsForMatch(LiveMatch match) async {
    final box = Hive.box('channels_cache');
    final cacheKey = '$_cachePrefix${match.id}';

    // 1) كاش صالح؟
    final cached = _readCache(box, cacheKey);
    if (cached != null) return cached;

    // 2) جلب من المصادر الحقيقية بالتوازي
    List<MatchChannel> result = [];
    try {
      final sources = await Future.wait([
        _fetchFromR1tec(match),
        _fetchFromBloggerFeed(match),
      ]);
      for (final list in sources) {
        if (list.isNotEmpty) {
          result = list;
          break;
        }
      }
    } catch (_) {}

    // 3) لو مفيش نت / المصادر وقعت → استخدم الستيل القديم لو موجود
    if (result.isEmpty) {
      final stale = _readCache(box, cacheKey, ignoreTtl: true);
      if (stale != null) return stale;
      // احتياطي محدود جداً بدل القائمة الوهمية القديمة
      result = _smartFallbackByLeague(match);
    }

    // 4) خزّن في الكاش لو مش فاضي
    if (result.isNotEmpty) {
      await box.put(cacheKey, jsonEncode({
        'ts': DateTime.now().millisecondsSinceEpoch,
        'channels': result.map(_channelToJson).toList(),
      }));
    }
    return result;
  }

  static List<MatchChannel>? _readCache(Box box, String key, {bool ignoreTtl = false}) {
    final raw = box.get(key);
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw.toString()) as Map<String, dynamic>;
      final ts = (map['ts'] as num?)?.toInt() ?? 0;
      final age = DateTime.now().millisecondsSinceEpoch - ts;
      if (!ignoreTtl && age > _ttlHours * 3600 * 1000) return null;
      final list = (map['channels'] as List? ?? [])
          .map((j) => _channelFromJson(j as Map<String, dynamic>))
          .toList();
      return list.isEmpty ? null : list;
    } catch (_) {
      return null;
    }
  }

  // ======================== المصدر 1: r1tec-fixtures ========================

  static Future<List<MatchChannel>> _fetchFromR1tec(LiveMatch match) async {
    try {
      final ymd = match.kickoff.toIso8601String().substring(0, 10);
      final urls = [
        'https://fixtures-api.r1tec.workers.dev/api/v1/matches/$ymd',
        'https://raw.githubusercontent.com/montadera-del/sat-schedule/main/matches.json',
      ];
      for (final u in urls) {
        try {
          final res = await http.get(Uri.parse(u)).timeout(const Duration(seconds: 8));
          if (res.statusCode != 200) continue;
          final data = jsonDecode(res.body);
          final list = data is List ? data : (data['matches'] as List? ?? []);
          for (final item in list) {
            final map = item as Map<String, dynamic>;
            final home = (map['home'] ?? map['home_team'] ?? '').toString().toLowerCase();
            final away = (map['away'] ?? map['away_team'] ?? '').toString().toLowerCase();
            if (_teamsMatch(home, away, match)) {
              final chList = map['channels'] as List? ?? [];
              final out = <MatchChannel>[];
              for (final ch in chList) {
                final cMap = ch is Map ? ch : {'name': ch.toString()};
                final name = (cMap['name'] ?? cMap['channel'] ?? '').toString();
                if (name.isEmpty) continue;
                final known = _findKnown(name, (cMap['satellite'] ?? '').toString());
                out.add(known ?? _buildFromRaw(
                  name: name,
                  satellite: (cMap['satellite'] ?? 'Nilesat').toString(),
                  position: (cMap['position'] ?? cMap['degree'] ?? '7.0° West').toString(),
                  isFree: cMap['is_free'] == true || cMap['free'] == true || cMap['isFree'] == true,
                  frequency: cMap['frequency']?.toString(),
                  polarity: cMap['polarity']?.toString(),
                  symbolRate: cMap['symbol_rate']?.toString() ?? cMap['symbolRate']?.toString(),
                  quality: cMap['quality']?.toString(),
                ));
              }
              if (out.isNotEmpty) return _dedupe(out);
            }
          }
        } catch (_) {}
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  // ======================== المصدر 2: Blogger Feed (fixturessat) ========================

  static Future<List<MatchChannel>> _fetchFromBloggerFeed(LiveMatch match) async {
    try {
      final url = Uri.parse(
        'https://fixturessat.blogspot.com/feeds/posts/default?alt=json&max-results=25',
      );
      final res = await http.get(url).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return [];
      final data = jsonDecode(res.body);
      final entries = data['feed']?['entry'] as List? ?? [];

      final aliases = _aliasesForMatch(match);

      for (final entry in entries) {
        final eMap = entry as Map<String, dynamic>;
        final title = (eMap['title']?['\$t'] ?? '').toString();
        final content = (eMap['content']?['\$t'] ?? '').toString();
        final fullText = '$title $content';
        final lower = _normalizeAr(fullText);

        // لازم يتطابق الفريقين (أو واحد على الأقل + عنوان)
        int matches = 0;
        for (final a in aliases) {
          if (lower.contains(_normalizeAr(a))) matches++;
        }
        if (matches < 2 && !_hasOneStrongMatch(lower, aliases)) continue;

        final extracted = _parseChannelsFromHtml(content, title);
        if (extracted.isNotEmpty) return _dedupe(extracted);
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  static bool _hasOneStrongMatch(String lower, List<String> aliases) {
    // لو عنوان البوست فيه اسم الفريقين مع بعض
    final longAliases = aliases.where((a) => a.length >= 5).toList();
    for (final a in longAliases) {
      if (lower.contains(_normalizeAr(a))) return true;
    }
    return false;
  }

  static List<MatchChannel> _parseChannelsFromHtml(String html, String title) {
    // ننضف الـ HTML ونحوله لنص مقروء
    final text = html
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p>|</div>|</li>|</h\d>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]+>'), ' ')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    // استخراج أسماء القنوات
    final channelRegex = RegExp(
      r'(beIN(?:\s+Sports)?(?:\s+(?:MENA|Premium|English|France|Turkey|Connect|XTRA|SPORTS)?\s*[A-Za-z0-9]*)|'
      r'Canal\+\s*(?:Sport|Foot|Live\s*\d*)?|'
      r'Sky\s+(?:Sports?|Sport)\s*[A-Za-z0-9\s]*|'
      r'TNT\s+Sports\s*\d*|'
      r'DAZN(?:\s*\d)?(?:\s+[A-Za-z]+)?|'
      r'SSC(?:\s+(?:Extra\s*\d+|Sports)?\s*\d*)?|'
      r'Dubai\s+Sports\s*\d*|'
      r'AD\s+Sports\s*\d*|'
      r'KSA\s+Sports\s*\d*|'
      r'Al\s+Kass\s*\d*|'
      r'IRIB\s+[A-Za-z0-9]+|'
      r'Persiana(?:\s+Sport)?\s*\d*|'
      r'Arena\s+Sport\s*\d*|'
      r'Nova\s+Sport\s*\d*|'
      r'Sport\s*Klub\s*\d*|'
      r'Movistar(?:\+|\s+LaLiga|\s+Deportes)?\s*\d*|'
      r'SuperSport\s+[A-Za-z\s]*|'
      r'Star\s+Sports\s*[A-Za-z0-9\s]*|'
      r'ESPN(?:\s*\d)?|'
      r'Fox\s+Sports\s*\d*|'
      r'MBC\s+Action|'
      r'ON\s+Time\s+Sports\s*\d*|'
      r'Al\s+Ahly\s+TV|'
      r'DMC\s+Sports|'
      r'Viaplay(?:\s+Sports)?\s*\d*|'
      r'Stan\s+Sport|'
      r'beIN\s+Connect)',
      caseSensitive: false,
    );

    final names = channelRegex
        .allMatches(text)
        .map((m) => m.group(0)!.trim())
        .where((s) => s.length >= 3)
        .toSet()
        .toList();

    if (names.isEmpty) return [];

    final out = <MatchChannel>[];
    for (final rawName in names) {
      // ابحث عن مقطع حول القناة في النص لاستخراج القمر والتردد
      final idx = text.toLowerCase().indexOf(rawName.toLowerCase());
      final snippet = idx >= 0
          ? text.substring(
              (idx - 80).clamp(0, text.length),
              (idx + 180).clamp(0, text.length),
            )
          : text;

      final sat = _extractSatellite(snippet) ?? _satelliteForChannel(rawName);
      final freq = _extractFrequency(snippet);
      final pol = _extractPolarity(snippet);
      final sr = _extractSymbolRate(snippet);
      final freeByKeyword = RegExp(r'مفتوحة|مجانية|FTA|Free|غير مشفرة', caseSensitive: false).hasMatch(snippet);
      final encByKeyword = RegExp(r'مشفرة|باقة|Encrypted|Paid', caseSensitive: false).hasMatch(snippet);

      final known = _findKnown(rawName, sat.satellite);

      if (known != null) {
        out.add(MatchChannel(
          name: known.name,
          satellite: sat.satellite,
          position: sat.position,
          isFree: encByKeyword ? false : (freeByKeyword ? true : known.isFree),
          frequency: freq ?? known.frequency,
          polarity: pol ?? known.polarity,
          symbolRate: sr ?? known.symbolRate,
          quality: known.quality,
          logoColor: known.logoColor,
          logoText: known.logoText,
        ));
      } else {
        final style = _styleForName(rawName);
        out.add(MatchChannel(
          name: rawName,
          satellite: sat.satellite,
          position: sat.position,
          isFree: encByKeyword ? false : (freeByKeyword ? true : _defaultFreeByName(rawName)),
          frequency: freq,
          polarity: pol,
          symbolRate: sr,
          quality: 'HD',
          logoColor: style.$1,
          logoText: style.$2,
        ));
      }
    }

    // لو مفيش ولا قناة اتحدد لها قمر، نحاول نوزع حسب النوع
    return _dedupe(out);
  }

  static ({String satellite, String position}) _extractSatellite(String s) {
    final map = {
      RegExp(r'نايل\s*سات|Nilesat|7\.?0?\s*°?\s*W', caseSensitive: false): ('Nilesat', '7.0° West'),
      RegExp(r'بدر|Badr|Arabsat|عرب\s*سات|26\.?0?\s*°?\s*E', caseSensitive: false): ('Badr', '26.0° East'),
      RegExp(r'هوت\s*بيرد|Hotbird|13\.?0?\s*°?\s*E', caseSensitive: false): ('Hotbird', '13.0° East'),
      RegExp(r'أسترا|استرا|Astra|19\.2\s*°?\s*E', caseSensitive: false): ('Astra', '19.2° East'),
      RegExp(r'Astra|28\.2\s*°?\s*E', caseSensitive: false): ('Astra', '28.2° East'),
      RegExp(r'يوتلسات|Eutelsat|16\.?0?\s*°?\s*E', caseSensitive: false): ('Eutelsat', '16.0° East'),
      RegExp(r'ياه\s*سات|Yahsat|52\.5\s*°?\s*E', caseSensitive: false): ('Yahsat', '52.5° East'),
      RegExp(r'تركسات|Turksat|42\.?0?\s*°?\s*E', caseSensitive: false): ('Turksat', '42.0° East'),
      RegExp(r'ثور|Thor|0\.8\s*°?\s*W', caseSensitive: false): ('Thor', '0.8° West'),
    };
    for (final e in map.entries) {
      if (e.key.hasMatch(s)) return (satellite: e.value.$1, position: e.value.$2);
    }
    return (satellite: 'Nilesat', position: '7.0° West');
  }

  static String? _extractFrequency(String s) {
    final m = RegExp(r'\b(1[01]\d{3}|12\d{3})\b').firstMatch(s);
    return m?.group(1);
  }

  static String? _extractPolarity(String s) {
    if (RegExp(r'\bV\b|عمودي|رأسي', caseSensitive: false).hasMatch(s)) return 'V';
    if (RegExp(r'\bH\b|أفقي|افقي', caseSensitive: false).hasMatch(s)) return 'H';
    return null;
  }

  static String? _extractSymbolRate(String s) {
    final m = RegExp(r'\b(22000|27500|28500|29700|29950|30000)\b').firstMatch(s);
    return m?.group(1);
  }

  static MatchChannel? _findKnown(String name, String sat) {
    final n = _normalize(name);
    // ابحث عن تطابق قوي أولاً
    for (final c in _knownChannels) {
      if (_normalize(c.name) == n && _normalize(c.satellite) == _normalize(sat)) return c;
    }
    // تطابق اسم + قمر
    for (final c in _knownChannels) {
      if ((n.contains(_normalize(c.name)) || _normalize(c.name).contains(n)) &&
          _normalize(c.satellite) == _normalize(sat)) {
        return c;
      }
    }
    // تطابق اسم فقط
    for (final c in _knownChannels) {
      if (n.contains(_normalize(c.name)) || _normalize(c.name).contains(n)) return c;
    }
    return null;
  }

  static ({String satellite, String position}) _satelliteForChannel(String name) {
    final n = name.toLowerCase();
    if (n.contains('sky')) return (satellite: 'Astra', position: '28.2° East');
    if (n.contains('canal+')) return (satellite: 'Astra', position: '19.2° East');
    if (n.contains('irib')) return (satellite: 'Badr', position: '26.0° East');
    if (n.contains('persiana')) return (satellite: 'Yahsat', position: '52.5° East');
    if (n.contains('arena')) return (satellite: 'Eutelsat', position: '16.0° East');
    if (n.contains('dubai') || n.contains('ad sports') || n.contains('on time') || n.contains('ahly') || n.contains('mbc')) {
      return (satellite: 'Nilesat', position: '7.0° West');
    }
    if (n.contains('ssc') || n.contains('ksa') || n.contains('al kass')) {
      return (satellite: 'Badr', position: '26.0° East');
    }
    if (n.contains('espn')) return (satellite: 'Intelsat', position: '22.0° West');
    if (n.contains('dazn')) return (satellite: 'Astra', position: '19.2° East');
    if (n.contains('supersport')) return (satellite: 'Eutelsat', position: '36.0° East');
    return (satellite: 'Nilesat', position: '7.0° West');
  }

  static bool _defaultFreeByName(String name) {
    final n = name.toLowerCase();
    const freeKeys = [
      'irib', 'persiana', 'dubai sports', 'ad sports 1', 'ksa sports 1',
      'al kass', 'on time sports 1', 'al ahly', 'mbc action',
      'xtra 1', 'xtra 2', 'ssc 1', 'rai sport',
    ];
    return freeKeys.any((k) => n.contains(k));
  }

  static (Color, String) _styleForName(String name) {
    final n = name.toLowerCase();
    if (n.contains('bein')) return (const Color(0xFF5E35B1), 'beIN');
    if (n.contains('sky')) return (const Color(0xFF001E62), 'SKY');
    if (n.contains('canal+')) return (const Color(0xFF111111), 'C+');
    if (n.contains('dazn')) return (const Color(0xFF111111), 'DAZN');
    if (n.contains('ssc')) return (const Color(0xFF00695C), 'SSC');
    if (n.contains('dubai')) return (const Color(0xFF00897B), 'DUBAI');
    if (n.contains('ad sports')) return (const Color(0xFFD32F2F), 'AD');
    if (n.contains('ksa')) return (const Color(0xFF2E7D32), 'KSA');
    if (n.contains('al kass')) return (const Color(0xFF6A1B9A), 'KASS');
    if (n.contains('irib')) return (const Color(0xFF1565C0), 'IRIB');
    if (n.contains('persiana')) return (const Color(0xFF004D40), 'PERS');
    if (n.contains('arena')) return (const Color(0xFF283593), 'ARENA');
    if (n.contains('espn')) return (const Color(0xFFD32F2F), 'ESPN');
    if (n.contains('tnt')) return (const Color(0xFF000000), 'TNT');
    if (n.contains('supersport')) return (const Color(0xFF0277BD), 'SS');
    if (n.contains('star sports')) return (const Color(0xFF1A237E), 'STAR');
    if (n.contains('movistar')) return (const Color(0xFF00A8E8), 'M+');
    if (n.contains('nova')) return (const Color(0xFF00695C), 'NOVA');
    if (n.contains('sport klub')) return (const Color(0xFF37474F), 'SK');
    if (n.contains('viaplay')) return (const Color(0xFF6A1B9A), 'VIA');
    return (const Color(0xFF0B3D3A), 'TV');
  }

  static MatchChannel _buildFromRaw({
    required String name,
    required String satellite,
    required String position,
    required bool isFree,
    String? frequency,
    String? polarity,
    String? symbolRate,
    String? quality,
  }) {
    final style = _styleForName(name);
    return MatchChannel(
      name: name,
      satellite: satellite,
      position: position,
      isFree: isFree,
      frequency: frequency,
      polarity: polarity,
      symbolRate: symbolRate,
      quality: quality,
      logoColor: style.$1,
      logoText: style.$2,
    );
  }

  static List<MatchChannel> _smartFallbackByLeague(LiveMatch match) {
    // Fallback دقيق حسب البطولة، مش قوائم عشوائية
    final lid = match.leagueId;
    final out = <MatchChannel>[];

    if (lid == 'eng.1' || lid == 'eng.2' || lid.contains('fa_cup')) {
      out.addAll(_knownChannels.where((c) =>
          c.name == 'Sky Sports Premier League' ||
          c.name == 'beIN Sports MENA 1' ||
          c.name == 'beIN Sports MENA 2'));
    } else if (lid == 'esp.1') {
      out.addAll(_knownChannels.where((c) => c.name == 'beIN Sports MENA 1' || c.name == 'Movistar+ LaLiga'));
    } else if (lid == 'ita.1') {
      out.addAll(_knownChannels.where((c) => c.name == 'beIN Sports MENA 3' || c.name == 'Sky Sport Serie A'));
    } else if (lid == 'ger.1') {
      out.addAll(_knownChannels.where((c) => c.name == 'beIN Sports MENA 4' || c.name == 'Sky Sport Bundesliga'));
    } else if (lid == 'fra.1') {
      out.addAll(_knownChannels.where((c) => c.name == 'beIN Sports MENA 2' || c.name == 'Canal+ Sport'));
    } else if (lid == 'uefa.champions' || lid == 'uefa.europa') {
      out.addAll(_knownChannels.where((c) => c.name.startsWith('beIN Sports MENA')));
    } else {
      out.addAll(_knownChannels.where((c) => c.name == 'beIN Sports MENA 1' || c.name == 'beIN Sports MENA 2'));
    }
    return _dedupe(out);
  }

  // ======================== Helpers ========================

  static List<String> _aliasesForMatch(LiveMatch m) {
    final out = <String>[];
    for (final team in [m.homeTeam, m.awayTeam]) {
      final low = team.toLowerCase();
      out.add(low);
      for (final entry in _teamAliases.entries) {
        if (low.contains(entry.key) || entry.key.contains(low)) {
          out.addAll(entry.value);
          break;
        }
      }
      // أول كلمة كـ fallback
      final first = low.split(' ').first;
      if (first.length >= 4) out.add(first);
    }
    return out.toSet().toList();
  }

  static bool _teamsMatch(String h, String a, LiveMatch m) {
    final aliases = _aliasesForMatch(m);
    bool ok(String t) => aliases.any((al) => t.contains(al) || al.contains(t));
    return ok(h) && ok(a);
  }

  static String _normalize(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9\u0600-\u06FF\s]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static String _normalizeAr(String s) => _normalize(s)
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي');

  static List<MatchChannel> _dedupe(List<MatchChannel> list) {
    final seen = <String>{};
    final out = <MatchChannel>[];
    for (final c in list) {
      final key = '${_normalize(c.name)}_${_normalize(c.satellite)}';
      if (seen.add(key)) out.add(c);
    }
    return out;
  }

  static Map<String, dynamic> _channelToJson(MatchChannel c) => {
    'name': c.name,
    'sat': c.satellite,
    'pos': c.position,
    'free': c.isFree,
    'freq': c.frequency,
    'pol': c.polarity,
    'sr': c.symbolRate,
    'q': c.quality,
    'lc': c.logoColor?.value,
    'lt': c.logoText,
  };

  static MatchChannel _channelFromJson(Map<String, dynamic> j) => MatchChannel(
    name: j['name'] ?? '',
    satellite: j['sat'] ?? 'Nilesat',
    position: j['pos'] ?? '7.0° West',
    isFree: j['free'] == true,
    frequency: j['freq'],
    polarity: j['pol'],
    symbolRate: j['sr'],
    quality: j['q'],
    logoColor: j['lc'] != null ? Color(j['lc'] as int) : null,
    logoText: j['lt'],
  );
}
