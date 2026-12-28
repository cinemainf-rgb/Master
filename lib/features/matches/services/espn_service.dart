import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/match_models.dart';

class EspnService {
  // كود 【entity-ESPN¦canonical_name=ESPN】 : اسم الدوري بالعربي
  static const Map<String, String> _leagues = {
    'eng.1': 'الدوري الإنجليزي',
    'eng.2': 'تشامبيونشيب إنجلترا',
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
    'egy.1': 'الدوري المصري',
    'mar.1': 'الدوري المغربي',
    'tun.1': 'الدوري التونسي',
    'alg.1': 'الدوري الجزائري',
    'ksa.1': 'الدوري السعودي',
    'caf.champions': 'دوري أبطال أفريقيا',
    'caf.confed': 'كأس الكونفدرالية الأفريقية',
    'afc.champions': 'دوري أبطال آسيا',
    'bra.1': 'الدوري البرازيلي',
    'arg.1': 'الدوري الأرجنتيني',
    'conmebol.libertadores': 'كوبا ليبرتادوريس',
    'conmebol.sudamericana': 'كوبا سودأمريكانا',
    'fifa.world': 'كأس العالم',
    'uefa.euro': 'كأس أمم أوروبا',
    'caf.nations': 'كأس أمم أفريقيا',
    'fifa.friendly': 'مباريات ودية دولية',
    'club.friendly': 'مباريات ودية للأندية',
  };

  static const _headers = {
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 Chrome/120 Mobile Safari/537.36',
  };

  static String _ymd(DateTime d) =>
      '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

  static Future<List<LiveMatch>> fetchMatches(DateTime date) async {
    final results = await Future.wait(
      _leagues.entries.map((e) => _fetchLeague(e.key, e.value, date)),
    );
    final all = <LiveMatch>[];
    final seen = <String>{};
    for (final list in results) {
      for (final m in list) {
        final key =
            '${m.homeTeam.toLowerCase()}|${m.awayTeam.toLowerCase()}|${m.kickoff.toIso8601String()}';
        if (seen.add(key)) all.add(m);
      }
    }
    // لو ESPN رجع فاضي خالص، جرب TheSportsDB
    if (all.isEmpty) {
      all.addAll(await _fetchSportsDb(date));
    }
    all.sort((a, b) => a.kickoff.compareTo(b.kickoff));
    return all;
  }

  static Future<List<LiveMatch>> _fetchLeague(
      String code, String leagueAr, DateTime date) async {
    try {
      final url =
          'https://site.api.espn.com/apis/site/v2/sports/soccer/$code/scoreboard?dates=${_ymd(date)}';
      final res = await http
          .get(Uri.parse(url), headers: _headers)
          .timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return [];
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final events = (data['events'] as List?) ?? [];
      return events
          .map((e) => _parseEvent(e as Map<String, dynamic>, leagueAr))
          .whereType<LiveMatch>()
          .toList();
    } catch (_) {
      return [];
    }
  }

  static LiveMatch? _parseEvent(Map<String, dynamic> e, String leagueAr) {
    try {
      final comp = ((e['competitions'] as List).first) as Map<String, dynamic>;
      final competitors = comp['competitors'] as List;
      Map<String, dynamic>? home;
      Map<String, dynamic>? away;
      for (final c in competitors) {
        final cm = c as Map<String, dynamic>;
        if (cm['homeAway'] == 'home') {
          home = cm;
        } else {
          away = cm;
        }
      }
      if (home == null || away == null) return null;

      final homeTeam = (home['team'] as Map)['displayName']?.toString() ?? '';
      final awayTeam = (away['team'] as Map)['displayName']?.toString() ?? '';
      // استبعاد سيدات وفوتسال وشاطئية لو ظهرت
      final all = '$homeTeam $awayTeam'.toLowerCase();
      if (all.contains('women') ||
          all.contains('futsal') ||
          all.contains('beach')) {
        return null;
      }

      final statusMap =
          ((e['status'] as Map?)?['type'] as Map?) ?? const {};
      final state = statusMap['state']?.toString() ?? 'pre';
      final detail = statusMap['detail']?.toString() ?? '';
      final clock = (e['status'] as Map?)?['displayClock']?.toString();

      MatchStatus status;
      if (state == 'in') {
        status = detail.toLowerCase().contains('half')
            ? MatchStatus.halftime
            : MatchStatus.live;
      } else if (state == 'post') {
        status = MatchStatus.finished;
      } else {
        status = MatchStatus.scheduled;
      }

      // ESPN بيرجع UTC، والتحويل المحلي على موبايلك = توقيت مصر
      final kickoff =
          DateTime.parse(e['date'].toString()).toLocal();

      final goals = <MatchGoal>[];
      final details = (comp['details'] as List?) ?? [];
      for (final d in details) {
        final dm = d as Map<String, dynamic>;
        if (dm['scoringPlay'] == true) {
          final athletes = (dm['athletesInvolved'] as List?) ?? [];
          final scorer = athletes.isNotEmpty
              ? ((athletes.first as Map)['displayName']?.toString() ?? '')
              : '';
          final minute =
              ((dm['clock'] as Map?)?['displayValue']?.toString()) ?? '';
          if (scorer.isNotEmpty) {
            goals.add(MatchGoal(scorer: scorer, minute: minute));
          }
        }
      }

      return LiveMatch(
        id: e['id'].toString(),
        homeTeam: homeTeam,
        awayTeam: awayTeam,
        homeLogo: (home['team'] as Map)['logo']?.toString(),
        awayLogo: (away['team'] as Map)['logo']?.toString(),
        homeScore: int.tryParse(home['score']?.toString() ?? '') ?? 0,
        awayScore: int.tryParse(away['score']?.toString() ?? '') ?? 0,
        status: status,
        minute: status == MatchStatus.live ? clock : null,
        kickoff: kickoff,
        leagueName: leagueAr,
        venue: ((comp['venue'] as Map?)?['fullName']?.toString()),
        goals: goals,
        channels: const [],
      );
    } catch (_) {
      return null;
    }
  }

  // ===== TheSportsDB احتياطي =====
  static Future<List<LiveMatch>> _fetchSportsDb(DateTime date) async {
    try {
      final d =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      final url =
          'https://www.thesportsdb.com/api/v1/json/3/eventsday.php?d=$d&s=Soccer';
      final res = await http
          .get(Uri.parse(url), headers: _headers)
          .timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return [];
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final events = (data['events'] as List?) ?? [];
      final out = <LiveMatch>[];
      for (final e in events) {
        final em = e as Map<String, dynamic>;
        final league = em['strLeague']?.toString() ?? '';
        final leagueAr = _sportsDbLeagueAr(league);
        if (leagueAr == null) continue; // بره الـ38 المتفق عليهم

        // strTimestamp بتوقيت UTC من غير Z، فبنضيفها قبل التحويل لمصر
        var ts = em['strTimestamp']?.toString() ?? '';
        if (ts.isEmpty) continue;
        if (!ts.endsWith('Z')) ts = '${ts}Z';
        final kickoff = DateTime.parse(ts).toLocal();

        final st = (em['strStatus']?.toString() ?? '').toLowerCase();
        final status = st.contains('match finished') || st == 'ft'
            ? MatchStatus.finished
            : (st.isEmpty || st.contains('not started'))
                ? MatchStatus.scheduled
                : MatchStatus.live;

        out.add(LiveMatch(
          id: em['idEvent']?.toString() ?? '',
          homeTeam: em['strHomeTeam']?.toString() ?? '',
          awayTeam: em['strAwayTeam']?.toString() ?? '',
          homeLogo: em['strHomeTeamBadge']?.toString(),
          awayLogo: em['strAwayTeamBadge']?.toString(),
          homeScore:
              int.tryParse(em['intHomeScore']?.toString() ?? '') ?? 0,
          awayScore:
              int.tryParse(em['intAwayScore']?.toString() ?? '') ?? 0,
          status: status,
          minute: null,
          kickoff: kickoff,
          leagueName: leagueAr,
          venue: em['strVenue']?.toString(),
          goals: const [],
          channels: const [],
        ));
      }
      return out;
    } catch (_) {
      return [];
    }
  }

  static String? _sportsDbLeagueAr(String league) {
    final l = league.toLowerCase();
    const map = {
      'english premier league': 'الدوري الإنجليزي',
      'english league championship': 'تشامبيونشيب إنجلترا',
      'spanish la liga': 'الدوري الإسباني',
      'italian serie a': 'الدوري الإيطالي',
      'german bundesliga': 'الدوري الألماني',
      'french ligue 1': 'الدوري الفرنسي',
      'dutch eredivisie': 'الدوري الهولندي',
      'portuguese primeira liga': 'الدوري البرتغالي',
      'turkish super lig': 'الدوري التركي',
      'belgian pro league': 'الدوري البلجيكي',
      'scottish premiership': 'الدوري الاسكتلندي',
      'uefa champions league': 'دوري أبطال أوروبا',
      'uefa europa league': 'الدوري الأوروبي',
      'uefa conference league': 'دوري المؤتمر الأوروبي',
      'egyptian premier league': 'الدوري المصري',
      'moroccan botola': 'الدوري المغربي',
      'tunisian ligue 1': 'الدوري التونسي',
      'algerian ligue 1': 'الدوري الجزائري',
      'saudi pro league': 'الدوري السعودي',
      'caf champions league': 'دوري أبطال أفريقيا',
      'afc champions league': 'دوري أبطال آسيا',
      'brazilian serie a': 'الدوري البرازيلي',
      'argentine primera division': 'الدوري الأرجنتيني',
      'copa libertadores': 'كوبا ليبرتادوريس',
      'copa sudamericana': 'كوبا سودأمريكانا',
    };
    return map[l];
  }
}
