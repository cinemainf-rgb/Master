import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';
import '../../../core/services/language_service.dart';
import '../models/match_models.dart';

class EspnService {
  static const _base = 'https://site.api.espn.com/apis/site/v2/sports/soccer';

  // المعرفات الحقيقية الموجودة فعلاً على ESPN
  static const List<Map<String, String>> leagues = [
    // الدوريات الخمسة الكبرى
    {'id': 'eng.1', 'ar': 'الدوري الإنجليزي الممتاز', 'en': 'Premier League'},
    {'id': 'esp.1', 'ar': 'الدوري الإسباني', 'en': 'La Liga'},
    {'id': 'ita.1', 'ar': 'الدوري الإيطالي', 'en': 'Serie A'},
    {'id': 'ger.1', 'ar': 'الدوري الألماني', 'en': 'Bundesliga'},
    {'id': 'fra.1', 'ar': 'الدوري الفرنسي', 'en': 'Ligue 1'},
    // أوروبا
    {'id': 'uefa.champions', 'ar': 'دوري أبطال أوروبا', 'en': 'UEFA Champions League'},
    {'id': 'uefa.europa', 'ar': 'الدوري الأوروبي', 'en': 'UEFA Europa League'},
    {'id': 'uefa.europa.conf', 'ar': 'دوري المؤتمر الأوروبي', 'en': 'UEFA Conference League'},
    {'id': 'uefa.super_cup', 'ar': 'كأس السوبر الأوروبي', 'en': 'UEFA Super Cup'},
    {'id': 'eng.fa', 'ar': 'كأس الاتحاد الإنجليزي', 'en': 'FA Cup'},
    {'id': 'eng.league_cup', 'ar': 'كأس الرابطة الإنجليزية', 'en': 'EFL Cup'},
    {'id': 'esp.copa_del_rey', 'ar': 'كأس ملك إسبانيا', 'en': 'Copa del Rey'},
    {'id': 'ita.coppa_italia', 'ar': 'كأس إيطاليا', 'en': 'Coppa Italia'},
    {'id': 'ger.dfb_pokal', 'ar': 'كأس ألمانيا', 'en': 'DFB Pokal'},
    {'id': 'fra.coupe_de_france', 'ar': 'كأس فرنسا', 'en': 'Coupe de France'},
    {'id': 'ned.1', 'ar': 'الدوري الهولندي', 'en': 'Eredivisie'},
    {'id': 'por.1', 'ar': 'الدوري البرتغالي', 'en': 'Primeira Liga'},
    {'id': 'tur.1', 'ar': 'الدوري التركي', 'en': 'Süper Lig'},
    {'id': 'bel.1', 'ar': 'الدوري البلجيكي', 'en': 'Belgian Pro League'},
    {'id': 'sco.1', 'ar': 'الدوري الاسكتلندي', 'en': 'Scottish Premiership'},
    {'id': 'eng.2', 'ar': 'دوري البطولة الإنجليزية', 'en': 'Championship'},
    // عربي وأفريقي وآسيوي (المتاح على ESPN)
    {'id': 'ksa.1', 'ar': 'الدوري السعودي', 'en': 'Saudi Pro League'},
    {'id': 'caf.champions', 'ar': 'دوري أبطال أفريقيا', 'en': 'CAF Champions League'},
    {'id': 'caf.confed', 'ar': 'كأس الكونفدرالية', 'en': 'CAF Confederation Cup'},
    {'id': 'caf.nations', 'ar': 'كأس أمم أفريقيا', 'en': 'Africa Cup of Nations'},
    {'id': 'afc.champions', 'ar': 'دوري أبطال آسيا', 'en': 'AFC Champions League'},
    // أمريكا الجنوبية
    {'id': 'bra.1', 'ar': 'الدوري البرازيلي', 'en': 'Brazilian Serie A'},
    {'id': 'arg.1', 'ar': 'الدوري الأرجنتيني', 'en': 'Argentine Primera'},
    {'id': 'conmebol.libertadores', 'ar': 'كوبا ليبرتادوريس', 'en': 'Copa Libertadores'},
    {'id': 'conmebol.sudamericana', 'ar': 'كوبا سودأمريكانا', 'en': 'Copa Sudamericana'},
    // دولي
    {'id': 'fifa.world', 'ar': 'كأس العالم', 'en': 'FIFA World Cup'},
    {'id': 'uefa.euro', 'ar': 'يورو', 'en': 'UEFA Euro'},
    {'id': 'fifa.friendly', 'ar': 'مباريات ودية دولية', 'en': 'International Friendly'},
  ];

  static Future<List<LiveMatch>> fetchMatchesForDate(DateTime date) async {
    final ymd = DateFormat('yyyyMMdd').format(date);
    final cacheKey = 'espn_matches_v9_$ymd';

    final all = <LiveMatch>[];

    // تقسيم الطلبات على دفعات صغيرة (4 في المرة) مع تأخير 120ms
    // عشان ESPN متعملش Rate Limit وترجع كل الدوريات
    for (int i = 0; i < leagues.length; i += 4) {
      final chunk = leagues.sublist(
        i,
        i + 4 > leagues.length ? leagues.length : i + 4,
      );
      final results = await Future.wait(
        chunk.map((lg) => _fetchLeague(lg, ymd)),
      );
      for (final list in results) {
        all.addAll(list);
      }
      if (i + 4 < leagues.length) {
        await Future.delayed(const Duration(milliseconds: 120));
      }
    }

    if (all.isNotEmpty) {
      final sorted = _sortMatches(all);
      await _saveCache(cacheKey, sorted);
      return sorted;
    }

    // لو فشل النت أو كلهم رجعوا فاضي، ارجع للكاش
    return _readCache(cacheKey, ymd);
  }

  static Future<List<LiveMatch>> _fetchLeague(
    Map<String, String> league,
    String ymd,
  ) async {
    try {
      final url = Uri.parse('$_base/${league['id']}/scoreboard?dates=$ymd');
      final res = await http.get(
        url,
        headers: {
          'User-Agent':
              'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 Chrome/120 Mobile Safari/537.36',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 12));

      if (res.statusCode != 200) return [];

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final events = (data['events'] as List?) ?? [];
      final out = <LiveMatch>[];
      for (final e in events) {
        final parsed = _parseEvent(e as Map<String, dynamic>, league);
        if (parsed != null) out.add(parsed);
      }
      return out;
    } catch (_) {
      return [];
    }
  }

  static LiveMatch? _parseEvent(
    Map<String, dynamic> e,
    Map<String, String> league,
  ) {
    try {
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
        if (scorer.isNotEmpty) {
          goals.add(GoalEvent(scorer: scorer, minute: clock.toString(), isHome: isHome));
        }
      }

      final isEn = LanguageService.isEnglish.value;

      return LiveMatch(
        id: e['id'].toString(),
        leagueId: league['id']!,
        leagueName: isEn ? league['en']! : league['ar']!,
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
    } catch (_) {
      return null;
    }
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
      case 'ksa.1': return 7;
      case 'caf.champions':
      case 'caf.confed':
      case 'caf.nations':
      case 'afc.champions': return 8;
      case 'eng.fa':
      case 'eng.league_cup':
      case 'esp.copa_del_rey':
      case 'ita.coppa_italia':
      case 'ger.dfb_pokal':
      case 'fra.coupe_de_france': return 9;
      case 'ned.1':
      case 'por.1':
      case 'tur.1':
      case 'bel.1':
      case 'sco.1':
      case 'eng.2': return 10;
      case 'bra.1':
      case 'arg.1':
      case 'conmebol.libertadores':
      case 'conmebol.sudamericana': return 11;
      case 'fifa.world':
      case 'uefa.euro':
      case 'fifa.friendly': return 12;
      default: return 99;
    }
  }

  static Future<void> _saveCache(String key, List<LiveMatch> list) async {
    try {
      final box = Hive.box('matches_cache');
      await box.put(key, jsonEncode(list.map(_toJson).toList()));
    } catch (_) {}
  }

  static List<LiveMatch> _readCache(String key, String ymd) {
    try {
      final box = Hive.box('matches_cache');
      final raw = box.get(key) ??
          box.get('espn_matches_v6_$ymd') ??
          box.get('espn_matches_v4_$ymd');
      if (raw != null) {
        return (jsonDecode(raw as String) as List)
            .map((j) => _fromJson(j as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    return [];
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
