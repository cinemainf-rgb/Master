import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';
import '../../../core/services/language_service.dart';
import '../models/match_models.dart';

class EspnService {
  // استخدام TheSportsDB كمصدر أساسي لضمان ظهور المباريات
  static const _baseSportsDb = 'https://www.thesportsdb.com/api/v1/json/3/eventsday.php';

  static Future<List<LiveMatch>> fetchMatchesForDate(DateTime date) async {
    final iso = DateFormat('yyyy-MM-dd').format(date);
    final cacheKey = 'matches_v8_$iso';

    try {
      // 1. جلب البيانات من TheSportsDB
      final list = await _fetchSportsDb(iso);
      if (list.isNotEmpty) {
        final sorted = _sortMatches(list);
        await _saveCache(cacheKey, sorted);
        return sorted;
      }
    } catch (_) {}

    // 2. في حالة الفشل، حاول استخدام الكاش المحلي
    return _readCache(cacheKey);
  }

  static Future<List<LiveMatch>> _fetchSportsDb(String iso) async {
    final url = Uri.parse('$_baseSportsDb?d=$iso&s=Soccer');
    final res = await http.get(url).timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) return [];

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final events = (data['events'] as List?) ?? [];
    final isEn = LanguageService.isEnglish.value;
    final out = <LiveMatch>[];

    for (final e in events) {
      final map = e as Map<String, dynamic>;
      final home = (map['strHomeTeam'] ?? '').toString();
      final away = (map['strAwayTeam'] ?? '').toString();
      if (home.isEmpty || away.isEmpty) continue;

      DateTime kickoff;
      try {
        kickoff = DateTime.parse('${map['dateEvent'] ?? iso} ${map['strTime'] ?? '00:00:00'}').toLocal();
      } catch (_) {
        kickoff = DateTime.parse(iso);
      }

      final hs = _toInt(map['intHomeScore']);
      final as = _toInt(map['intAwayScore']);
      final st = (map['strStatus'] ?? '').toString().toLowerCase();
      MatchStatus ms = MatchStatus.scheduled;
      if (st.contains('match finished') || st.contains('ft')) ms = MatchStatus.finished;
      if (st.contains('live') || st.contains('1h') || st.contains('2h')) ms = MatchStatus.live;

      final leagueId = _leagueIdFromText((map['strLeague'] ?? '').toString());
      final leagueName = isEn
          ? (map['strLeague'] ?? '').toString()
          : _leagueNameAr(leagueId, (map['strLeague'] ?? '').toString());

      out.add(LiveMatch(
        id: 'tsdb_${map['idEvent'] ?? '${home}_$away'}',
        leagueId: leagueId,
        leagueName: leagueName,
        leagueLogo: '',
        homeTeam: home,
        awayTeam: away,
        homeLogo: map['strHomeTeamBadge']?.toString(),
        awayLogo: map['strAwayTeamBadge']?.toString(),
        homeScore: hs,
        awayScore: as,
        status: ms,
        kickoff: kickoff,
        venue: map['strVenue']?.toString(),
      ));
    }
    return out;
  }

  // ====== الترتيب والخرائط ======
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
      case 'uefa.europa.conf': return 6;
      case 'egy.1': return 7;
      case 'ksa.1': return 8;
      case 'caf.champions':
      case 'caf.confed':
      case 'caf.nations': return 9;
      case 'eng.fa':
      case 'eng.league_cup':
      case 'esp.copa_del_rey':
      case 'ita.coppa_italia':
      case 'ger.dfb_pokal':
      case 'fra.coupe_de_france': return 10;
      case 'ned.1':
      case 'por.1':
      case 'tur.1':
      case 'bel.1':
      case 'sco.1': return 11;
      case 'bra.1':
      case 'arg.1':
      case 'conmebol.libertadores':
      case 'conmebol.sudamericana': return 12;
      case 'fifa.world':
      case 'uefa.euro': return 13;
      default: return 99;
    }
  }

  static String _leagueIdFromText(String name) {
    final n = name.toLowerCase().trim();
    if (n.contains('premier league') && !n.contains('women')) return 'eng.1';
    if (n.contains('championship')) return 'eng.2';
    if (n.contains('fa cup')) return 'eng.fa';
    if (n.contains('efl cup') || n.contains('carabao')) return 'eng.league_cup';
    if (n.contains('laliga') || n.contains('la liga')) return 'esp.1';
    if (n.contains('copa del rey')) return 'esp.copa_del_rey';
    if (n.contains('serie a')) return 'ita.1';
    if (n.contains('coppa italia')) return 'ita.coppa_italia';
    if (n.contains('bundesliga')) return 'ger.1';
    if (n.contains('dfb') || n.contains('pokal')) return 'ger.dfb_pokal';
    if (n.contains('ligue 1')) return 'fra.1';
    if (n.contains('coupe de france')) return 'fra.coupe_de_france';
    if (n.contains('eredivisie')) return 'ned.1';
    if (n.contains('primeira liga') || n.contains('liga portugal')) return 'por.1';
    if (n.contains('süper lig') || n.contains('super lig')) return 'tur.1';
    if (n.contains('pro league')) return 'bel.1';
    if (n.contains('premiership')) return 'sco.1';
    if (n.contains('champions league') && !n.contains('asia') && !n.contains('africa')) return 'uefa.champions';
    if (n.contains('europa league')) return 'uefa.europa';
    if (n.contains('conference league')) return 'uefa.europa.conf';
    if (n.contains('egypt')) return 'egy.1';
    if (n.contains('saudi')) return 'ksa.1';
    if (n.contains('botola') || n.contains('morocc')) return 'mar.1';
    if (n.contains('tunis')) return 'tun.1';
    if (n.contains('alger')) return 'alg.1';
    if (n.contains('caf') && n.contains('champions')) return 'caf.champions';
    if (n.contains('confederation')) return 'caf.confed';
    if (n.contains('afc')) return 'afc.champions';
    if (n.contains('africa cup')) return 'caf.nations';
    if (n.contains('brasileir') || n.contains('brazil')) return 'bra.1';
    if (n.contains('argentin')) return 'arg.1';
    if (n.contains('libertadores')) return 'conmebol.libertadores';
    if (n.contains('sudamericana')) return 'conmebol.sudamericana';
    if (n.contains('world cup')) return 'fifa.world';
    if (n.contains('euro') && !n.contains('europa')) return 'uefa.euro';
    if (n.contains('friendly')) return 'club.friendly';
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
      'club.friendly': 'مباريات ودية',
    };
    return map[id] ?? fallback;
  }

  // ====== كاش JSON ======
  static Future<void> _saveCache(String key, List<LiveMatch> list) async {
    try {
      final box = Hive.box('matches_cache');
      await box.put(key, jsonEncode(list.map(_toJson).toList()));
    } catch (_) {}
  }

  static List<LiveMatch> _readCache(String key) {
    try {
      final box = Hive.box('matches_cache');
      final raw = box.get(key);
      if (raw != null) {
        return (jsonDecode(raw as String) as List)
            .map((j) => _fromJson(j as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  static int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('${v ?? ''}') ?? 0;
  }

  static Map<String, dynamic> _toJson(LiveMatch m) => {
        'id': m.id,
        'leagueId': m.leagueId,
        'leagueName': m.leagueName,
        'home': m.homeTeam,
        'away': m.awayTeam,
        'homeLogo': m.homeLogo,
        'awayLogo': m.awayLogo,
        'hs': m.homeScore,
        'as': m.awayScore,
        'status': m.status.name,
        'minute': m.minute,
        'kickoff': m.kickoff.toIso8601String(),
        'venue': m.venue,
        'round': m.round,
        'goals': m.goals.map((g) => {'s': g.scorer, 'm': g.minute, 'h': g.isHome}).toList(),
      };

  static LiveMatch _fromJson(Map<String, dynamic> j) => LiveMatch(
        id: j['id'],
        leagueId: j['leagueId'],
        leagueName: j['leagueName'],
        leagueLogo: '',
        homeTeam: j['home'],
        awayTeam: j['away'],
        homeLogo: j['homeLogo'],
        awayLogo: j['awayLogo'],
        homeScore: j['hs'] ?? 0,
        awayScore: j['as'] ?? 0,
        status: MatchStatus.values.firstWhere(
          (s) => s.name == j['status'],
          orElse: () => MatchStatus.scheduled,
        ),
        minute: j['minute'],
        kickoff: DateTime.parse(j['kickoff']),
        venue: j['venue'],
        round: j['round'],
        goals: (j['goals'] as List? ?? [])
            .map((g) => GoalEvent(scorer: g['s'], minute: g['m'], isHome: g['h']))
            .toList(),
      );
}
