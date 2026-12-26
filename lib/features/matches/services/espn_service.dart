import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';
import '../models/match_models.dart';

class EspnService {
  static const _base = 'https://site.api.espn.com/apis/site/v2/sports/soccer';

  /// الدوريات المدعومة — تقدر تزود عليها بسهولة
  static const List<Map<String, String>> leagues = [
    {'id': 'eng.1', 'ar': 'الدوري الإنجليزي', 'en': 'Premier League'},
    {'id': 'esp.1', 'ar': 'الدوري الإسباني', 'en': 'La Liga'},
    {'id': 'ita.1', 'ar': 'الدوري الإيطالي', 'en': 'Serie A'},
    {'id': 'ger.1', 'ar': 'الدوري الألماني', 'en': 'Bundesliga'},
    {'id': 'fra.1', 'ar': 'الدوري الفرنسي', 'en': 'Ligue 1'},
    {'id': 'ned.1', 'ar': 'الدوري الهولندي', 'en': 'Eredivisie'},
    {'id': 'por.1', 'ar': 'الدوري البرتغالي', 'en': 'Primeira Liga'},
    {'id': 'tur.1', 'ar': 'الدوري التركي', 'en': 'Süper Lig'},
    {'id': 'uefa.champions', 'ar': 'دوري أبطال أوروبا', 'en': 'UEFA Champions League'},
    {'id': 'uefa.europa', 'ar': 'الدوري الأوروبي', 'en': 'UEFA Europa League'},
    {'id': 'eng.2', 'ar': 'دوري البطولة الإنجليزية', 'en': 'Championship'},
  ];

  static Future<List<LiveMatch>> fetchMatchesForDate(DateTime date) async {
    final ymd = DateFormat('yyyyMMdd').format(date);
    final cacheKey = 'espn_matches_$ymd';

    try {
      final results = await Future.wait(leagues.map((lg) => _fetchLeague(lg, ymd)));
      final all = <LiveMatch>[];
      for (final list in results) all.addAll(list);
      all.sort((a, b) => a.kickoff.compareTo(b.kickoff));

      // Cache
      final box = Hive.box('matches_cache');
      await box.put(cacheKey, jsonEncode(all.map(_toJson).toList()));
      return all;
    } catch (e) {
      // Fallback: cache
      final box = Hive.box('matches_cache');
      final raw = box.get(cacheKey);
      if (raw != null) {
        final list = (jsonDecode(raw as String) as List)
            .map((j) => _fromJson(j as Map<String, dynamic>))
            .toList();
        return list;
      }
      return [];
    }
  }

  static Future<List<LiveMatch>> _fetchLeague(Map<String, String> league, String ymd) async {
    final url = Uri.parse('$_base/${league['id']}/scoreboard?dates=$ymd');
    final res = await http.get(url).timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) return [];
    final data = jsonDecode(res.body);
    final events = (data['events'] as List?) ?? [];
    return events.map((e) => _parseEvent(e as Map<String, dynamic>, league)).toList();
  }

  static LiveMatch _parseEvent(Map<String, dynamic> e, Map<String, String> league) {
    final comp = (e['competitions'] as List).first as Map<String, dynamic>;
    final competitors = comp['competitors'] as List;
    final home = competitors.firstWhere((c) => c['homeAway'] == 'home') as Map<String, dynamic>;
    final away = competitors.firstWhere((c) => c['homeAway'] == 'away') as Map<String, dynamic>;

    final statusType = (comp['status'] as Map<String, dynamic>)['type'] as Map<String, dynamic>;
    final state = statusType['state'] as String? ?? 'pre';
    final detail = statusType['detail'] as String? ?? '';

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
    final details = (comp['details'] as List?) ?? [];
    for (final d in details) {
      final dMap = d as Map<String, dynamic>;
      final typeText = (dMap['type']?['text'] ?? '').toString().toLowerCase();
      if (!typeText.contains('goal')) continue;
      final clock = dMap['clock']?['displayValue'] ?? '';
      final athletes = dMap['athletesInvolved'] as List? ?? [];
      final scorer = athletes.isNotEmpty
          ? (athletes.first['displayName'] ?? '').toString()
          : '';
      final teamId = dMap['team']?['id']?.toString();
      final isHome = teamId == home['team']['id']?.toString();
      if (scorer.isNotEmpty) {
        goals.add(GoalEvent(scorer: scorer, minute: clock.toString(), isHome: isHome));
      }
    }

    return LiveMatch(
      id: e['id'].toString(),
      leagueId: league['id']!,
      leagueName: league['en']!,
      leagueLogo: '', // نحطها لاحقاً من ثابت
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

  /// يجيب تفاصيل الماتش (التشكيل الأساسي)
  static Future<LiveMatch> fetchDetails(LiveMatch match) async {
    try {
      final url = Uri.parse('$_base/${match.leagueId}/summary?event=${match.id}');
      final res = await http.get(url).timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return match;
      final data = jsonDecode(res.body);
      final rosters = data['rosters'] as List? ?? [];
      TeamLineup? homeLineup;
      TeamLineup? awayLineup;

      for (final r in rosters) {
        final rMap = r as Map<String, dynamic>;
        final teamName = rMap['team']?['displayName']?.toString() ?? '';
        final formation = rMap['formation']?.toString();
        final players = <LineupPlayer>[];
        final roster = rMap['roster'] as List? ?? [];

        for (final p in roster) {
          final pMap = p as Map<String, dynamic>;
          final starter = pMap['starter'] == true;
          if (!starter) continue;
          final pos = (pMap['position']?['abbreviation'] ?? 'M').toString();
          final name = pMap['athlete']?['displayName']?.toString() ?? '';
          final number = pMap['athlete']?['jersey']?.toString();
          players.add(LineupPlayer(
            name: name,
            number: number,
            position: pos,
            x: 0.5,
            y: 0.5,
            isGoalkeeper: pos == 'G',
          ));
        }

        // توزيع اللاعبين على الملعب حسب الخطة
        final positioned = _distributePlayers(players, formation);
        final teamLineup = TeamLineup(teamName: teamName, formation: formation, players: positioned);

        if (teamName.toLowerCase() == match.homeTeam.toLowerCase()) {
          homeLineup = teamLineup;
        } else if (teamName.toLowerCase() == match.awayTeam.toLowerCase()) {
          awayLineup = teamLineup;
        } else if (homeLineup == null) {
          homeLineup = teamLineup;
        } else {
          awayLineup = teamLineup;
        }
      }

      return match.copyWith(homeLineup: homeLineup, awayLineup: awayLineup);
    } catch (_) {
      return match;
    }
  }

  /// توزيع اللاعبين على الملعب بالخطة (4-3-3 / 4-2-3-1 / ...)
  static List<LineupPlayer> _distributePlayers(List<LineupPlayer> players, String? formation) {
    final gk = players.where((p) => p.isGoalkeeper).toList();
    final defs = players.where((p) => p.position == 'D').toList();
    final mids = players.where((p) => p.position == 'M').toList();
    final fwds = players.where((p) => p.position == 'F').toList();

    final out = <LineupPlayer>[];

    // GK
    for (final p in gk) {
      out.add(LineupPlayer(name: p.name, number: p.number, position: p.position, x: 0.5, y: 0.92, isGoalkeeper: true));
    }

    double spread(int i, int count) {
      if (count <= 1) return 0.5;
      const start = 0.12;
      const end = 0.88;
      return start + (end - start) * i / (count - 1);
    }

    for (int i = 0; i < defs.length; i++) {
      final p = defs[i];
      out.add(LineupPlayer(name: p.name, number: p.number, position: p.position, x: spread(i, defs.length), y: 0.75));
    }
    for (int i = 0; i < mids.length; i++) {
      final p = mids[i];
      out.add(LineupPlayer(name: p.name, number: p.number, position: p.position, x: spread(i, mids.length), y: 0.52));
    }
    for (int i = 0; i < fwds.length; i++) {
      final p = fwds[i];
      out.add(LineupPlayer(name: p.name, number: p.number, position: p.position, x: spread(i, fwds.length), y: 0.25));
    }
    return out;
  }

  // ===== JSON Helpers للكاش =====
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
    minute: j['minute'],
    kickoff: DateTime.parse(j['kickoff']),
    venue: j['venue'], round: j['round'],
    goals: (j['goals'] as List? ?? []).map((g) => GoalEvent(
      scorer: g['s'], minute: g['m'], isHome: g['h'],
    )).toList(),
  );
}
