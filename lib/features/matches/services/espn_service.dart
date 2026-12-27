import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';
import '../../../core/services/language_service.dart';
import '../models/match_models.dart';

class EspnService {
  static const _base365 = 'https://web.365scores.com/web/games/allscores/';
  static const _fotmobBase = 'https://www.fotmob.com/api/matches';

  static Future<List<LiveMatch>> fetchMatchesForDate(DateTime date) async {
    final ymd = DateFormat('yyyyMMdd').format(date);
    final cacheKey = 'matches_v5_$ymd';

    // 1) المحاولة الأساسية: 365Scores (أسماء عربية أصلية + كل الدوريات)
    try {
      final list = await _fetch365(date);
      if (list.isNotEmpty) {
        final sorted = _sortMatches(list);
        await _saveCache(cacheKey, sorted);
        return sorted;
      }
    } catch (_) {}

    // 2) احتياطي: FotMob
    try {
      final list = await _fetchFotmob(ymd);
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
    final ddMMyyyy = DateFormat('dd/MM/yyyy').format(date);
    final isEn = LanguageService.isEnglish.value;
    final lang = isEn ? '1' : '14'; // 14 = عربي

    final url = Uri.parse(
      '$_base365?lang=$lang&sports=1&startDate=$ddMMyyyy&endDate=$ddMMyyyy'
      '&withMainGame=1&withGames=1&timezone=Africa/Cairo',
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
      final compId = g['competitionId']?.toString() ?? '';

      final homeName = (g['homeCompetitorName'] ??
              g['homeCompetitor']?['name'] ??
              '')
          .toString();
      final awayName = (g['awayCompetitorName'] ??
              g['awayCompetitor']?['name'] ??
              '')
          .toString();
      if (homeName.isEmpty || awayName.isEmpty) return null;

      final homeId = g['homeCompetitorId'] ?? g['homeCompetitor']?['id'];
      final awayId = g['awayCompetitorId'] ?? g['awayCompetitor']?['id'];

      DateTime kickoff;
      try {
        final st = g['startTime']?.toString();
        kickoff = st != null ? DateTime.parse(st).toLocal() : DateTime.now();
      } catch (_) {
        kickoff = DateTime.now();
      }

      final statusCode = int.tryParse('${g['status'] ?? g['gameStatus'] ?? 1}') ?? 1;
      final statusText = (g['statusText'] ?? '').toString();
      final gameTime = g['gameTime'] ?? g['time'];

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
        minute = statusText.isNotEmpty ? statusText : (gameTime?.toString());
      } else {
        ms = MatchStatus.scheduled;
      }

      final hs = _toInt(g['homeScore']);
      final as = _toInt(g['awayScore']);

      final goals = <GoalEvent>[];
      for (final ev in (g['events'] as List? ?? [])) {
        final e = ev as Map<String, dynamic>;
        final type = _toInt(e['eventType'] ?? e['type']);
        // 1 = هدف عادي، 2 = ركلة جزاء، 3 = هدف عكسي (حسب 365Scores)
        final isGoal = type == 1 ||
            type == 2 ||
            type == 3 ||
            (e['isGoal'] == true);
        if (!isGoal) continue;

        final player = (e['playerName'] ??
                e['player']?['name'] ??
                e['playerNameStr'] ??
                '')
            .toString();
        final min = e['gameTime'] ?? e['minute'] ?? e['time'];
        final minStr = min != null ? "$min'" : '';
        final compIdEvent = e['competitorId'];
        final isHome = compIdEvent != null && homeId != null
            ? compIdEvent.toString() == homeId.toString()
            : false;

        if (player.isNotEmpty) {
          goals.add(GoalEvent(scorer: player, minute: minStr, isHome: isHome));
        }
      }

      final leagueId = _leagueIdFromText(compName, compId, isEn);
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

  // ==================== FotMob (احتياطي) ====================

  static Future<List<LiveMatch>> _fetchFotmob(String ymd) async {
    final url = Uri.parse('$_fotmobBase?date=$ymd&timezone=Africa/Cairo');
    final res = await http.get(
      url,
      headers: {
        'User-Agent':
            'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 Chrome/120 Mobile Safari/537.36',
        'Accept': 'application/json',
      },
    ).timeout(const Duration(seconds: 15));

    if (res.statusCode != 200) return [];

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final leagues = (data['leagues'] as List?) ?? [];
    final out = <LiveMatch>[];

    for (final lg in leagues) {
      final lgMap = lg as Map<String, dynamic>;
      final leagueNameEn = (lgMap['name'] ?? '').toString();
      final ccode = (lgMap['ccode'] ?? '').toString();
      final leagueId = _leagueIdFromText(leagueNameEn, ccode, false);
      final leagueAr = _leagueNameAr(leagueId, leagueNameEn);

      for (final m in (lgMap['matches'] as List? ?? [])) {
        final mMap = m as Map<String, dynamic>;
        final parsed = _parseFotmob(mMap, leagueId, leagueAr);
        if (parsed != null) out.add(parsed);
      }
    }
    return out;
  }

  static LiveMatch? _parseFotmob(
    Map<String, dynamic> m,
    String leagueId,
    String leagueName,
  ) {
    try {
      final home = m['home'] as Map<String, dynamic>?;
      final away = m['away'] as Map<String, dynamic>?;
      final status = m['status'] as Map<String, dynamic>?;

      final homeName = (home?['name'] ?? '').toString();
      final awayName = (away?['name'] ?? '').toString();
      if (homeName.isEmpty || awayName.isEmpty) return null;

      final utcTime = status?['utcTime']?.toString();
      DateTime kickoff;
      try {
        kickoff =
            utcTime != null ? DateTime.parse(utcTime).toLocal() : DateTime.now();
      } catch (_) {
        kickoff = DateTime.now();
      }

      final started = status?['started'] == true;
      final finished = status?['finished'] == true;
      if (status?['cancelled'] == true) return null;

      MatchStatus ms;
      String? minute;
      if (finished) {
        ms = MatchStatus.finished;
      } else if (started) {
        final short = (status?['reason']?['short'] ?? '').toString().toUpperCase();
        ms = short == 'HT' ? MatchStatus.halftime : MatchStatus.live;
        minute = status?['liveTime']?['short']?.toString() ??
            status?['liveTime']?['long']?.toString();
      } else {
        ms = MatchStatus.scheduled;
      }

      final hs = _toInt(home?['score']);
      final as = _toInt(away?['score']);

      final goals = <GoalEvent>[];
      for (final ev in (m['events'] as List? ?? [])) {
        final e = ev as Map<String, dynamic>;
        final type = (e['type'] ?? '').toString().toLowerCase();
        if (!(type == 'goal' || type == 'penalty' || type == 'own goal' || type == 'owngoal')) {
          continue;
        }
        final player = (e['playerName'] ?? e['player']?['name'] ?? '').toString();
        final time = e['time'];
        final minStr = time != null ? "$time'" : '';
        if (player.isNotEmpty) {
          goals.add(GoalEvent(
            scorer: player,
            minute: minStr,
            isHome: e['isHome'] == true,
          ));
        }
      }

      return LiveMatch(
        id: m['id']?.toString() ?? '${homeName}_$awayName',
        leagueId: leagueId,
        leagueName: leagueName,
        leagueLogo: '',
        homeTeam: homeName,
        awayTeam: awayName,
        homeLogo: null,
        awayLogo: null,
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

  // ==================== الترتيب حسب أولوية الدوريات ====================

  static List<LiveMatch> _sortMatches(List<LiveMatch> list) {
    final copy = List<LiveMatch>.from(list);
    copy.sort((a, b) {
      final pa = _leaguePriority(a.leagueId, a.leagueName);
      final pb = _leaguePriority(b.leagueId, b.leagueName);
      if (pa != pb) return pa.compareTo(pb);

      // داخل نفس الدوري: المباشر أولاً ثم التوقيت
      final la = (a.status == MatchStatus.live || a.status == MatchStatus.halftime) ? 0 : 1;
      final lb = (b.status == MatchStatus.live || b.status == MatchStatus.halftime) ? 0 : 1;
      if (la != lb) return la.compareTo(lb);

      return a.kickoff.compareTo(b.kickoff);
    });
    return copy;
  }

  static int _leaguePriority(String id, String fallbackName) {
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

  // ==================== خرائط أسماء الدوريات بالعربي ====================

  static String _leagueIdFromText(String name, String codeOrId, bool isEn) {
    final n = name.toLowerCase().trim();
    final c = codeOrId.toUpperCase();

    // إنجلترا
    if ((n.contains('premier league') || n.contains('الإنجليزي الممتاز') || n.contains('البريميرليج')) &&
        !n.contains('women') && !n.contains('u21') && !n.contains('u18')) {
      if (n.contains('scottish') || n.contains('اسكتلند')) return 'sco.1';
      return 'eng.1';
    }
    if (n.contains('championship') || n.contains('شامبيونشيب') || n.contains('البطولة الإنجليزية')) return 'eng.2';
    if (n.contains('fa cup') || n.contains('كأس الاتحاد الإنجليزي')) return 'eng.fa';
    if (n.contains('efl cup') || n.contains('carabao') || n.contains('كأس الرابطة الإنجليزية') || n.contains('كاراباو')) return 'eng.league_cup';

    // إسبانيا
    if (n.contains('laliga') || n.contains('la liga') || n.contains('الدوري الإسباني') || n.contains('الليجا')) return 'esp.1';
    if (n.contains('copa del rey') || n.contains('كأس ملك إسبانيا') || n.contains('كأس إسبانيا')) return 'esp.copa_del_rey';

    // إيطاليا
    if (n.contains('serie a') || n.contains('الدوري الإيطالي') || n.contains('الكالتشيو')) {
      if (n.contains('brazil') || n.contains('البرازيل')) return 'bra.1';
      return 'ita.1';
    }
    if (n.contains('coppa italia') || n.contains('كأس إيطاليا')) return 'ita.coppa_italia';

    // ألمانيا
    if (n.contains('bundesliga') || n.contains('الدوري الألماني')) {
      if (n.contains('austria') || n.contains('النمسا')) return 'other';
      return 'ger.1';
    }
    if (n.contains('dfb') || n.contains('pokal') || n.contains('كأس ألمانيا')) return 'ger.dfb_pokal';

    // فرنسا
    if (n.contains('ligue 1') || n.contains('الدوري الفرنسي')) return 'fra.1';
    if (n.contains('coupe de france') || n.contains('كأس فرنسا')) return 'fra.coupe_de_france';

    // أوروبا أخرى
    if (n.contains('eredivisie') || n.contains('الدوري الهولندي')) return 'ned.1';
    if (n.contains('primeira liga') || n.contains('liga portugal') || n.contains('الدوري البرتغالي')) return 'por.1';
    if (n.contains('süper lig') || n.contains('super lig') || n.contains('الدوري التركي')) return 'tur.1';
    if ((n.contains('pro league') && (c == 'BEL' || n.contains('belgian'))) || n.contains('الدوري البلجيكي')) return 'bel.1';
    if (n.contains('premiership') || n.contains('الدوري الاسكتلندي')) return 'sco.1';

    // أوروبية
    if ((n.contains('champions league') || n.contains('أبطال أوروبا') || n.contains('دوري الأبطال')) &&
        !n.contains('asia') && !n.contains('آسيا') && !n.contains('africa') && !n.contains('أفريقيا')) {
      return 'uefa.champions';
    }
    if (n.contains('europa league') || n.contains('الدوري الأوروبي') || n.contains('يوروبا ليج')) return 'uefa.europa';
    if (n.contains('conference league') || n.contains('المؤتمر الأوروبي') || n.contains('كونفرنس')) return 'uefa.europa.conf';
    if (n.contains('super cup') || n.contains('السوبر الأوروبي')) return 'uefa.super_cup';

    // عربي
    if (n.contains('egypt') || n.contains('مصر') || n.contains('المصري')) return 'egy.1';
    if (n.contains('botola') || n.contains('morocc') || n.contains('المغرب') || n.contains('المغربي')) return 'mar.1';
    if (n.contains('tunis') || n.contains('تونس') || n.contains('التونسي')) return 'tun.1';
    if (n.contains('alger') || n.contains('الجزائر') || n.contains('الجزائري')) return 'alg.1';
    if (n.contains('saudi') || n.contains('السعودي') || n.contains('روشن')) return 'ksa.1';

    // أفريقيا وآسيا
    if ((n.contains('caf') || n.contains('أفريقيا') || n.contains('أفريقي')) && (n.contains('champions') || n.contains('أبطال'))) return 'caf.champions';
    if (n.contains('confederation') || n.contains('الكونفدرالية') || n.contains('كونفدرالية')) return 'caf.confed';
    if (n.contains('afc') || n.contains('آسيا') || n.contains('أبطال آسيا')) return 'afc.champions';
    if (n.contains('africa cup') || n.contains('afcon') || n.contains('أمم أفريقيا')) return 'caf.nations';

    // أمريكا الجنوبية
    if ((n.contains('brasileir') || n.contains('brazil') || n.contains('البرازيلي'))) return 'bra.1';
    if ((n.contains('argentin') || n.contains('الأرجنتيني'))) return 'arg.1';
    if (n.contains('libertadores') || n.contains('ليبرتادوريس')) return 'conmebol.libertadores';
    if (n.contains('sudamericana') || n.contains('سودأمريكانا') || n.contains('سوداميريكانا')) return 'conmebol.sudamericana';

    // دولي
    if (n.contains('world cup') || n.contains('كأس العالم')) return 'fifa.world';
    if (n.contains('euro') && !n.contains('europa') && !n.contains('أوروبا') && !n.contains('الدوري الأوروبي')) {
      if (n.contains('يورو') || c == 'EUR') return 'uefa.euro';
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

  // ==================== كاش JSON ====================

  static Future<void> _saveCache(String key, List<LiveMatch> list) async {
    try {
      final box = Hive.box('matches_cache');
      await box.put(key, jsonEncode(list.map(_toJson).toList()));
    } catch (_) {}
  }

  static List<LiveMatch> _readCache(String key, String ymd) {
    try {
      final box = Hive.box('matches_cache');
      final raw = box.get(key) ?? box.get('fotmob_matches_v1_$ymd');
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
            .map((g) => GoalEvent(
                  scorer: g['s'],
                  minute: g['m'],
                  isHome: g['h'],
                ))
            .toList(),
      );
}
