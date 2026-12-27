import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';
import '../models/match_models.dart';

class EspnService {
  static const _base = 'https://site.api.espn.com/apis/site/v2/sports/soccer';

  static const List<Map<String, String>> leagues = [
    {'id': 'eng.1', 'ar': 'الدوري الإنجليزي', 'en': 'Premier League'},
    {'id': 'eng.2', 'ar': 'دوري البطولة الإنجليزية', 'en': 'Championship'},
    {'id': 'eng.fa', 'ar': 'كأس الاتحاد الإنجليزي', 'en': 'FA Cup'},
    {'id': 'eng.league_cup', 'ar': 'كأس الرابطة الإنجليزية', 'en': 'EFL Cup'},
    {'id': 'esp.1', 'ar': 'الدوري الإسباني', 'en': 'La Liga'},
    {'id': 'esp.copa_del_rey', 'ar': 'كأس ملك إسبانيا', 'en': 'Copa del Rey'},
    {'id': 'ita.1', 'ar': 'الدوري الإيطالي', 'en': 'Serie A'},
    {'id': 'ita.coppa_italia', 'ar': 'كأس إيطاليا', 'en': 'Coppa Italia'},
    {'id': 'ger.1', 'ar': 'الدوري الألماني', 'en': 'Bundesliga'},
    {'id': 'ger.dfb_pokal', 'ar': 'كأس ألمانيا', 'en': 'DFB Pokal'},
    {'id': 'fra.1', 'ar': 'الدوري الفرنسي', 'en': 'Ligue 1'},
    {'id': 'fra.coupe_de_france', 'ar': 'كأس فرنسا', 'en': 'Coupe de France'},
    {'id': 'ned.1', 'ar': 'الدوري الهولندي', 'en': 'Eredivisie'},
    {'id': 'por.1', 'ar': 'الدوري البرتغالي', 'en': 'Primeira Liga'},
    {'id': 'tur.1', 'ar': 'الدوري التركي', 'en': 'Süper Lig'},
    {'id': 'bel.1', 'ar': 'الدوري البلجيكي', 'en': 'Belgian Pro League'},
    {'id': 'sco.1', 'ar': 'الدوري الاسكتلندي', 'en': 'Scottish Premiership'},
    {'id': 'uefa.champions', 'ar': 'دوري أبطال أوروبا', 'en': 'UEFA Champions League'},
    {'id': 'uefa.europa', 'ar': 'الدوري الأوروبي', 'en': 'UEFA Europa League'},
    {'id': 'uefa.europa.conf', 'ar': 'دوري المؤتمر الأوروبي', 'en': 'UEFA Conference League'},
    {'id': 'uefa.super_cup', 'ar': 'كأس السوبر الأوروبي', 'en': 'UEFA Super Cup'},
    {'id': 'egy.1', 'ar': 'الدوري المصري', 'en': 'Egyptian Premier League'},
    {'id': 'mar.1', 'ar': 'الدوري المغربي', 'en': 'Botola Pro'},
    {'id': 'tun.1', 'ar': 'الدوري التونسي', 'en': 'Tunisian Ligue 1'},
    {'id': 'alg.1', 'ar': 'الدوري الجزائري', 'en': 'Algerian Ligue 1'},
    {'id': 'ksa.1', 'ar': 'الدوري السعودي', 'en': 'Saudi Pro League'},
    {'id': 'caf.champions', 'ar': 'دوري أبطال أفريقيا', 'en': 'CAF Champions League'},
    {'id': 'caf.confed', 'ar': 'كأس الكونفدرالية', 'en': 'CAF Confederation Cup'},
    {'id': 'afc.champions', 'ar': 'دوري أبطال آسيا', 'en': 'AFC Champions League'},
    {'id': 'bra.1', 'ar': 'الدوري البرازيلي', 'en': 'Brazilian Serie A'},
    {'id': 'arg.1', 'ar': 'الدوري الأرجنتيني', 'en': 'Argentine Primera'},
    {'id': 'conmebol.libertadores', 'ar': 'كوبا ليبرتادوريس', 'en': 'Copa Libertadores'},
    {'id': 'conmebol.sudamericana', 'ar': 'كوبا سودأمريكانا', 'en': 'Copa Sudamericana'},
    {'id': 'fifa.world', 'ar': 'كأس العالم', 'en': 'FIFA World Cup'},
    {'id': 'uefa.euro', 'ar': 'يورو', 'en': 'UEFA Euro'},
    {'id': 'caf.nations', 'ar': 'كأس أمم أفريقيا', 'en': 'Africa Cup of Nations'},
    {'id': 'fifa.friendly', 'ar': 'مباريات ودية دولية', 'en': 'International Friendly'},
    {'id': 'club.friendly', 'ar': 'مباريات ودية أندية دول', 'en': 'Club Friendly'},
  ];

  static Future<List<LiveMatch>> fetchMatchesForDate(DateTime date) async {
    final ymd = DateFormat('yyyyMMdd').format(date);
    final iso = DateFormat('yyyy-MM-dd').format(date);
    final cacheKey = 'espn_matches_v4_$ymd';

    try {
      final results = await Future.wait(leagues.map((lg) => _fetchLeague(lg, ymd)));
      final all = <LiveMatch>[];
      for (final list in results) {
        all.addAll(list);
      }

      final tsdb = await _fetchTheSportsDb(iso);
      final existing = all.map((m) => _key(m.homeTeam, m.awayTeam)).toSet();
      for (final m in tsdb) {
        if (existing.add(_key(m.homeTeam, m.awayTeam))) all.add(m);
      }

      all.sort((a, b) => a.kickoff.compareTo(b.kickoff));
      final box = Hive.box('matches_cache');
      await box.put(cacheKey, jsonEncode(all.map(_toJson).toList()));
      return all;
    } catch (_) {
      final box = Hive.box('matches_cache');
      final raw = box.get(cacheKey) ?? box.get('espn_matches_v3_$ymd');
      if (raw != null) {
        return (jsonDecode(raw as String) as List)
            .map((j) => _fromJson(j as Map<String, dynamic>))
            .toList();
      }
      return [];
    }
  }

  static Future<List<LiveMatch>> _fetchLeague(Map<String, String> league, String ymd) async {
    try {
      final url = Uri.parse('$_base/${league['id']}/scoreboard?dates=$ymd');
      final res = await http.get(url).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return [];
      final data = jsonDecode(res.body);
      final events = (data['events'] as List?) ?? [];
      return events.map((e) => _parseEvent(e as Map<String, dynamic>, league)).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<List<LiveMatch>> _fetchTheSportsDb(String iso) async {
    try {
      final url = Uri.parse('https://www.thesportsdb.com/api/v1/json/3/eventsday.php?d=$iso&s=Soccer');
      final res = await http.get(url).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return [];
      final data = jsonDecode(res.body);
      final events = (data['events'] as List?) ?? [];

      const keywords = [
        'Egyptian', 'Botola', 'Moroccan', 'Tunisian', 'Algerian', 'Saudi',
        'CAF', 'AFC', 'African', 'Asian', 'Confederation',
        'Brazilian', 'Argentine', 'Libertadores', 'Sudamericana',
        'World Cup', 'Euro', 'Africa Cup', 'Friendly', 'Champions League', 'Europa',
      ];

      final out = <LiveMatch>[];
      for (final e in events) {
        final map = e as Map<String, dynamic>;
        final leagueName = (map['strLeague'] ?? '').toString();
        if (!keywords.any((k) => leagueName.toLowerCase().contains(k.toLowerCase()))) continue;
        final home = (map['strHomeTeam'] ?? '').toString();
        final away = (map['strAwayTeam'] ?? '').toString();
        if (home.isEmpty || away.isEmpty) continue;

        DateTime kickoff;
        try {
          kickoff = DateTime.parse('${map['dateEvent'] ?? iso} ${map['strTime'] ?? '00:00:00'}').toLocal();
        } catch (_) {
          kickoff = DateTime.parse(iso);
        }
        final hs = int.tryParse('${map['intHomeScore'] ?? ''}') ?? 0;
        final as = int.tryParse('${map['intAwayScore'] ?? ''}') ?? 0;
        final st = (map['strStatus'] ?? '').toString().toLowerCase();
        MatchStatus ms = MatchStatus.scheduled;
        if (st.contains('match finished') || st.contains('ft')) ms = MatchStatus.finished;
        if (st.contains('live') || st.contains('1h') || st.contains('2h')) ms = MatchStatus.live;

        out.add(LiveMatch(
          id: 'tsdb_${map['idEvent'] ?? '${home}_$away'}',
          leagueId: _leagueIdFromName(leagueName),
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
    } catch (_) {
      return [];
    }
  }

  static String _leagueIdFromName(String name) {
    final n = name.toLowerCase();
    if (n.contains('egypt')) return 'egy.1';
    if (n.contains('morocco') || n.contains('botola')) return 'mar.1';
    if (n.contains('tunisia')) return 'tun.1';
    if (n.contains('algeria')) return 'alg.1';
    if (n.contains('saudi')) return 'ksa.1';
    if (n.contains('caf champions')) return 'caf.champions';
    if (n.contains('confederation')) return 'caf.confed';
    if (n.contains('afc')) return 'afc.champions';
    if (n.contains('brazil')) return 'bra.1';
    if (n.contains('argentin')) return 'arg.1';
    if (n.contains('libertadores')) return 'conmebol.libertadores';
    if (n.contains('sudamericana')) return 'conmebol.sudamericana';
    if (n.contains('world cup')) return 'fifa.world';
    if (n.contains('euro')) return 'uefa.euro';
    if (n.contains('africa cup')) return 'caf.nations';
    if (n.contains('champions league')) return 'uefa.champions';
    if (n.contains('europa')) return 'uefa.europa';
    return 'club.friendly';
  }

  static String _key(String h, String a) => '${h.toLowerCase().trim()}_${a.toLowerCase().trim()}';

  static LiveMatch _parseEvent(Map<String, dynamic> e, Map<String, String> league) {
    final comp = (e['competitions'] as List).first as Map<String, dynamic>;
    final comps = comp['competitors'] as List;
    final home = comps.firstWhere((c) => c['homeAway'] == 'home') as Map<String, dynamic>;
    final away = comps.firstWhere((c) => c['homeAway'] == 'away') as Map<String, dynamic>;
    final st = (comp['status'] as Map<String, dynamic>)['type'] as Map<String, dynamic>;
    final state = st['state'] as String? ?? 'pre';
    final detail = st['detail'] as String? ?? '';

    MatchStatus ms;
    String? minute;
    if (state == 'in') {
      ms = detail.toLowerCase().contains('half') ? MatchStatus.halftime : MatchStatus.live;
      minute = detail;
    } else if (state == 'post') {
      ms = MatchStatus.finished;
    } else {
      ms = MatchStatus.scheduled;
    }

    final goals = <GoalEvent>[];
    for (final d in (comp['details'] as List? ?? [])) {
      final dMap = d as Map<String, dynamic>;
      final t = (dMap['type']?['text'] ?? '').toString().toLowerCase();
      if (!t.contains('goal')) continue;
      final clock = dMap['clock']?['displayValue'] ?? '';
      final ath = dMap['athletesInvolved'] as List? ?? [];
      final scorer = ath.isNotEmpty ? (ath.first['displayName'] ?? '').toString() : '';
      final isHome = dMap['team']?['id']?.toString() == home['team']['id']?.toString();
      if (scorer.isNotEmpty) goals.add(GoalEvent(scorer: scorer, minute: clock.toString(), isHome: isHome));
    }

    return LiveMatch(
      id: e['id'].toString(),
      leagueId: league['id']!,
      leagueName: league['en']!,
      leagueLogo: '',
      homeTeam: home['team']['displayName'] ?? '',
      awayTeam: away['team']['displayName'] ?? '',
      homeLogo: home['team']['logo']?.toString(),
      awayLogo: away['team']['logo']?.toString(),
      homeScore: int.tryParse(home['score']?.toString() ?? '0') ?? 0,
      awayScore: int.tryParse(away['score']?.toString() ?? '0') ?? 0,
      status: ms,
      minute: minute,
      kickoff: DateTime.parse(e['date'].toString()).toLocal(),
      venue: comp['venue']?['fullName']?.toString(),
      round: e['week']?['number']?.toString(),
      goals: goals,
    );
  }

  static Map<String, dynamic> _toJson(LiveMatch m) => {
        'id': m.id, 'leagueId': m.leagueId, 'leagueName': m.leagueName,
        'home': m.homeTeam, 'away': m.awayTeam,
        'homeLogo': m.homeLogo, 'awayLogo': m.awayLogo,
        'hs': m.homeScore, 'as': m.awayScore,
        'status': m.status.name, 'minute': m.minute,
        'kickoff': m.kickoff.toIso8601String(), 'venue': m.venue, 'round': m.round,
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
