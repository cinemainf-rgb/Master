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
    final cacheKey = 'apifoot_v4_$iso';

    try {
      final url = Uri.parse('$_base?date=$iso&timezone=Africa/Cairo');
      final res = await http.get(
        url,
        headers: {'x-apisports-key': _apiKey},
      ).timeout(const Duration(seconds: 15));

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
      final homeEn = (homeTeam?['name'] ?? '').toString();
      final awayEn = (awayTeam?['name'] ?? '').toString();
      if (homeEn.isEmpty || awayEn.isEmpty) return null;

      final short = (status?['short'] ?? 'NS').toString();
      final elapsed = status?['elapsed'];
      if (['CANC', 'PST', 'ABD', 'AWD', 'WO'].contains(short)) return null;

      MatchStatus ms;
      String? minute;
      if (['FT', 'AET', 'PEN'].contains(short)) {
        ms = MatchStatus.finished;
      } else if (['1H', '2H', 'ET', 'BT', 'P', 'LIVE', 'INT'].contains(short)) {
        ms = MatchStatus.live;
        minute = elapsed != null ? "$elapsed'" : 'مباشر';
      } else if (short == 'HT') {
        ms = MatchStatus.halftime;
        minute = 'بين الشوطين';
      } else {
        ms = MatchStatus.scheduled;
      }

      final kickoff = DateTime.tryParse((fixture?['date'] ?? '').toString())?.toLocal() ?? DateTime.now();

      final leagueIdNum = league?['id'];
      final leagueNameEn = (league?['name'] ?? '').toString();
      final countryEn = (league?['country'] ?? '').toString();
      final leagueId = _mapLeagueId(leagueIdNum, leagueNameEn, countryEn);
      final leagueAr = _leagueNameAr(leagueId, leagueNameEn, countryEn);

      final goalsList = <GoalEvent>[];
      for (final ev in (f['events'] as List? ?? [])) {
        final e = ev as Map<String, dynamic>;
        final type = (e['type'] ?? '').toString().toLowerCase();
        if (type != 'goal') continue;
        final playerEn = (e['player']?['name'] ?? '').toString();
        final tMap = e['time'] as Map<String, dynamic>?;
        final min = tMap?['elapsed'];
        final extra = tMap?['extra'];
        final minStr = min != null ? "$min${extra != null ? '+$extra' : ''}'" : '';
        final teamId = e['team']?['id'];
        final isHome = teamId != null && teamId == homeTeam?['id'];
        if (playerEn.isNotEmpty) {
          goalsList.add(GoalEvent(
            scorer: isEn ? playerEn : _playerAr(playerEn),
            minute: minStr,
            isHome: isHome,
          ));
        }
      }

      return LiveMatch(
        id: '${fixture?['id']}',
        leagueId: leagueId,
        leagueName: isEn ? '$countryEn - $leagueNameEn'.trim() : leagueAr,
        leagueLogo: (league?['logo'] ?? '').toString(),
        homeTeam: isEn ? homeEn : _teamAr(homeEn),
        awayTeam: isEn ? awayEn : _teamAr(awayEn),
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

  static String _mapLeagueId(dynamic id, String name, String country) {
    final n = name.toLowerCase();
    final c = country.toLowerCase();
    final idStr = '$id';

    if (idStr == '39' || (c == 'england' && n.contains('premier league'))) return 'eng.1';
    if (idStr == '40' || (c == 'england' && n.contains('championship'))) return 'eng.2';
    if (idStr == '45') return 'eng.fa';
    if (idStr == '48') return 'eng.league_cup';
    if (idStr == '140') return 'esp.1';
    if (idStr == '143') return 'esp.copa_del_rey';
    if (idStr == '135') return 'ita.1';
    if (idStr == '137') return 'ita.coppa_italia';
    if (idStr == '78') return 'ger.1';
    if (idStr == '81') return 'ger.dfb_pokal';
    if (idStr == '61') return 'fra.1';
    if (idStr == '66') return 'fra.coupe_de_france';
    if (idStr == '88') return 'ned.1';
    if (idStr == '94') return 'por.1';
    if (idStr == '203') return 'tur.1';
    if (idStr == '144') return 'bel.1';
    if (idStr == '179') return 'sco.1';
    if (idStr == '2') return 'uefa.champions';
    if (idStr == '3') return 'uefa.europa';
    if (idStr == '848') return 'uefa.europa.conf';
    if (idStr == '531') return 'uefa.super_cup';
    if (idStr == '233' || c == 'egypt') return 'egy.1';
    if (idStr == '307' || c == 'saudi-arabia') return 'ksa.1';
    if (idStr == '200' || c == 'morocco') return 'mar.1';
    if (idStr == '202' || c == 'tunisia') return 'tun.1';
    if (idStr == '186' || c == 'algeria') return 'alg.1';
    if (idStr == '12') return 'caf.champions';
    if (idStr == '20') return 'caf.confed';
    if (idStr == '17' || idStr == '837') return 'afc.champions';
    if (idStr == '6') return 'caf.nations';
    if (idStr == '71') return 'bra.1';
    if (idStr == '128') return 'arg.1';
    if (idStr == '13') return 'conmebol.libertadores';
    if (idStr == '11') return 'conmebol.sudamericana';
    if (idStr == '1') return 'fifa.world';
    if (idStr == '4') return 'uefa.euro';
    if (idStr == '10') return 'fifa.friendly';

    return 'other';
  }

  static String _leagueNameAr(String id, String leagueName, String country) {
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
    };
    if (map.containsKey(id)) return map[id]!;

    const countries = {
      'ivory coast': 'كوت ديفوار',
      'côte d\'ivoire': 'كوت ديفوار',
      'france': 'فرنسا',
      'england': 'إنجلترا',
      'spain': 'إسبانيا',
      'italy': 'إيطاليا',
      'germany': 'ألمانيا',
      'saudi-arabia': 'السعودية',
      'egypt': 'مصر',
      'morocco': 'المغرب',
      'tunisia': 'تونس',
      'algeria': 'الجزائر',
      'brazil': 'البرازيل',
      'argentina': 'الأرجنتين',
    };
    final cAr = countries[country.toLowerCase()];
    if (cAr != null) return '$leagueName - $cAr';
    return leagueName.isNotEmpty ? leagueName : 'بطولات أخرى';
  }

  static String _teamAr(String en) {
    final k = en.toLowerCase().trim();
    const map = {
      // الدوري المصري بالكامل
      'al ahly': 'الأهلي', 'al ahly sc': 'الأهلي',
      'zamalek': 'الزمالك', 'zamalek sc': 'الزمالك',
      'pyramids': 'بيراميدز', 'pyramids fc': 'بيراميدز',
      'ismaily': 'الإسماعيلي', 'al masry': 'المصري', 'al masry sc': 'المصري',
      'ghazl el mehalla': 'غزل المحلة', 'ghazl al mahalla': 'غزل المحلة',
      'el gouna': 'الجونة', 'el gouna fc': 'الجونة',
      'abu qir semad': 'أبو قير للأسمدة', 'abu qir': 'أبو قير للأسمدة',
      'el mokawloon': 'المقاولون العرب', 'el mokawloon al arab': 'المقاولون العرب',
      'ceramica cleopatra': 'سيراميكا كليوباترا',
      'smouha': 'سموحة', 'smouha sc': 'سموحة',
      'pharco': 'فاركو', 'pharco fc': 'فاركو',
      'national bank of egypt': 'البنك الأهلي', 'national bank': 'البنك الأهلي',
      'enppi': 'إنبي',
      'modern future': 'مودرن فيوتشر', 'future fc': 'فيوتشر', 'modern sport': 'مودرن سبورت',
      'baladiyat el mahalla': 'بلدية المحلة', 'baladiyat al mahalla': 'بلدية المحلة',
      'ittihad alexandria': 'الاتحاد السكندري', 'al ittihad alexandria': 'الاتحاد السكندري',
      'zed': 'زد', 'zed fc': 'زد',
      'petrojet': 'بتروجت', 'petrojet sc': 'بتروجت',
      'tala\'ea el gaish': 'طلائع الجيش', 'talaea el gaish': 'طلائع الجيش',
      'al olympi': 'الأولمبي', 'olympic club': 'الأولمبي',
      'dina farms': 'دينا فارمز', 'wadi degla': 'وادي دجلة',
      'el daklyeh': 'الداخلية', 'haras el hodood': 'حرس الحدود',
      'aswan': 'أسوان', 'el entag el harby': 'الإنتاج الحربي',
      'misr lel makasa': 'مصر المقاصة', 'gazl el mahalla': 'غزل المحلة',

      // الدوري السعودي
      'al hilal': 'الهلال', 'al nassr': 'النصر', 'al ittihad': 'الاتحاد',
      'al ahli': 'الأهلي السعودي', 'al ahli jeddah': 'الأهلي السعودي',
      'al shabab': 'الشباب', 'al ettifaq': 'الاتفاق', 'al taawoun': 'التعاون',
      'al fateh': 'الفتح', 'al khaleej': 'الخليج', 'damac': 'ضمك',
      'al fayha': 'الفيحاء', 'al riyadh': 'الرياض', 'al wehda': 'الوحدة',
      'al okhdood': 'الأخدود', 'al qadsiah': 'القادسية', 'al kholood': 'الخلود',
      'al orobah': 'العروبة', 'al raed': 'الرائد', 'al hazem': 'الحزم',

      // المغرب / تونس / الجزائر
      'wydad casablanca': 'الوداد البيضاوي', 'wydad': 'الوداد',
      'raja casablanca': 'الرجاء البيضاوي', 'raja': 'الرجاء',
      'far rabat': 'الفتح الرباطي', 'rs berkane': 'نهضة بركان',
      'maghreb de fes': 'المغرب الفاسي', 'hassania agadir': 'حسنية أكادير',
      'esperance tunis': 'الترجي التونسي', 'esperance': 'الترجي',
      'etoile du sahel': 'النجم الساحلي', 'club africain': 'النادي الإفريقي',
      'cs sfaxien': 'النادي الصفاقسي',
      'mouloudia algiers': 'مولودية الجزائر', 'mc alger': 'مولودية الجزائر',
      'usm algiers': 'اتحاد الجزائر', 'usm alger': 'اتحاد الجزائر',
      'cr belouizdad': 'شباب بلوزداد', 'js kabylie': 'شبيبة القبائل',

      // إنجلترا
      'chelsea': 'تشيلسي', 'arsenal': 'أرسنال', 'liverpool': 'ليفربول',
      'manchester city': 'مانشستر سيتي', 'manchester united': 'مانشستر يونايتد',
      'tottenham': 'توتنهام', 'tottenham hotspur': 'توتنهام',
      'newcastle': 'نيوكاسل', 'newcastle united': 'نيوكاسل',
      'aston villa': 'أستون فيلا', 'west ham': 'وست هام',
      'brighton': 'برايتون', 'everton': 'إيفرتون', 'fulham': 'فولهام',
      'crystal palace': 'كريستال بالاس', 'wolves': 'وولفرهامبتون',
      'nottingham forest': 'نوتينجهام فورست', 'brentford': 'برينتفورد',
      'leicester': 'ليستر سيتي', 'leeds': 'ليدز يونايتد',
      'southampton': 'ساوثهامبتون', 'bournemouth': 'بورنموث',
      'burnley': 'بيرنلي', 'sunderland': 'سندرلاند',
      'sheffield united': 'شيفيلد يونايتد', 'coventry': 'كوفنتري',
      'hull city': 'هال سيتي', 'middlesbrough': 'ميدلزبره',
      'west brom': 'وست بروميتش', 'norwich': 'نورويتش سيتي',
      'watford': 'واتفورد', 'stoke': 'ستوك سيتي', 'swansea': 'سوانزي',
      'cardiff': 'كارديف', 'preston': 'بريستون', 'blackburn': 'بلاكبيرن',
      'bristol city': 'بريستول سيتي', 'millwall': 'ميلوول',
      'portsmouth': 'بورتسموث', 'derby': 'ديربي كاونتي',

      // إسبانيا
      'real madrid': 'ريال مدريد', 'barcelona': 'برشلونة',
      'atletico madrid': 'أتلتيكو مدريد', 'sevilla': 'إشبيلية',
      'real betis': 'ريال بيتيس', 'valencia': 'فالنسيا',
      'villarreal': 'فياريال', 'real sociedad': 'ريال سوسيداد',
      'athletic club': 'أتلتيك بلباو', 'athletic bilbao': 'أتلتيك بلباو',
      'girona': 'جيرونا', 'osasuna': 'أوساسونا', 'celta vigo': 'سيلتا فيجو',
      'mallorca': 'مايوركا', 'getafe': 'خيتافي', 'rayo vallecano': 'رايو فايكانو',
      'alaves': 'ألافيس', 'las palmas': 'لاس بالماس', 'espanyol': 'إسبانيول',
      'leganes': 'ليجانيس', 'valladolid': 'فايادوليد',

      // إيطاليا
      'juventus': 'يوفنتوس', 'inter': 'إنتر ميلان', 'inter milan': 'إنتر ميلان',
      'ac milan': 'ميلان', 'milan': 'ميلان', 'napoli': 'نابولي',
      'roma': 'روما', 'as roma': 'روما', 'lazio': 'لاتسيو',
      'atalanta': 'أتالانتا', 'fiorentina': 'فيورنتينا', 'bologna': 'بولونيا',
      'torino': 'تورينو', 'udinese': 'أودينيزي', 'genoa': 'جنوى',
      'monza': 'مونزا', 'lecce': 'ليتشي', 'cagliari': 'كالياري',
      'verona': 'هيلاس فيرونا', 'empoli': 'إمبولي', 'como': 'كومو',
      'parma': 'بارما', 'venezia': 'فينيسيا',

      // ألمانيا
      'bayern munich': 'بايرن ميونخ', 'bayern': 'بايرن ميونخ',
      'borussia dortmund': 'بوروسيا دورتموند', 'dortmund': 'دورتموند',
      'bayer leverkusen': 'باير ليفركوزن', 'rb leipzig': 'لايبزيغ',
      'eintracht frankfurt': 'آينتراخت فرانكفورت', 'stuttgart': 'شتوتغارت',
      'wolfsburg': 'فولفسبورغ', 'freiburg': 'فرايبورغ',
      'hoffenheim': 'هوفنهايم', 'werder bremen': 'فيردر بريمن',
      'mainz': 'ماينز', 'augsburg': 'أوغسبورغ', 'union berlin': 'يونيون برلين',
      'borussia monchengladbach': 'مونشنغلادباخ', 'st. pauli': 'سانت باولي',
      'heidenheim': 'هايدنهايم', 'bochum': 'بوخوم', 'holstein kiel': 'هولشتاين كيل',

      // فرنسا
      'paris saint-germain': 'باريس سان جيرمان', 'psg': 'باريس سان جيرمان',
      'marseille': 'مارسيليا', 'monaco': 'موناكو', 'lyon': 'ليون',
      'lille': 'ليل', 'nice': 'نيس', 'lens': 'لانس', 'rennes': 'رين',
      'toulouse': 'تولوز', 'strasbourg': 'ستراسبورغ', 'montpellier': 'مونبلييه',
      'nantes': 'نانت', 'reims': 'ريمس', 'brest': 'بريست',
      'auxerre': 'أوكسير', 'angers': 'أنجيه', 'le havre': 'لوهافر',
      'saint-etienne': 'سانت إتيان',

      // البرتغال / هولندا / تركيا / بلجيكا / اسكتلندا
      'fc porto': 'بورتو', 'porto': 'بورتو', 'benfica': 'بنفيكا',
      'sporting cp': 'سبورتينغ لشبونة', 'braga': 'براغا', 'maritimo': 'ماريتيمو',
      'ajax': 'أياكس', 'psv': 'آيندهوفن', 'feyenoord': 'فينورد',
      'galatasaray': 'غلطة سراي', 'fenerbahce': 'فنربخشة', 'besiktas': 'بشكتاش',
      'trabzonspor': 'طرابزون سبور', 'basaksehir': 'باشاك شهير',
      'anderlecht': 'أندرلخت', 'club brugge': 'كلوب بروج',
      'celtic': 'سلتيك', 'rangers': 'رينجرز',

      // أمريكا الجنوبية
      'flamengo': 'فلامينغو', 'palmeiras': 'بالميراس', 'santos': 'سانتوس',
      'corinthians': 'كورينثيانز', 'sao paulo': 'ساو باولو',
      'boca juniors': 'بوكا جونيورز', 'river plate': 'ريفر بليت',
    };

    if (map.containsKey(k)) return map[k]!;
    for (final e in map.entries) {
      if (k == e.key || k.contains(e.key)) return e.value;
    }
    return en;
  }

  static String _playerAr(String en) {
    final k = en.toLowerCase();
    if (k.contains('salah')) return 'محمد صلاح';
    if (k.contains('haaland')) return 'هالاند';
    if (k.contains('mbappe') || k.contains('mbappé')) return 'مبابي';
    if (k.contains('messi')) return 'ميسي';
    if (k.contains('ronaldo')) return 'كريستيانو رونالدو';
    if (k.contains('vinicius')) return 'فينيسيوس';
    if (k.contains('bellingham')) return 'بيلينجهام';
    if (k.contains('kane')) return 'كين';
    if (k.contains('lewandowski')) return 'ليفاندوفسكي';
    if (k.contains('neymar')) return 'نيمار';
    if (k.contains('trezeguet')) return 'تريزيجيه';
    if (k.contains('zizo')) return 'زيزو';
    return en;
  }

  static List<LiveMatch> _sortMatches(List<LiveMatch> list) {
    final copy = List<LiveMatch>.from(list);
    copy.sort((a, b) {
      final pa = _leaguePriority(a.leagueId);
      final pb = _leaguePriority(b.leagueId);
      if (pa != pb) return pa.compareTo(pb);
      return a.kickoff.compareTo(b.kickoff);
    });
    return copy;
  }

  static int _leaguePriority(String id) {
    switch (id) {
      case 'egy.1': return 0;
      case 'eng.1': return 1;
      case 'esp.1': return 2;
      case 'ita.1': return 3;
      case 'ger.1': return 4;
      case 'fra.1': return 5;
      case 'ksa.1': return 6;
      case 'uefa.champions': return 7;
      case 'uefa.europa': return 8;
      case 'caf.champions': return 9;
      case 'mar.1': return 10;
      case 'tun.1': return 11;
      case 'alg.1': return 12;
      default: return 50;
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
        'leagueLogo': m.leagueLogo,
        'home': m.homeTeam, 'away': m.awayTeam,
        'homeLogo': m.homeLogo, 'awayLogo': m.awayLogo,
        'hs': m.homeScore, 'as': m.awayScore,
        'status': m.status.name, 'minute': m.minute,
        'kickoff': m.kickoff.toIso8601String(),
        'venue': m.venue, 'round': m.round,
        'goals': m.goals.map((g) => {'s': g.scorer, 'm': g.minute, 'h': g.isHome}).toList(),
      };

  static LiveMatch _fromJson(Map<String, dynamic> j) => LiveMatch(
        id: j['id'], leagueId: j['leagueId'], leagueName: j['leagueName'],
        leagueLogo: j['leagueLogo'] ?? '',
        homeTeam: j['home'], awayTeam: j['away'],
        homeLogo: j['homeLogo'], awayLogo: j['awayLogo'],
        homeScore: j['hs'] ?? 0, awayScore: j['as'] ?? 0,
        status: MatchStatus.values.firstWhere((s) => s.name == j['status'], orElse: () => MatchStatus.scheduled),
        minute: j['minute'], kickoff: DateTime.parse(j['kickoff']),
        venue: j['venue'], round: j['round'],
        goals: (j['goals'] as List? ?? []).map((g) => GoalEvent(scorer: g['s'], minute: g['m'], isHome: g['h'])).toList(),
      );
}
