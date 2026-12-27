import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';
import '../models/match_models.dart';

class EspnService {
  static const _base = 'https://site.api.espn.com/apis/site/v2/sports/soccer';

  static const List<Map<String, String>> leagues = [
    {'id': 'eng.1', 'ar': 'الدوري الإنجليزي', 'en': 'Premier League'},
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
    {'id': 'uefa.champions', 'ar': 'دوري أبطال أوروبا', 'en': 'UEFA Champions League'},
    {'id': 'uefa.europa', 'ar': 'الدوري الأوروبي', 'en': 'UEFA Europa League'},
    {'id': 'uefa.europa.conf', 'ar': 'دوري المؤتمر الأوروبي', 'en': 'UEFA Conference League'},
    {'id': 'uefa.super_cup', 'ar': 'كأس السوبر الأوروبي', 'en': 'UEFA Super Cup'},
  ];

  static Future<List<LiveMatch>> fetchMatchesForDate(DateTime date) async {
    final ymd = DateFormat('yyyyMMdd').format(date);
    final cacheKey = 'espn_matches_v3_$ymd';

    try {
      final results = await Future.wait(
        leagues.map((lg) => _fetchLeague(lg, ymd)),
      );

      final all = <LiveMatch>[];
      for (final list in results) {
        all.addAll(list);
      }
      all.sort((a, b) => a.kickoff.compareTo(b.kickoff));

      final box = Hive.box('matches_cache');
      await box.put(cacheKey, jsonEncode(all.map(_toJson).toList()));
      return all;
    } catch (_) {
      final box = Hive.box('matches_cache');
      final raw = box.get(cacheKey) ?? box.get('espn_matches_v2_$ymd');
      if (raw != null) {
        return (jsonDecode(raw as String) as List)
            .map((j) => _fromJson(j as Map<String, dynamic>))
            .toList();
      }
      return [];
    }
  }

  static Future<List<LiveMatch>> _fetchLeague(
    Map<String, String> league,
    String ymd,
  ) async {
    try {
      final url = Uri.parse('$_base/${league['id']}/scoreboard?dates=$ymd');
      final res = await http.get(url).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return [];
      final data = jsonDecode(res.body);
      final events = (data['events'] as List?) ?? [];
      return events
          .map((e) => _parseEvent(e as Map<String, dynamic>, league))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static LiveMatch _parseEvent(
    Map<String, dynamic> e,
    Map<String, String> league,
  ) {
    final comp = (e['competitions'] as List).first as Map<String, dynamic>;
    final competitors = comp['competitors'] as List;
    final home = competitors
        .firstWhere((c) => c['homeAway'] == 'home') as Map<String, dynamic>;
    final away = competitors
        .firstWhere((c) => c['homeAway'] == 'away') as Map<String, dynamic>;

    final statusType =
        (comp['status'] as Map<String, dynamic>)['type'] as Map<String, dynamic>;
    final state = statusType['state'] as String? ?? 'pre';
    final detail = statusType['detail'] as String? ?? '';

    MatchStatus ms;
    String? minute;
    if (state == 'in') {
      ms = detail.toLowerCase().contains('half')
          ? MatchStatus.halftime
          : MatchStatus.live;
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
        goals.add(GoalEvent(
          scorer: scorer,
          minute: clock.toString(),
          isHome: isHome,
        ));
      }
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
        'goals': m.goals
            .map((g) => {'s': g.scorer, 'm': g.minute, 'h': g.isHome})
            .toList(),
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
            .map((g) => GoalEvent(
                  scorer: g['s'],
                  minute: g['m'],
                  isHome: g['h'],
                ))
            .toList(),
      );
}
