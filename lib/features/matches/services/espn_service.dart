import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';
import '../../../core/services/language_service.dart';
import '../models/match_models.dart';

class EspnService {
  static const String _apiKey = '263a9df7b8605c63035881c08ff9f49c';
  static const _base = 'https://v3.football.api-sports.io/fixtures';

  static Future<List<LiveMatch>> fetchMatchesForDate(DateTime date) async {
    final iso = DateFormat('yyyy-MM-dd').format(date);
    final cacheKey = 'apifoot_v1_$iso';

    try {
      final url = Uri.parse('$_base?date=$iso&timezone=Africa/Cairo');
      final res = await http.get(
        url,
        headers: {
          'x-apisports-key': _apiKey,
        },
      ).timeout(const Duration(seconds: 12));

      if (res.statusCode != 200) return _readCache(cacheKey);

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final errors = data['errors'];
      if (errors is Map && errors.isNotEmpty) return _readCache(cacheKey);

      final list = (data['response'] as List?) ?? [];
      final isEn = LanguageService.isEnglish.value;
      final out = <LiveMatch>[];

      for (final item in list) {
        final parsed = _parseFixture(item as Map<String, dynamic>, isEn);
        if (parsed != null) out.add(parsed);
      }

      final sorted = _sortMatches(out);
      await _saveCache(cacheKey, sorted);
      return sorted;
    } catch (_) {
      return _readCache(cacheKey);
    }
  }

  static LiveMatch? _parseFixture(Map<String, dynamic> f, bool isEn) {
    try {
      final fixture = f['fixture'] as Map<String, dynamic>?;
      final league = f['league'] as Map<String, dynamic>?;
      final teams = f['teams'] as Map<String, dynamic>?;
      final goals = f['goals'] as Map<String, dynamic>?;
      final status = fixture?['status'] as Map<String, dynamic>?;

      final homeTeam = teams?['home'] as Map<String, dynamic>?;
      final awayTeam = teams?['away'] as Map<String, dynamic>?;
      final homeNameEn = (homeTeam?['name'] ?? '').toString();
      final awayNameEn = (awayTeam?['name'] ?? '').toString();
      if (homeNameEn.isEmpty || awayNameEn.isEmpty) return null;

      final short = (status?['short'] ?? 'NS').toString();
      final elapsed = status?['elapsed'];

      if (['CANC', 'PST', 'ABD', 'AWD', 'WO'].contains(short)) {
        return null;
      }

      MatchStatus ms;
      String? minute;
      if (['FT', 'AET', 'PEN'].contains(short)) {
        ms = MatchStatus.finished;
      } else if (['1H', '2H', 'ET', 'BT', 'P', 'LIVE', 'INT'].contains(short)) {
        ms = MatchStatus.live;
        minute = elapsed != null ? "$elapsed'" : null;
      } else if (short == 'HT') {
        ms = MatchStatus.halftime;
        minute = 'HT';
      } else {
        ms = MatchStatus.scheduled;
      }

      final kickoff = DateTime.tryParse((fixture?['date'] ?? '').toString())?.toLocal() ?? DateTime.now();

      final leagueIdNum = league?['id'];
      final leagueNameEn = (league?['name'] ?? '').toString();
      final leagueId = _mapLeagueId(leagueIdNum, leagueNameEn);
      final leagueName = isEn ? leagueNameEn : _leagueNameAr(leagueId, leagueNameEn);

      final goalsList = <GoalEvent>[];
      for (final ev in (f['events'] as List? ?? [])) {
        final e = ev as Map<String, dynamic>;
        final type = (e['type'] ?? '').toString().toLowerCase();
        if (type != 'goal') continue;
        final player = (e['player']?['name'] ?? '').toString();
        final tMap = e['time'] as Map<String, dynamic>?;
        final min = tMap?['elapsed'];
        final extra = tMap?['extra'];
        final minStr = min != null ? "$min${extra != null ? '+$extra' : ''}'" : '';
        final teamId = e['team']?['id'];
        final isHome = teamId != null && teamId == homeTeam?['id'];
        if (player.isNotEmpty) {
          goalsList.add(GoalEvent(scorer: player, minute: minStr, isHome: isHome));
        }
      }

      return LiveMatch(
        id: '${fixture?['id']}',
        leagueId: leagueId,
        leagueName: leagueName,
        leagueLogo: (league?['logo'] ?? '').toString(),
        homeTeam: isEn ? homeNameEn : _teamAr(homeNameEn),
        awayTeam: isEn ? awayNameEn : _teamAr(awayNameEn),
        homeLogo: homeTeam?['logo']?.toString(),
        awayLogo: awayTeam?['logo']?.toString(),
        homeScore: (goals?['home'] as num?)?.toInt() ?? 0,
        awayScore: (goals?['away'] as num?)?.toInt() ?? 0,
        status: ms,
        minute: minute,
        kickoff: kickoff,
        venue: fixture?['venue']?['name']?.toString(),
        round: league?['round']?.toString(),
        goals: goalsList,
      );
    } catch (_) {
      return null;
    }
  }

  static String _mapLeagueId(dynamic id, String name) {
    final n = name.toLowerCase();
    switch ('$id') {
      case '39': return 'eng.1';
      case '40': return 'eng.2';
      case '45': return 'eng.fa';
      case '48': return 'eng.league_cup';
      case '140': return 'esp.1';
      case '143': return 'esp.copa_del_rey';
      case '135': return 'ita.1';
      case '137': return 'ita.coppa_italia';
      case '78': return 'ger.1';
      case '81': return 'ger.dfb_pokal';
      case '61': return 'fra.1';
      case '66': return 'fra.coupe_de_france';
      case '88': return 'ned.1';
      case '94': return 'por.1';
      case '203': return 'tur.1';
      case '144': return 'bel.1';
      case '179': return 'sco.1';
      case '2': return 'uefa.champions';
      case '3': return 'uefa.europa';
      case '848': return 'uefa.europa.conf';
      case '531': return 'uefa.super_cup';
      case '233': return 'egy.1';
      case '307': return 'ksa.1';
      case '200': return 'mar.1';
      case '202': return 'tun.1';
      case '186': return 'alg.1';
      case '12': return 'caf.champions';
      case '20': return 'caf.confed';
      case '17':
      case '837': return 'afc.champions';
      case '71': return 'bra.1';
      case '128': return 'arg.1';
      case '13': return 'conmebol.libertadores';
      case '11': return 'conmebol.sudamericana';
      case '1': return 'fifa.world';
      case '4': return 'uefa.euro';
      case '6': return 'caf.nations';
      case '10': return 'fifa.friendly';
    }
    if (n.contains('egypt')) return 'egy.1';
    if (n.contains('saudi')) return 'ksa.1';
    if (n.contains('morocc') || n.contains('botola')) return 'mar.1';
    if (n.contains('tunis')) return 'tun.1';
    if (n.contains('alger')) return 'alg.1';
    if (n.contains('premier league') && n.contains('england')) return 'eng.1';
    if (n.contains('la liga') || n.contains('laliga')) return 'esp.1';
    if (n.contains('serie a') && n.contains('italy')) return 'ita.1';
    if (n.contains('bundesliga') && n.contains('germany')) return 'ger.1';
    if (n.contains('ligue 1')) return 'fra.1';
    if (n.contains('champions league') && n.contains('uefa')) return 'uefa.champions';
    if (n.contains('europa league')) return 'uefa.europa';
    if (n.contains('conference league')) return 'uefa.europa.conf';
    return 'other';
  }

  static String _leagueNameAr(String id, String fallback) {
    const map = {
      'eng.1': 'الدوري الإنجليزي الممتاز',
      'eng.2': 'دوري البطولة الإنجليزية',
      'eng.fa': 'كأس الاتحاد الإنجليزي',
      'eng.league_cup': 'كأس الرابطة الإنجليزية',
      'esp.1': 'الدوري الإسباني',
      'esp.copa_del_rey': 'كأس ملك إسبانيا',
      'ita.1': 'الدوري الإيطالي',
      'ita.coppa_italia': 'كأس إيطاليا',
      'ger.1': 'الدوري الألماني',
      'ger.dfb_pokal': 'كأس ألمانيا',
      'fra.1': 'الدوري الفرنسي',
      'fra.coupe_de_france': 'كأس فرنسا',
      'ned.1': 'الدوري الهولندي',
      'por.1': 'الدوري البرتغالي',
      'tur.1': 'الدوري التركي',
      'bel.1': 'الدوري البلجيكي',
      'sco.1': 'الدوري الاسكتلندي',
      'uefa.champions': 'دوري أبطال أوروبا',
      'uefa.europa': 'الدوري الأوروبي',
      'uefa.europa.conf': 'دوري المؤتمر الأوروبي',
      'uefa.super_cup': 'كأس السوبر الأوروبي',
      'egy.1': 'الدوري المصري الممتاز',
      'mar.1': 'الدوري المغربي',
      'tun.1': 'الدوري التونسي',
      'alg.1': 'الدوري الجزائري',
      'ksa.1': 'الدوري السعودي',
      'caf.champions': 'دوري أبطال أفريقيا',
      'caf.confed': 'كأس الكونفدرالية',
      'afc.champions': 'دوري أبطال آسيا',
      'bra.1': 'الدوري البرازيلي',
      'arg.1': 'الدوري الأرجنتيني',
      'conmebol.libertadores': 'كوبا ليبرتادوريس',
      'conmebol.sudamericana': 'كوبا سودأمريكانا',
      'fifa.world': 'كأس العالم',
      'uefa.euro': 'يورو',
      'caf.nations': 'كأس أمم أفريقيا',
      'fifa.friendly': 'مباريات ودية دولية',
      'other': 'بطولات أخرى',
    };
    return map[id] ?? fallback;
  }

  static String _teamAr(String en) {
    final k = en.toLowerCase().trim();
    const map = {
      'al ahly': 'الأهلي', 'zamalek': 'الزمالك', 'pyramids': 'بيراميدز', 'pyramids fc': 'بيراميدز',
      'al masry': 'المصري', 'ismaily': 'الإسماعيلي', 'ceramica cleopatra': 'سيراميكا كليوباترا',
      'al hilal': 'الهلال', 'al nassr': 'النصر', 'al ittihad': 'الاتحاد', 'al ahli': 'الأهلي السعودي',
      'al shabab': 'الشباب', 'al ettifaq': 'الاتفاق', 'al taawoun': 'التعاون',
      'wydad casablanca': 'الوداد', 'raja casablanca': 'الرجاء', 'far rabat': 'الفتح الرباطي',
      'esperance tunis': 'الترجي', 'etoile du sahel': 'النجم الساحلي', 'club africain': 'النادي الإفريقي',
      'mouloudia algiers': 'المولودية', 'usm algiers': 'اتحاد الجزائر', 'cr belouizdad': 'شباب بلوزداد',
      'chelsea': 'تشيلسي', 'arsenal': 'أرسنال', 'liverpool': 'ليفربول', 'manchester city': 'مانشستر سيتي',
      'manchester united': 'مانشستر يونايتد', 'tottenham': 'توتنهام', 'newcastle': 'نيوكاسل',
      'aston villa': 'أستون فيلا', 'west ham': 'وست هام', 'brighton': 'برايتون', 'everton': 'إيفرتون',
      'real madrid': 'ريال مدريد', 'barcelona': 'برشلونة', 'atletico madrid': 'أتلتيكو مدريد',
      'sevilla': 'إشبيلية', 'real betis': 'ريال بيتيس', 'valencia': 'فالنسيا',
      'bayern munich': 'بايرن ميونخ', 'borussia dortmund': 'دورتموند', 'bayer leverkusen': 'باير ليفركوزن',
      'rb leipzig': 'لايبزيغ', 'paris saint-germain': 'باريس سان جيرمان', 'psg': 'باريس سان جيرمان',
      'marseille': 'مارسيليا', 'monaco': 'موناكو', 'lyon': 'ليون',
      'juventus': 'يوفنتوس', 'inter': 'إنتر ميلان', 'inter milan': 'إنتر ميلان', 'ac milan': 'ميلان',
      'milan': 'ميلان', 'napoli': 'نابولي', 'roma': 'روما', 'lazio': 'لاتسيو',
      'fc porto': 'بورتو', 'porto': 'بورتو', 'benfica': 'بنفيكا', 'sporting cp': 'سبورتينغ لشبونة',
      'braga': 'براغا', 'ajax': 'أياكس', 'psv': 'آيندهوفن', 'feyenoord': 'فينورد',
      'galatasaray': 'غلطة سراي', 'fenerbahce': 'فنربخشة', 'besiktas': 'بشكتاش',
      'boca juniors': 'بوكا جونيورز', 'river plate': 'ريفر بليت', 'flamengo': 'فلامينغو',
      'palmeiras': 'بالميراس', 'santos': 'سانتوس', 'corinthians': 'كورينثيانز',
    };
    if (map.containsKey(k)) return map[k]!;
    for (final e in map.entries) {
      if (k.contains(e.key)) return e.value;
    }
    return en;
  }

  static List<LiveMatch> _sortMatches(List<LiveMatch> list) {
    final copy = List<LiveMatch>.from(list);
    copy.sort((a, b) {
      final pa = _leaguePriority(a.leagueId);
      final pb = _leaguePriority(b.leagueId);
      if (pa != pb) return pa.compareTo(pb);
      final la = (a.status == MatchStatus.live || a.status == MatchStatus.halftime) ? 0 : 1;
      final lb = (b.status == MatchStatus.live || b.status == MatchStatus.halftime) ? 0 : 1;
      if (la != lb) return la.compareTo(lb);
      return a.kickoff.compareTo(b.kickoff);
    });
    return copy;
  }

  static int _leaguePriority(String id) {
    switch (id) {
      case 'eng.1': return 0;
      case 'esp.1': return 1;
      case 'ita.1': return 2;
      case 'ger.1': return 3;
      case 'fra.1': return 4;
      case 'uefa.champions': return 5;
      case 'uefa.europa':
      case 'uefa.europa.conf':
      case 'uefa.super_cup': return 6;
      case 'egy.1': return 7;
      case 'ksa.1': return 8;
      case 'mar.1':
      case 'tun.1':
      case 'alg.1': return 9;
      case 'caf.champions':
      case 'caf.confed':
      case 'afc.champions':
      case 'caf.nations': return 10;
      case 'eng.fa':
      case 'eng.league_cup':
      case 'esp.copa_del_rey':
      case 'ita.coppa_italia':
      case 'ger.dfb_pokal':
      case 'fra.coupe_de_france': return 11;
      case 'ned.1':
      case 'por.1':
      case 'tur.1':
      case 'bel.1':
      case 'sco.1':
      case 'eng.2': return 12;
      case 'bra.1':
      case 'arg.1':
      case 'conmebol.libertadores':
      case 'conmebol.sudamericana': return 13;
      case 'fifa.world':
      case 'uefa.euro':
      case 'fifa.friendly': return 14;
      default: return 99;
    }
  }

  static Future<void> _saveCache(String key, List<LiveMatch> list) async {
    try {
      await Hive.box('matches_cache').put(key, jsonEncode(list.map(_toJson).toList()));
    } catch (_) {}
  }

  static List<LiveMatch> _readCache(String key) {
    try {
      final raw = Hive.box('matches_cache').get(key);
      if (raw != null) {
        return (jsonDecode(raw as String) as List)
            .map((j) => _fromJson(j as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  static Map<String, dynamic> _toJson(LiveMatch m) => {
        'id': m.id, 'leagueId': m.leagueId, 'leagueName': m.leagueName,
        'home': m.homeTeam, 'away': m.awayTeam,
        'homeLogo': m.homeLogo, 'awayLogo': m.awayLogo,
        'hs': m.homeScore, 'as': m.awayScore,
        'status': m.status.name, 'minute': m.minute,
        'kickoff': m.kickoff.toIso8601String(),
        'venue': m.venue, 'round': m.round,
        'goals': m.goals.map((g) => {'s': g.scorer, 'm': g.minute, 'h': g.isHome}).toList(),
      };

  static LiveMatch _fromJson(Map<String, dynamic> j) => LiveMatch(
        id: j['id'], leagueId: j['leagueId'], leagueName: j['leagueName'], leagueLogo: '',
        homeTeam: j['home'], awayTeam: j['away'],
        homeLogo: j['homeLogo'], awayLogo: j['awayLogo'],
        homeScore: j['hs'] ?? 0, awayScore: j['as'] ?? 0,
        status: MatchStatus.values.firstWhere((s) => s.name == j['status'], orElse: () => MatchStatus.scheduled),
        minute: j['minute'], kickoff: DateTime.parse(j['kickoff']),
        venue: j['venue'], round: j['round'],
        goals: (j['goals'] as List? ?? []).map((g) => GoalEvent(scorer: g['s'], minute: g['m'], isHome: g['h'])).toList(),
      );
}
