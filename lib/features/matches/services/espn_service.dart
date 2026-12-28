import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';
import '../../../core/services/language_service.dart';
import '../models/match_models.dart';

class EspnService {
  static const _base365 = 'https://web.365scores.com/web/games/allscores/';

  static Future<List<LiveMatch>> fetchMatchesForDate(DateTime date) async {
    final ymd = DateFormat('yyyyMMdd').format(date);
    final iso = DateFormat('yyyy-MM-dd').format(date);
    final cacheKey = 'matches_v7_$ymd';

    // 1) 365Scores (كل الدوريات + أسماء عربية)
    try {
      final list = await _fetch365(date);
      if (list.isNotEmpty) {
        final sorted = _sortMatches(list);
        await _saveCache(cacheKey, sorted);
        return sorted;
      }
    } catch (_) {}

    // 2) TheSportsDB احتياطي
    try {
      final list = await _fetchSportsDb(iso);
      if (list.isNotEmpty) {
        final sorted = _sortMatches(list);
        await _saveCache(cacheKey, sorted);
        return sorted;
      }
    } catch (_) {}

    // 3) الكاش
    return _readCache(cacheKey, ymd);
  }

  // ==================== 365Scores ====================

  static Future<List<LiveMatch>> _fetch365(DateTime date) async {
    final ddMMyyyy = Uri.encodeQueryComponent(DateFormat('dd/MM/yyyy').format(date));
    final isEn = LanguageService.isEnglish.value;
    final lang = isEn ? '1' : '14';

    final url = Uri.parse(
      '$_base365?appTypeId=5&lang=$lang&timezoneName=Africa/Cairo&timezone=Africa/Cairo'
      '&userCountryId=1&sports=1&startDate=$ddMMyyyy&endDate=$ddMMyyyy',
    );

    final res = await http.get(
      url,
      headers: {
        'User-Agent':
            'Mozilla/5.0 (Linux; Android 13; SM-S918B) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
        'Accept': 'application/json, text/plain, */*',
        'Origin': 'https://www.365scores.com',
        'Referer': 'https://www.365scores.com/',
      },
    ).timeout(const Duration(seconds: 15));

    if (res.statusCode != 200) return [];

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final games = (data['games'] as List?) ?? [];

    final out = <LiveMatch>[];
    for (final g in games) {
      final parsed = _parse365(g as Map<String, dynamic>, isEn);
      if (parsed != null) out.add(parsed);
    }
    return out;
  }

  static LiveMatch? _parse365(Map<String, dynamic> g, bool isEn) {
    try {
      final compName = (g['competitionDisplayName'] ??
              g['competitionName'] ??
              '')
          .toString();

      final homeComp = g['homeCompetitor'] is Map
          ? g['homeCompetitor'] as Map<String, dynamic>
          : null;
      final awayComp = g['awayCompetitor'] is Map
          ? g['awayCompetitor'] as Map<String, dynamic>
          : null;

      final homeName = (homeComp?['name'] ?? g['homeCompetitorName'] ?? '').toString();
      final awayName = (awayComp?['name'] ?? g['awayCompetitorName'] ?? '').toString();
      if (homeName.isEmpty || awayName.isEmpty) return null;

      final homeId = homeComp?['id'] ?? g['homeCompetitorId'];
      final awayId = awayComp?['id'] ?? g['awayCompetitorId'];

      DateTime kickoff;
      try {
        final st = g['startTime']?.toString();
        kickoff = st != null ? DateTime.parse(st).toLocal() : DateTime.now();
      } catch (_) {
        kickoff = DateTime.now();
      }

      final statusCode = _toInt(g['status']);
      final statusText = (g['statusText'] ?? '').toString();

      MatchStatus ms;
      String? minute;
      if (statusCode == 3 ||
          statusText.contains('انتهت') ||
          statusText.toLowerCase().contains('ft')) {
        ms = MatchStatus.finished;
      } else if (statusCode == 2 ||
          statusText.contains('مباشر') ||
          statusText.contains('شوط') ||
          statusText.toLowerCase().contains('live') ||
          statusText.toLowerCase().contains('ht')) {
        if (statusText.contains('شوط') ||
            statusText.toLowerCase().contains('ht') ||
            statusText.toLowerCase().contains('half')) {
          ms = MatchStatus.halftime;
        } else {
          ms = MatchStatus.live;
        }
        final gt = g['gameTime'];
        minute = (gt != null && _toInt(gt) > 0)
            ? "${_toInt(gt)}'"
            : (statusText.isNotEmpty ? statusText : null);
      } else {
        ms = MatchStatus.scheduled;
      }

      final hs = _toInt(homeComp?['score'] ?? g['homeScore']);
      final as = _toInt(awayComp?['score'] ?? g['awayScore']);

      final goals = <GoalEvent>[];
      for (final ev in (g['events'] as List? ?? [])) {
        final e = ev as Map<String, dynamic>;
        final type = _toInt(e['eventType']);
        final typeText = (e['eventTypeText'] ?? '').toString().toLowerCase();
        final isGoal = type == 1 ||
            e['isGoal'] == true ||
            typeText.contains('goal') ||
            typeText.contains('هدف');
        if (!isGoal) continue;

        final player = (e['playerName'] ??
                e['playerFullName'] ??
                (e['player'] is Map ? e['player']['name'] : null) ??
                '')
            .toString();
        final gt = e['gameTime'] ?? e['minute'] ?? e['time'];
        final minStr = gt != null ? "${_toInt(gt)}'" : '';
        final compIdEvent = e['competitorId'];
        final isHome = compIdEvent != null && homeId != null
            ? compIdEvent.toString() == homeId.toString()
            : false;

        if (player.isNotEmpty) {
          goals.add(GoalEvent(scorer: player, minute: minStr, isHome: isHome));
        }
      }

      final leagueId = _leagueIdFromText(compName);
      final leagueAr = _leagueNameAr(leagueId, compName);

      return LiveMatch(
        id: g['id']?.toString() ?? '${homeName}_$awayName',
        leagueId: leagueId,
        leagueName: isEn ? compName : leagueAr,
        leagueLogo: '',
        homeTeam: homeName,
        awayTeam: awayName,
        homeLogo: homeId != null ? _logoUrl(homeId.toString()) : null,
        awayLogo: awayId != null ? _logoUrl(awayId.toString()) : null,
        homeScore: hs,
        awayScore: as,
        status: ms,
        minute: minute,
        kickoff: kickoff,
        venue: null,
        round: null,
        goals: goals,
      );
    } catch (_) {
      return null;
    }
  }

  static String _logoUrl(String id) =>
      'https://imagecache.365scores.com/image/upload/f_png,w_64,h_64,c_limit,q_auto:eco/v1/Competitors/$id';

  // ==================== TheSportsDB احتياطي ====================

  static Future<List<LiveMatch>> _fetchSportsDb(String iso) async {
    final url = Uri.parse(
      'https://www.thesportsdb.com/api/v1/json/3/eventsday.php?d=$iso&s=Soccer',
    );
    final res = await http.get(url).timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) return [];

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final events = (data['events'] as List?) ?? [];
    final isEn = LanguageService.isEnglish.value;
    final out = <LiveMatch>[];

    for (final e in events) {
      final map = e as Map<String, dynamic>;
      final leagueName = (map['strLeague'] ?? '').toString();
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

      final leagueId = _leagueIdFromText(leagueName);
      final leagueAr = _leagueNameAr(leagueId, leagueName);

      out.add(LiveMatch(
        id: 'tsdb_${map['idEvent'] ?? '${home}_$away'}',
        leagueId: leagueId,
        leagueName: isEn ? leagueName : leagueAr,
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

  // ==================== الترتيب الثابت ====================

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
      case 'fifa.friendly':
      case 'club.friendly': return 14;
      default: return 99;
    }
  }

  // ==================== خرائط الدوريات ====================

  static String _leagueIdFromText(String name) {
    final n = name.toLowerCase().trim();

    if ((n.contains('premier league') || n.contains('الإنجليزي') || n.contains('البريميرليج')) &&
        !n.contains('women') && !n.contains('u21') && !n.contains('u18')) {
      if (n.contains('scottish') || n.contains('اسكتلند')) return 'sco.1';
      return 'eng.1';
    }
    if (n.contains('championship') || n.contains('شامبيونشيب') || n.contains('البطولة الإنجليزية')) return 'eng.2';
    if (n.contains('fa cup') || n.contains('كأس الاتحاد الإنجليزي')) return 'eng.fa';
    if (n.contains('efl cup') || n.contains('carabao') || n.contains('كأس الرابطة الإنجليزية') || n.contains('كاراباو')) return 'eng.league_cup';

    if (n.contains('laliga') || n.contains('la liga') || n.contains('الدوري الإسباني') || n.contains('الليجا')) return 'esp.1';
    if (n.contains('copa del rey') || n.contains('كأس ملك إسبانيا') || n.contains('كأس إسبانيا')) return 'esp.copa_del_rey';

    if (n.contains('serie a') || n.contains('الدوري الإيطالي') || n.contains('الكالتشيو')) {
      if (n.contains('brazil') || n.contains('البرازيل')) return 'bra.1';
      return 'ita.1';
    }
    if (n.contains('coppa italia') || n.contains('كأس إيطاليا')) return 'ita.coppa_italia';

    if (n.contains('bundesliga') || n.contains('الدوري الألماني')) {
      if (n.contains('austria') || n.contains('النمسا')) return 'other';
      return 'ger.1';
    }
    if (n.contains('dfb') || n.contains('pokal') || n.contains('كأس ألمانيا')) return 'ger.dfb_pokal';

    if (n.contains('ligue 1') || n.contains('الدوري الفرنسي')) return 'fra.1';
    if (n.contains('coupe de france') || n.contains('كأس فرنسا')) return 'fra.coupe_de_france';

    if (n.contains('eredivisie') || n.contains('الدوري الهولندي')) return 'ned.1';
    if (n.contains('primeira liga') || n.contains('liga portugal') || n.contains('الدوري البرتغالي')) return 'por.1';
    if (n.contains('süper lig') || n.contains('super lig') || n.contains('الدوري التركي')) return 'tur.1';
    if (n.contains('pro league') || n.contains('belgian') || n.contains('الدوري البلجيكي')) return 'bel.1';
    if (n.contains('premiership') || n.contains('الدوري الاسكتلندي')) return 'sco.1';

    if ((n.contains('champions league') || n.contains('أبطال أوروبا') || n.contains('دوري الأبطال')) &&
        !n.contains('asia') && !n.contains('آسيا') && !n.contains('africa') && !n.contains('أفريقيا')) {
      return 'uefa.champions';
    }
    if (n.contains('europa league') || n.contains('الدوري الأوروبي') || n.contains('يوروبا ليج')) return 'uefa.europa';
    if (n.contains('conference league') || n.contains('المؤتمر الأوروبي') || n.contains('كونفرنس')) return 'uefa.europa.conf';
    if (n.contains('super cup') || n.contains('السوبر الأوروبي')) return 'uefa.super_cup';

    if (n.contains('egypt') || n.contains('مصر') || n.contains('المصري')) return 'egy.1';
    if (n.contains('botola') || n.contains('morocc') || n.contains('المغرب') || n.contains('المغربي')) return 'mar.1';
    if (n.contains('tunis') || n.contains('تونس') || n.contains('التونسي')) return 'tun.1';
    if (n.contains('alger') || n.contains('الجزائر') || n.contains('الجزائري')) return 'alg.1';
    if (n.contains('saudi') || n.contains('السعودي') || n.contains('روشن')) return 'ksa.1';

    if ((n.contains('caf') || n.contains('أفريقيا') || n.contains('أفريقي')) &&
        (n.contains('champions') || n.contains('أبطال'))) return 'caf.champions';
    if (n.contains('confederation') || n.contains('الكونفدرالية') || n.contains('كونفدرالية')) return 'caf.confed';
    if (n.contains('afc') || n.contains('آسيا') || n.contains('أبطال آسيا')) return 'afc.champions';
    if (n.contains('africa cup') || n.contains('afcon') || n.contains('أمم أفريقيا')) return 'caf.nations';

    if (n.contains('brasileir') || n.contains('brazil') || n.contains('البرازيلي')) return 'bra.1';
    if (n.contains('argentin') || n.contains('الأرجنتيني')) return 'arg.1';
    if (n.contains('libertadores') || n.contains('ليبرتادوريس')) return 'conmebol.libertadores';
    if (n.contains('sudamericana') || n.contains('سودأمريكانا') || n.contains('سوداميريكانا')) return 'conmebol.sudamericana';

    if (n.contains('world cup') || n.contains('كأس العالم')) return 'fifa.world';
    if (n.contains('euro') && !n.contains('europa') && !n.contains('أوروبا') && !n.contains('الأوروبي')) {
      if (n.contains('يورو')) return 'uefa.euro';
    }
    if (n.contains('friendly') || n.contains('ودية') || n.contains('ودي')) return 'club.friendly';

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
      'club.friendly': 'مباريات ودية',
    };
    return map[id] ?? fallback;
  }

  // ==================== كاش ====================

  static Future<void> _saveCache(String key, List<LiveMatch> list) async {
    try {
      final box = Hive.box('matches_cache');
      await box.put(key, jsonEncode(list.map(_toJson).toList()));
    } catch (_) {}
  }

  static List<LiveMatch> _readCache(String key, String ymd) {
    try {
      final box = Hive.box('matches_cache');
      final raw = box.get(key) ?? box.get('espn_matches_v6_$ymd');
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
            .map((g) => GoalEvent(scorer: g['s'], minute: g['m'], isHome: g['h']))
            .toList(),
      );
}
