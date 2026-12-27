import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';
import '../models/match_models.dart';

class MatchesApiService {
  static const _base = 'https://site.api.espn.com/apis/site/v2/sports/soccer';

  static const List<Map<String, String>> leagues = [
    {'id': 'eng.1', 'ar': 'الدوري الإنجليزي', 'en': 'Premier League'},
    {'id': 'esp.1', 'ar': 'الدوري الإسباني', 'en': 'La Liga'},
    {'id': 'ita.1', 'ar': 'الدوري الإيطالي', 'en': 'Serie A'},
    {'id': 'ger.1', 'ar': 'الدوري الألماني', 'en': 'Bundesliga'},
    {'id': 'fra.1', 'ar': 'الدوري الفرنسي', 'en': 'Ligue 1'},
    {'id': 'ned.1', 'ar': 'الدوري الهولندي', 'en': 'Eredivisie'},
    {'id': 'por.1', 'ar': 'الدوري البرتغالي', 'en': 'Primeira Liga'},
    {'id': 'tur.1', 'ar': 'الدوري التركي', 'en': 'Super Lig'},
    {'id': 'bel.1', 'ar': 'الدوري البلجيكي', 'en': 'Belgian Pro League'},
    {'id': 'sco.1', 'ar': 'الدوري الاسكتلندي', 'en': 'Scottish Premiership'},
    {'id': 'eng.2', 'ar': 'دوري البطولة الإنجليزية', 'en': 'Championship'},
    {'id': 'uefa.champions', 'ar': 'دوري أبطال أوروبا', 'en': 'Champions League'},
    {'id': 'uefa.europa', 'ar': 'الدوري الأوروبي', 'en': 'Europa League'},
    {'id': 'uefa.europa.conf', 'ar': 'دوري المؤتمر الأوروبي', 'en': 'Conference League'},
    {'id': 'uefa.super_cup', 'ar': 'كأس السوبر الأوروبي', 'en': 'Super Cup'},
    {'id': 'eng.fa', 'ar': 'كأس الاتحاد الإنجليزي', 'en': 'English Cup'},
    {'id': 'eng.league_cup', 'ar': 'كأس الرابطة الإنجليزية', 'en': 'EFL Cup'},
    {'id': 'esp.copa_del_rey', 'ar': 'كأس ملك إسبانيا', 'en': 'Copa del Rey'},
    {'id': 'ita.coppa_italia', 'ar': 'كأس إيطاليا', 'en': 'Coppa Italia'},
    {'id': 'ger.dfb_pokal', 'ar': 'كأس ألمانيا', 'en': 'DFB Pokal'},
    {'id': 'fra.coupe_de_france', 'ar': 'كأس فرنسا', 'en': 'Coupe de France'},
    {'id': 'egy.1', 'ar': 'الدوري المصري', 'en': 'Egyptian Premier League'},
    {'id': 'mar.1', 'ar': 'الدوري المغربي', 'en': 'Botola Pro'},
    {'id': 'tun.1', 'ar': 'الدوري التونسي', 'en': 'Tunisian Ligue 1'},
    {'id': 'alg.1', 'ar': 'الدوري الجزائري', 'en': 'Algerian Ligue 1'},
    {'id': 'ksa.1', 'ar': 'الدوري السعودي', 'en': 'Saudi Pro League'},
    {'id': 'caf.champions', 'ar': 'دوري أبطال أفريقيا', 'en': 'CAF Champions League'},
    {'id': 'caf.confed', 'ar': 'كأس الكونفدرالية', 'en': 'CAF Confederation Cup'},
    {'id': 'afc.champions', 'ar': 'دوري أبطال آسيا', 'en': 'AFC Champions League'},
    {'id': 'bra.1', 'ar': 'الدوري البرازيلي', 'en': 'Brasileirao'},
    {'id': 'arg.1', 'ar': 'الدوري الأرجنتيني', 'en': 'Argentine Primera'},
    {'id': 'conmebol.libertadores', 'ar': 'كوبا ليبرتادوريس', 'en': 'Libertadores'},
    {'id': 'conmebol.sudamericana', 'ar': 'كوبا سودأمريكانا', 'en': 'Sudamericana'},
    {'id': 'fifa.world', 'ar': 'كأس العالم', 'en': 'Mundial'},
    {'id': 'uefa.euro', 'ar': 'يورو', 'en': 'Euro'},
    {'id': 'caf.nations', 'ar': 'كأس أمم أفريقيا', 'en': 'Africa Cup of Nations'},
    {'id': 'fifa.friendly', 'ar': 'مباريات ودية دولية', 'en': 'International Friendly'},
    {'id': 'club.friendly', 'ar': 'مباريات ودية أندية', 'en': 'Club Friendly'},
  ];

  static Future<List<LiveMatch>> fetchMatchesForDate(DateTime date) async {
    final ymd = DateFormat('yyyyMMdd').format(date);
    final cacheKey = 'espn_matches_v2_$ymd';
    try {
      final results =
          await Future.wait(leagues.map((lg) => _fetchLeague(lg, ymd)));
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
      final raw = box.get(cacheKey);
      if (raw != null) {
        return (jsonDecode(raw as String) as List)
            .map((j) => _fromJson(j as Map<String, dynamic>))
            .toList();
      }
      return [];
    }
  }

  static Future<List<LiveMatch>> _fetchLeague(
      Map<String, String> league, String ymd) async {
    try {
      final url = Uri.parse('$_base/${league['id']}/scoreboard?dates=$ymd');
      final res = await http.get(url).timeout(const Duration(seconds: 12));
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
      Map<String, dynamic> e, Map<String, String> league) {
    final comp = (e['competitions'] as List).first as Map<String, dynamic>;
    final competitors = comp['competitors'] as List;
    final home = competitors.firstWhere((c) => c['homeAway'] == 'home')
        as Map<String, dynamic>;
    final away = competitors.firstWhere((c) => c['homeAway'] == 'away')
        as Map<String, dynamic>;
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
            scorer: scorer, minute: clock.toString(), isHome: isHome));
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

  static Future<LiveMatch> fetchDetails(LiveMatch match) async {
    try {
      final url =
          Uri.parse('$_base/${match.leagueId}/summary?event=${match.id}');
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
        final roster = rMap['roster'] as List? ?? [];
        final players = <LineupPlayer>[];

        List<dynamic> starters =
            roster.where((p) => p['starter'] == true).toList();
        if (starters.isEmpty && roster.isNotEmpty) {
          starters = roster.take(11).toList();
        }

        for (final p in starters) {
          final pMap = p as Map<String, dynamic>;
          final posMap = pMap['position'];
          String posAbbr = '';
          String posName = '';
          if (posMap is Map) {
            posAbbr = (posMap['abbreviation'] ?? '').toString().toUpperCase();
            posName = (posMap['name'] ?? '').toString().toLowerCase();
          }
          final isGk = posAbbr == 'G' ||
              posAbbr == 'GK' ||
              posName.contains('goalkeeper');
          final isDef = posAbbr == 'D' ||
              posAbbr == 'DF' ||
              posName.contains('defender') ||
              posName.contains('back');
          final isMid = posAbbr == 'M' ||
              posAbbr == 'MF' ||
              posName.contains('midfielder');
          final isFwd = posAbbr == 'F' ||
              posAbbr == 'FW' ||
              posAbbr == 'ST' ||
              posName.contains('forward') ||
              posName.contains('striker') ||
              posName.contains('winger');
          final normalizedPos =
              isGk ? 'G' : (isDef ? 'D' : (isMid ? 'M' : (isFwd ? 'F' : 'M')));
          final name = pMap['athlete']?['displayName']?.toString() ?? '';
          final number = pMap['athlete']?['jersey']?.toString();
          if (name.isEmpty) continue;
          players.add(LineupPlayer(
            name: name,
            number: number,
            position: normalizedPos,
            x: 0.5,
            y: 0.5,
            isGoalkeeper: isGk,
          ));
        }

        final positioned = _distributePlayers(players, formation);
        final teamLineup = TeamLineup(
            teamName: teamName, formation: formation, players: positioned);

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

  static List<LineupPlayer> _distributePlayers(
      List<LineupPlayer> players, String? formation) {
    final gk = players.where((p) => p.isGoalkeeper).toList();
    final defs =
        players.where((p) => !p.isGoalkeeper && p.position == 'D').toList();
    final mids =
        players.where((p) => !p.isGoalkeeper && p.position == 'M').toList();
    final fwds =
        players.where((p) => !p.isGoalkeeper && p.position == 'F').toList();
    final out = <LineupPlayer>[];

    double spread(int i, int count) {
      if (count <= 1) return 0.5;
      const start = 0.12;
      const end = 0.88;
      return start + (end - start) * i / (count - 1);
    }

    if (gk.isNotEmpty) {
      final p = gk.first;
      out.add(LineupPlayer(
          name: p.name,
          number: p.number,
          position: p.position,
          x: 0.5,
          y: 0.90,
          isGoalkeeper: true));
    }
    for (int i = 0; i < defs.length; i++) {
      final p = defs[i];
      out.add(LineupPlayer(
          name: p.name,
          number: p.number,
          position: p.position,
          x: spread(i, defs.length),
          y: 0.73));
    }
    for (int i = 0; i < mids.length; i++) {
      final p = mids[i];
      out.add(LineupPlayer(
          name: p.name,
          number: p.number,
          position: p.position,
          x: spread(i, mids.length),
          y: 0.50));
    }
    for (int i = 0; i < fwds.length; i++) {
      final p = fwds[i];
      out.add(LineupPlayer(
          name: p.name,
          number: p.number,
          position: p.position,
          x: spread(i, fwds.length),
          y: 0.25));
    }
    return out;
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
        status: MatchStatus.values.firstWhere((s) => s.name == j['status'],
            orElse: () => MatchStatus.scheduled),
        minute: j['minute'],
        kickoff: DateTime.parse(j['kickoff']),
        venue: j['venue'],
        round: j['round'],
        goals: (j['goals'] as List? ?? [])
            .map((g) =>
                GoalEvent(scorer: g['s'], minute: g['m'], isHome: g['h']))
            .toList(),
      );
}
