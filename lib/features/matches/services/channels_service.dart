import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;
import '../models/match_models.dart';

class ChannelsService {
  static const _cachePrefix = 'channels_v4_';
  static const _ttlHours = 3;

  // الأقمار ذات الأولوية (تظهر أولاً)
  static const List<Map<String, String>> prioritySatellites = [
    {'key': 'nilesat', 'match': '7.0° West'},
    {'key': 'badr', 'match': '26.0° East'},
    {'key': 'eutelsat16', 'match': '16.0° East'},
    {'key': 'amos', 'match': '4.0° West'},
    {'key': 'bulgaria', 'match': '1.9° East'},
    {'key': 'hotbird', 'match': '13.0° East'},
  ];

  static const Map<String, List<String>> _teamAliases = {
    '【entity-chelsea¦canonical_name=chelsea】': ['【entity-chelsea¦canonical_name=chelsea】', 'تشيلسي', 'تشلسي', 'تشيلسى'],
    'coventry': ['coventry', 'كوفنتري', 'كوفنتري سيتي'],
    '【entity-tottenham¦canonical_name=Tottenham Hotspur FC】': ['【entity-tottenham¦canonical_name=Tottenham Hotspur FC】', '【entity-spurs¦canonical_name=spurs】', 'توتنهام', 'توتنهام هوتسبير'],
    '【entity-bournemouth¦canonical_name=bournemouth】': ['【entity-bournemouth¦canonical_name=bournemouth】', 'بورنموث'],
    'arsenal': ['arsenal', 'أرسنال', 'ارسنال'],
    'liverpool': ['liverpool', 'ليفربول'],
    'manchester united': ['manchester united', 'man utd', 'مانشستر يونايتد', 'مان يونايتد'],
    'manchester city': ['manchester city', 'man city', 'مانشستر سيتي', 'مان سيتي'],
    'real madrid': ['real madrid', 'ريال مدريد'],
    'barcelona': ['barcelona', 'barca', 'برشلونة', 'برشلونه'],
    'atletico madrid': ['atletico', 'أتلتيكو', 'اتليتكو'],
    'bayern munich': ['bayern', 'بايرن', 'بايرن ميونخ'],
    'borussia dortmund': ['dortmund', 'دورتموند'],
    'juventus': ['juventus', 'يوفنتوس', 'يوفي'],
    'inter': ['inter milan', 'internazionale', 'إنتر', 'انتر'],
    'ac milan': ['ac milan', 'ميلان'],
    'napoli': ['napoli', 'نابولي'],
    'psg': ['psg', 'paris saint', 'باريس سان جيرمان', 'باريس'],
    'newcastle': ['newcastle', 'نيوكاسل'],
    'aston villa': ['aston villa', 'أستون فيلا'],
    'west ham': ['west ham', 'وست هام'],
    'brighton': ['brighton', 'برايتون'],
    'everton': ['everton', 'إيفرتون'],
    'fulham': ['fulham', 'فولهام'],
    'crystal palace': ['crystal palace', 'كريستال بالاس'],
    'wolves': ['wolves', 'ولفرهامبتون'],
    'nottingham': ['nottingham', 'نوتينجهام'],
    'brentford': ['brentford', 'برينتفورد'],
    'leicester': ['leicester', 'ليستر'],
    'leeds': ['leeds', 'ليدز'],
    'southampton': ['southampton', 'ساوثهامبتون'],
    'burnley': ['burnley', 'بيرنلي'],
    'sheffield': ['sheffield', 'شيفيلد'],
    'sunderland': ['sunderland', 'سندرلاند'],
    'middlesbrough': ['middlesbrough', 'ميدلزبره'],
    'hull city': ['hull', 'هال سيتي'],
    'stoke': ['stoke', 'ستوك'],
    'swansea': ['swansea', 'سوانزي'],
    'cardiff': ['cardiff', 'كارديف'],
    'west brom': ['west brom', 'وست بروميتش'],
    'norwich': ['norwich', 'نورويتش'],
    'watford': ['watford', 'واتفورد'],
    'portsmouth': ['portsmouth', 'بورتسموث'],
    'derby': ['derby', 'ديربي'],
    'qpr': ['qpr', 'كوينز بارك'],
    'millwall': ['millwall', 'ميلوول'],
    'preston': ['preston', 'بريستون'],
    'blackburn': ['blackburn', 'بلاكبيرن'],
    'bristol': ['bristol', 'بريستول'],
    'luton': ['luton', 'لوتون'],
    'oxford': ['oxford', 'أوكسفورد'],
    'plymouth': ['plymouth', 'بليموث'],
  };

  static const List<MatchChannel> _knownChannels = [
    // ===== Nilesat 7W =====
    MatchChannel(name: '【entity-beIN¦canonical_name=beIN】 Sports MENA 1', satellite: 'Nilesat', position: '7.0° West', isFree: false, frequency: '11823', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF5E35B1), logoText: '【entity-beIN¦canonical_name=beIN】\n1'),
    MatchChannel(name: '【entity-beIN¦canonical_name=beIN】 Sports MENA 2', satellite: 'Nilesat', position: '7.0° West', isFree: false, frequency: '11823', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF5E35B1), logoText: '【entity-beIN¦canonical_name=beIN】\n2'),
    MatchChannel(name: '【entity-beIN¦canonical_name=beIN】 XTRA 1', satellite: 'Nilesat', position: '7.0° West', isFree: true, frequency: '12604', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF7B1FA2), logoText: 'XTRA\n1'),
    MatchChannel(name: '【entity-beIN¦canonical_name=beIN】 XTRA 2', satellite: 'Nilesat', position: '7.0° West', isFree: true, frequency: '12604', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF7B1FA2), logoText: 'XTRA\n2'),
    MatchChannel(name: 'Dubai Sports 1', satellite: 'Nilesat', position: '7.0° West', isFree: true, frequency: '11785', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF00897B), logoText: 'DUBAI\n1'),
    MatchChannel(name: 'Dubai Sports 2', satellite: 'Nilesat', position: '7.0° West', isFree: true, frequency: '11785', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF00897B), logoText: 'DUBAI\n2'),
    MatchChannel(name: 'AD Sports 1', satellite: 'Nilesat', position: '7.0° West', isFree: true, frequency: '12091', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFFD32F2F), logoText: 'AD\n1'),
    MatchChannel(name: 'AD Sports 2', satellite: 'Nilesat', position: '7.0° West', isFree: true, frequency: '12091', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFFD32F2F), logoText: 'AD\n2'),
    MatchChannel(name: 'Al Kass 1', satellite: 'Nilesat', position: '7.0° West', isFree: true, frequency: '11938', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF6A1B9A), logoText: 'KASS\n1'),
    MatchChannel(name: 'ON Time Sports 1', satellite: 'Nilesat', position: '7.0° West', isFree: true, frequency: '11785', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFFC62828), logoText: 'ON\n1'),
    MatchChannel(name: '【entity-Al Ahly TV¦canonical_name=Al Ahly TV】', satellite: 'Nilesat', position: '7.0° West', isFree: true, frequency: '11843', polarity: 'H', symbolRate: '27500', quality: 'SD', logoColor: Color(0xFFB71C1C), logoText: 'AHLY'),
    MatchChannel(name: '【entity-MBC Action¦canonical_name=MBC Action】', satellite: 'Nilesat', position: '7.0° West', isFree: true, frequency: '11258', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFFE65100), logoText: 'MBC\nACT'),

    // ===== Badr / Arabsat 26E =====
    MatchChannel(name: '【entity-beIN¦canonical_name=beIN】 Sports MENA 1', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF5E35B1), logoText: 'beIN\n1'),
    MatchChannel(name: 'beIN Sports MENA 2', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF5E35B1), logoText: 'beIN\n2'),
    MatchChannel(name: 'beIN Sports MENA 3', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF5E35B1), logoText: 'beIN\n3'),
    MatchChannel(name: 'beIN Sports MENA 4', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF5E35B1), logoText: 'beIN\n4'),
    MatchChannel(name: 'beIN Sports MENA 5', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF5E35B1), logoText: 'beIN\n5'),
    MatchChannel(name: 'beIN Sports MENA 6', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF5E35B1), logoText: 'beIN\n6'),
    MatchChannel(name: 'beIN Sports MENA 7', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF5E35B1), logoText: '【entity-beIN¦canonical_name=beIN】\n7'),
    MatchChannel(name: '【entity-beIN¦canonical_name=beIN】 Sports Premium 1', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'FHD', logoColor: Color(0xFF4A148C), logoText: '【entity-beIN¦canonical_name=beIN】\nPRE1'),
    MatchChannel(name: '【entity-beIN¦canonical_name=beIN】 Sports Premium 2', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'FHD', logoColor: Color(0xFF4A148C), logoText: 'beIN\nPRE2'),
    MatchChannel(name: 'beIN Sports Premium 3', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'FHD', logoColor: Color(0xFF4A148C), logoText: 'beIN\nPRE3'),
    MatchChannel(name: 'beIN Sports English 1', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF4527A0), logoText: 'beIN\nEN1'),
    MatchChannel(name: 'beIN Sports English 2', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11547', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF4527A0), logoText: 'beIN\nEN2'),
    MatchChannel(name: 'SSC 1', satellite: 'Badr', position: '26.0° East', isFree: true, frequency: '11411', polarity: 'H', symbolRate: '30000', quality: 'HD', logoColor: Color(0xFF00695C), logoText: 'SSC\n1'),
    MatchChannel(name: 'SSC 2', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11411', polarity: 'H', symbolRate: '30000', quality: 'HD', logoColor: Color(0xFF00695C), logoText: 'SSC\n2'),
    MatchChannel(name: 'SSC Extra 1', satellite: 'Badr', position: '26.0° East', isFree: false, frequency: '11411', polarity: 'H', symbolRate: '30000', quality: 'HD', logoColor: Color(0xFF004D40), logoText: 'SSC\nEX1'),
    MatchChannel(name: 'KSA Sports 1', satellite: 'Badr', position: '26.0° East', isFree: true, frequency: '11270', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF2E7D32), logoText: 'KSA\n1'),
    MatchChannel(name: 'IRIB Varzesh', satellite: 'Badr', position: '26.0° East', isFree: true, frequency: '11881', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF1565C0), logoText: 'IRIB\nVAR'),
    MatchChannel(name: 'IRIB TV3', satellite: 'Badr', position: '26.0° East', isFree: true, frequency: '11881', polarity: 'V', symbolRate: '27500', quality: 'SD', logoColor: Color(0xFF1565C0), logoText: 'IRIB\n3'),

    // ===== Eutelsat 16E =====
    MatchChannel(name: 'Arena Sport 1', satellite: 'Eutelsat 16', position: '16.0° East', isFree: false, frequency: '10720', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF283593), logoText: 'ARENA\n1'),
    MatchChannel(name: 'Arena Sport 2', satellite: 'Eutelsat 16', position: '16.0° East', isFree: false, frequency: '10720', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF283593), logoText: 'ARENA\n2'),
    MatchChannel(name: 'Arena Sport 3', satellite: 'Eutelsat 16', position: '16.0° East', isFree: false, frequency: '10720', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF283593), logoText: 'ARENA\n3'),
    MatchChannel(name: 'Arena Sport 4', satellite: 'Eutelsat 16', position: '16.0° East', isFree: false, frequency: '10720', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF283593), logoText: 'ARENA\n4'),
    MatchChannel(name: 'Arena Sport 6', satellite: 'Eutelsat 16', position: '16.0° East', isFree: false, frequency: '10720', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF283593), logoText: 'ARENA\n6'),
    MatchChannel(name: 'Sport Klub 1', satellite: 'Eutelsat 16', position: '16.0° East', isFree: false, frequency: '11554', polarity: 'V', symbolRate: '30000', quality: 'HD', logoColor: Color(0xFF37474F), logoText: 'SK\n1'),
    MatchChannel(name: 'Sport Klub 2', satellite: 'Eutelsat 16', position: '16.0° East', isFree: false, frequency: '11554', polarity: 'V', symbolRate: '30000', quality: 'HD', logoColor: Color(0xFF37474F), logoText: 'SK\n2'),

    // ===== Amos 4W =====
    MatchChannel(name: 'Sport 1 Hungary', satellite: 'Amos', position: '4.0° West', isFree: false, frequency: '10723', polarity: 'V', symbolRate: '30000', quality: 'HD', logoColor: Color(0xFF1565C0), logoText: 'SPORT\n1'),
    MatchChannel(name: 'Sport 2 Hungary', satellite: 'Amos', position: '4.0° West', isFree: false, frequency: '10723', polarity: 'V', symbolRate: '30000', quality: 'HD', logoColor: Color(0xFF1565C0), logoText: 'SPORT\n2'),

    // ===== BulgariaSat 1.9E =====
    MatchChannel(name: 'Max Sport 1', satellite: 'BulgariaSat', position: '1.9° East', isFree: false, frequency: '12380', polarity: 'H', symbolRate: '30000', quality: 'HD', logoColor: Color(0xFFAD1457), logoText: 'MAX\n1'),
    MatchChannel(name: 'Max Sport 2', satellite: 'BulgariaSat', position: '1.9° East', isFree: false, frequency: '12380', polarity: 'H', symbolRate: '30000', quality: 'HD', logoColor: Color(0xFFAD1457), logoText: 'MAX\n2'),
    MatchChannel(name: 'Max Sport 3', satellite: 'BulgariaSat', position: '1.9° East', isFree: false, frequency: '12380', polarity: 'H', symbolRate: '30000', quality: 'HD', logoColor: Color(0xFFAD1457), logoText: 'MAX\n3'),
    MatchChannel(name: 'Max Sport 4', satellite: 'BulgariaSat', position: '1.9° East', isFree: false, frequency: '12380', polarity: 'H', symbolRate: '30000', quality: 'HD', logoColor: Color(0xFFAD1457), logoText: 'MAX\n4'),
    MatchChannel(name: 'Diema Sport 1', satellite: 'BulgariaSat', position: '1.9° East', isFree: false, frequency: '12456', polarity: 'H', symbolRate: '30000', quality: 'HD', logoColor: Color(0xFF00695C), logoText: 'DIEMA\n1'),
    MatchChannel(name: 'Diema Sport 2', satellite: 'BulgariaSat', position: '1.9° East', isFree: false, frequency: '12456', polarity: 'H', symbolRate: '30000', quality: 'HD', logoColor: Color(0xFF00695C), logoText: 'DIEMA\n2'),

    // ===== Hotbird 13E =====
    MatchChannel(name: '【entity-Sky Sport Serie A¦canonical_name=Sky Sports Football】', satellite: 'Hotbird', position: '13.0° East', isFree: false, frequency: '11958', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF001E62), logoText: 'SKY\nITA'),
    MatchChannel(name: 'Nova Sport 1', satellite: 'Hotbird', position: '13.0° East', isFree: false, frequency: '12054', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF00695C), logoText: 'NOVA\n1'),
    MatchChannel(name: 'Nova Sport 2', satellite: 'Hotbird', position: '13.0° East', isFree: false, frequency: '12054', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF00695C), logoText: 'NOVA\n2'),

    // ===== أقمار تانية (تظهر بعد الـ 6 الأساسيين) =====
    MatchChannel(name: '【entity-beIN Sports 1 France¦canonical_name=beIN】', satellite: 'Eutelsat 5W', position: '5.0° West', isFree: false, frequency: '12564', polarity: 'V', symbolRate: '29950', quality: 'HD', logoColor: Color(0xFF5E35B1), logoText: '【entity-beIN¦canonical_name=beIN】\nFR1'),
    MatchChannel(name: '【entity-beIN Sports 2 France¦canonical_name=beIN】', satellite: 'Eutelsat 5W', position: '5.0° West', isFree: false, frequency: '12564', polarity: 'V', symbolRate: '29950', quality: 'HD', logoColor: Color(0xFF5E35B1), logoText: '【entity-beIN¦canonical_name=beIN】\nFR2'),
    MatchChannel(name: '【entity-beIN Sports 3 France¦canonical_name=beIN】', satellite: 'Eutelsat 5W', position: '5.0° West', isFree: false, frequency: '12564', polarity: 'V', symbolRate: '29950', quality: 'HD', logoColor: Color(0xFF5E35B1), logoText: '【entity-beIN¦canonical_name=beIN】\nFR3'),
    MatchChannel(name: 'Sky Sports Premier League', satellite: 'Astra', position: '28.2° East', isFree: false, frequency: '12012', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF001E62), logoText: 'SKY\nPL'),
    MatchChannel(name: 'Sky Sports Main Event', satellite: 'Astra', position: '28.2° East', isFree: false, frequency: '12110', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF001E62), logoText: 'SKY\nME'),
    MatchChannel(name: '【entity-Sky Sports Football¦canonical_name=Sky Sports Football】', satellite: 'Astra', position: '28.2° East', isFree: false, frequency: '12012', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF001E62), logoText: 'SKY\nFB'),
    MatchChannel(name: 'Sky Sport Bundesliga', satellite: 'Astra', position: '19.2° East', isFree: false, frequency: '11720', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF001E62), logoText: 'SKY\nBUN'),
    MatchChannel(name: 'Sky Sport 7 Germany', satellite: 'Astra', position: '19.2° East', isFree: false, frequency: '11720', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF001E62), logoText: 'SKY\nDE7'),
    MatchChannel(name: 'Sky Sport 7 Austria', satellite: 'Astra', position: '19.2° East', isFree: false, frequency: '12012', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF001E62), logoText: 'SKY\nAT7'),
    MatchChannel(name: '【entity-Canal+ Sport¦canonical_name=Canal+ Sport】', satellite: 'Astra', position: '19.2° East', isFree: false, frequency: '11817', polarity: 'V', symbolRate: '29700', quality: 'HD', logoColor: Color(0xFF111111), logoText: 'C+'),
    MatchChannel(name: 'Canal+ Foot', satellite: 'Astra', position: '19.2° East', isFree: false, frequency: '12012', polarity: 'V', symbolRate: '29700', quality: 'HD', logoColor: Color(0xFF111111), logoText: 'C+\nFOOT'),
    MatchChannel(name: 'Canal+ Live 4', satellite: 'Astra', position: '19.2° East', isFree: false, frequency: '11817', polarity: 'V', symbolRate: '29700', quality: 'HD', logoColor: Color(0xFF111111), logoText: 'C+L4'),
    MatchChannel(name: 'Canal+ Live 6', satellite: 'Astra', position: '19.2° East', isFree: false, frequency: '11817', polarity: 'V', symbolRate: '29700', quality: 'HD', logoColor: Color(0xFF111111), logoText: 'C+L6'),
    MatchChannel(name: '【entity-SuperSport¦canonical_name=SuperSport】 Premier League', satellite: 'Eutelsat 36', position: '36.0° East', isFree: false, frequency: '12245', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF0277BD), logoText: 'SS\nPL'),
    MatchChannel(name: '【entity-SuperSport¦canonical_name=SuperSport】 Football Africa', satellite: 'Eutelsat 36', position: '36.0° East', isFree: false, frequency: '12245', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF0277BD), logoText: 'SS\nAFA'),
    MatchChannel(name: '【entity-SuperSport¦canonical_name=SuperSport】 MaXimo', satellite: 'Eutelsat 36', position: '36.0° East', isFree: false, frequency: '12245', polarity: 'H', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF0277BD), logoText: 'SS\nMAX'),
    MatchChannel(name: 'DAZN 1 España', satellite: 'Astra', position: '19.2° East', isFree: false, frequency: '10788', polarity: 'V', symbolRate: '22000', quality: 'HD', logoColor: Color(0xFF111111), logoText: 'DAZN\nES'),
    MatchChannel(name: 'Movistar+ LaLiga', satellite: 'Astra', position: '19.2° East', isFree: false, frequency: '10788', polarity: 'V', symbolRate: '22000', quality: 'HD', logoColor: Color(0xFF00A8E8), logoText: 'M+\nLAL'),
    MatchChannel(name: '【entity-ESPN¦canonical_name=ESPN】', satellite: 'Intelsat', position: '22.0° West', isFree: false, frequency: '11501', polarity: 'H', symbolRate: '30000', quality: 'HD', logoColor: Color(0xFFD32F2F), logoText: '【entity-ESPN¦canonical_name=ESPN】'),
    MatchChannel(name: '【entity-ESPN¦canonical_name=ESPN】 2', satellite: 'Intelsat', position: '22.0° West', isFree: false, frequency: '11501', polarity: 'H', symbolRate: '30000', quality: 'HD', logoColor: Color(0xFFD32F2F), logoText: '【entity-ESPN¦canonical_name=ESPN】\n2'),
    MatchChannel(name: 'TNT Sports 1', satellite: 'Astra', position: '28.2° East', isFree: false, frequency: '11426', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF000000), logoText: 'TNT\n1'),
    MatchChannel(name: 'Persiana Sport', satellite: 'Yahsat', position: '52.5° East', isFree: true, frequency: '11958', polarity: 'V', symbolRate: '27500', quality: 'HD', logoColor: Color(0xFF004D40), logoText: 'PERS\nSPORT'),
  ];

  static Future<List<MatchChannel>> fetchChannelsForMatch(LiveMatch match) async {
    final box = Hive.box('channels_cache');
    final cacheKey = '$_cachePrefix${match.id}';

    final cached = _readCache(box, cacheKey);
    if (cached != null) return cached;

    final all = <MatchChannel>[];

    try {
      final results = await Future.wait([
        _fetchFromR1tec(match),
        _fetchFromBloggerFeed(match),
      ]);
      for (final list in results) {
        all.addAll(list);
      }
    } catch (_) {}

    // دايماً نضمن قنوات البطولة الأساسية
    all.addAll(_leagueCoreChannels(match));

    var result = _dedupe(all);
    result = _sortByPriority(result);

    if (result.isEmpty) {
      final stale = _readCache(box, cacheKey, ignoreTtl: true);
      if (stale != null) return stale;
      result = _smartFallbackByLeague(match);
    }

    if (result.isNotEmpty) {
      await box.put(cacheKey, jsonEncode({
        'ts': DateTime.now().millisecondsSinceEpoch,
        'channels': result.map(_channelToJson).toList(),
      }));
    }
    return result;
  }

  /// ترتيب: الأقمار الستة المهمة أولاً ثم الباقي
  static List<MatchChannel> _sortByPriority(List<MatchChannel> list) {
    int rank(MatchChannel c) {
      final pos = c.position.toLowerCase();
      final sat = c.satellite.toLowerCase();
      if (sat.contains('nilesat') || pos.contains('7.0')) return 0;
      if (sat.contains('badr') || sat.contains('arabsat') || pos.contains('26.0')) return 1;
      if (pos.contains('16.0') || sat.contains('eutelsat 16')) return 2;
      if (sat.contains('amos') || pos.contains('4.0° west')) return 3;
      if (sat.contains('bulgaria') || pos.contains('1.9')) return 4;
      if (sat.contains('hotbird') || pos.contains('13.0')) return 5;
      return 6;
    }

    final indexed = list.asMap().entries.toList();
    indexed.sort((a, b) {
      final ra = rank(a.value);
      final rb = rank(b.value);
      if (ra != rb) return ra.compareTo(rb);
      return a.key.compareTo(b.key); // الحفاظ على الترتيب الأصلي داخل نفس القمر
    });
    return indexed.map((e) => e.value).toList();
  }

  static List<MatchChannel> _leagueCoreChannels(LiveMatch match) {
    final lid = match.leagueId;
    final out = <MatchChannel>[];

    if (lid == 'eng.1' || lid == 'eng.fa' || lid == 'eng.league_cup' || lid == 'eng.2') {
      out.addAll(_knownChannels.where((c) =>
          c.name == 'beIN Sports MENA 1' ||
          c.name == 'beIN Sports MENA 2' ||
          c.name == 'beIN Sports Premium 1' ||
          c.name == 'beIN Sports English 1' ||
          c.name == 'Sky Sports Premier League' ||
          c.name == 'Sky Sports Main Event' ||
          c.name == '【entity-Sky Sports Football¦canonical_name=Sky Sports Football】' ||
          c.name == '【entity-SuperSport¦canonical_name=SuperSport】 Premier League' ||
          c.name == '【entity-Canal+ Sport¦canonical_name=Canal+ Sport】' ||
          c.name == 'Canal+ Foot' ||
          c.name == '【entity-ESPN¦canonical_name=ESPN】' ||
          c.name == '【entity-ESPN¦canonical_name=ESPN】 2'));
    } else if (lid == 'esp.1') {
      out.addAll(_knownChannels.where((c) =>
          c.name == '【entity-beIN Sports¦canonical_name=beIN】 MENA 1' || c.name == '【entity-beIN Sports¦canonical_name=beIN】 MENA 2' || c.name == 'Movistar+ LaLiga'));
    } else if (lid == 'ita.1') {
      out.addAll(_knownChannels.where((c) =>
          c.name == 'beIN Sports MENA 3' || c.name == 'Sky Sport Serie A'));
    } else if (lid == 'ger.1') {
      out.addAll(_knownChannels.where((c) =>
          c.name == 'beIN Sports MENA 4' || c.name == 'Sky Sport Bundesliga'));
    } else if (lid == 'fra.1') {
      out.addAll(_knownChannels.where((c) =>
          c.name == 'beIN Sports MENA 2' || c.name == 'Canal+ Sport'));
    } else if (lid == 'uefa.champions' || lid == 'uefa.europa') {
      out.addAll(_knownChannels.where((c) => c.name.startsWith('beIN Sports MENA')));
    } else {
      out.addAll(_knownChannels.where((c) => c.name == 'beIN Sports MENA 1' || c.name == 'beIN Sports MENA 2'));
    }
    return out;
  }

  static List<MatchChannel>? _readCache(Box box, String key, {bool ignoreTtl = false}) {
    final raw = box.get(key);
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw.toString()) as Map<String, dynamic>;
      final ts = (map['ts'] as num?)?.toInt() ?? 0;
      final age = DateTime.now().millisecondsSinceEpoch - ts;
      if (!ignoreTtl && age > _ttlHours * 3600 * 1000) return null;
      final list = (map['channels'] as List? ?? [])
          .map((j) => _channelFromJson(j as Map<String, dynamic>))
          .toList();
      return list.isEmpty ? null : list;
    } catch (_) {
      return null;
    }
  }

  static Future<List<MatchChannel>> _fetchFromR1tec(LiveMatch match) async {
    try {
      final ymd = match.kickoff.toIso8601String().substring(0, 10);
      final urls = [
        'https://fixtures-api.r1tec.workers.dev/api/v1/matches/$ymd',
        'https://raw.githubusercontent.com/montadera-del/sat-schedule/main/matches.json',
      ];
      final out = <MatchChannel>[];
      for (final u in urls) {
        try {
          final res = await http.get(Uri.parse(u)).timeout(const Duration(seconds: 8));
          if (res.statusCode != 200) continue;
          final data = jsonDecode(res.body);
          final list = data is List ? data : (data['matches'] as List? ?? []);
          for (final item in list) {
            final map = item as Map<String, dynamic>;
            final home = (map['home'] ?? map['home_team'] ?? '').toString().toLowerCase();
            final away = (map['away'] ?? map['away_team'] ?? '').toString().toLowerCase();
            if (_teamsMatch(home, away, match)) {
              final chList = map['channels'] as List? ?? [];
              for (final ch in chList) {
                final cMap = ch is Map ? ch : {'name': ch.toString()};
                final name = (cMap['name'] ?? cMap['channel'] ?? '').toString();
                if (name.isEmpty) continue;
                final satRaw = (cMap['satellite'] ?? '').toString();
                final posRaw = (cMap['position'] ?? cMap['degree'] ?? '').toString();
                final known = _findKnown(name, satRaw.isNotEmpty ? satRaw : posRaw);
                if (known != null) {
                  out.add(known);
                } else {
                  final sat = satRaw.isNotEmpty || posRaw.isNotEmpty
                      ? _normalizeSat(satRaw, posRaw)
                      : _satelliteForChannel(name);
                  out.add(_buildFromRaw(
                    name: name,
                    satellite: sat.satellite,
                    position: sat.position,
                    isFree: cMap['is_free'] == true || cMap['free'] == true || cMap['isFree'] == true || _defaultFreeByName(name),
                    frequency: cMap['frequency']?.toString(),
                    polarity: cMap['polarity']?.toString(),
                    symbolRate: cMap['symbol_rate']?.toString() ?? cMap['symbolRate']?.toString(),
                    quality: cMap['quality']?.toString(),
                  ));
                }
              }
            }
          }
        } catch (_) {}
      }
      return out;
    } catch (_) {
      return [];
    }
  }

  static Future<List<MatchChannel>> _fetchFromBloggerFeed(LiveMatch match) async {
    try {
      final url = Uri.parse(
        'https://fixturessat.blogspot.com/feeds/posts/default?alt=json&max-results=50',
      );
      final res = await http.get(url).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return [];
      final data = jsonDecode(res.body);
      final entries = data['feed']?['entry'] as List? ?? [];

      final aliases = _aliasesForMatch(match);
      final out = <MatchChannel>[];

      for (final entry in entries) {
        final eMap = entry as Map<String, dynamic>;
        final title = (eMap['title']?['\$t'] ?? '').toString();
        final content = (eMap['content']?['\$t'] ?? '').toString();
        final fullText = '$title $content';
        final lower = _normalizeAr(fullText);

        int matches = 0;
        for (final a in aliases) {
          if (lower.contains(_normalizeAr(a))) matches++;
        }
        if (matches < 2 && !_hasOneStrongMatch(lower, aliases)) continue;

        out.addAll(_parseChannelsFromHtml(content, title));
      }
      return out;
    } catch (_) {
      return [];
    }
  }

  static bool _hasOneStrongMatch(String lower, List<String> aliases) {
    final longAliases = aliases.where((a) => a.length >= 5).toList();
    for (final a in longAliases) {
      if (lower.contains(_normalizeAr(a))) return true;
    }
    return false;
  }

  static List<MatchChannel> _parseChannelsFromHtml(String html, String title) {
    final text = html
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p>|</div>|</li>|</h\d>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]+>'), ' ')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    final channelRegex = RegExp(
      r'(beIN(?:\s+Sports)?(?:\s+(?:MENA|Premium|English|France|Turkey|Connect|XTRA|SPORTS)?\s*[A-Za-z0-9]*)|'
      r'Canal\+\s*(?:Sport|Foot|Live\s*\d*)?|'
      r'Sky\s+(?:Sports?|Sport)\s*[A-Za-z0-9\s]*|'
      r'TNT\s+Sports\s*\d*|'
      r'DAZN(?:\s*\d)?(?:\s+[A-Za-z]+)?|'
      r'SSC(?:\s+(?:Extra\s*\d+|Sports)?\s*\d*)?|'
      r'Dubai\s+Sports\s*\d*|'
      r'AD\s+Sports\s*\d*|'
      r'KSA\s+Sports\s*\d*|'
      r'Al\s+Kass\s*\d*|'
      r'IRIB\s+[A-Za-z0-9]+|'
      r'Persiana(?:\s+Sport)?\s*\d*|'
      r'Arena\s+Sport\s*\d*|'
      r'Nova\s+Sport\s*\d*|'
      r'Sport\s*Klub\s*\d*|'
      r'Max\s+Sport\s*\d*|'
      r'Diema\s+Sport\s*\d*|'
      r'Sport\s+[12]\s+Hungary|'
      r'Movistar(?:\+|\s+LaLiga|\s+Deportes)?\s*\d*|'
      r'SuperSport\s+[A-Za-z\s]*|'
      r'Star\s+Sports\s*[A-Za-z0-9\s]*|'
      r'ESPN(?:\s*\d)?|'
      r'Fox\s+Sports\s*\d*|'
      r'MBC\s+Action|'
      r'ON\s+Time\s+Sports\s*\d*|'
      r'Al\s+Ahly\s+TV|'
      r'DMC\s+Sports|'
      r'Viaplay(?:\s+Sports)?\s*\d*|'
      r'Stan\s+Sport|'
      r'beIN\s+Connect)',
      caseSensitive: false,
    );

    final names = channelRegex
        .allMatches(text)
        .map((m) => m.group(0)!.trim())
        .where((s) => s.length >= 3)
        .toSet()
        .toList();

    if (names.isEmpty) return [];

    final out = <MatchChannel>[];
    for (final rawName in names) {
      final idx = text.toLowerCase().indexOf(rawName.toLowerCase());
      final snippet = idx >= 0
          ? text.substring(
              (idx - 60).clamp(0, text.length),
              (idx + 140).clamp(0, text.length),
            )
          : text;

      final known = _findKnown(rawName);
      final freeByKeyword = RegExp(r'مفتوحة|مجانية|FTA|Free|غير مشفرة', caseSensitive: false).hasMatch(snippet);
      final encByKeyword = RegExp(r'مشفرة|باقة|Encrypted|Paid', caseSensitive: false).hasMatch(snippet);

      if (known != null) {
        out.add(MatchChannel(
          name: known.name,
          satellite: known.satellite,
          position: known.position,
          isFree: encByKeyword ? false : (freeByKeyword ? true : known.isFree),
          frequency: known.frequency,
          polarity: known.polarity,
          symbolRate: known.symbolRate,
          quality: known.quality,
          logoColor: known.logoColor,
          logoText: known.logoText,
        ));
      } else {
        final sat = _extractSatellite(snippet) ?? _satelliteForChannel(rawName);
        final style = _styleForName(rawName);
        out.add(MatchChannel(
          name: rawName,
          satellite: sat.satellite,
          position: sat.position,
          isFree: encByKeyword ? false : (freeByKeyword ? true : _defaultFreeByName(rawName)),
          frequency: _extractFrequency(snippet),
          polarity: _extractPolarity(snippet),
          symbolRate: _extractSymbolRate(snippet),
          quality: 'HD',
          logoColor: style.$1,
          logoText: style.$2,
        ));
      }
    }
    return out;
  }

  static ({String satellite, String position})? _extractSatellite(String s) {
    final map = <(RegExp, ({String satellite, String position}))>[
      (RegExp(r'نايل\s*سات|Nilesat|7\.?0?\s*°?\s*W', caseSensitive: false), (satellite: 'Nilesat', position: '7.0° West')),
      (RegExp(r'عرب\s*سات|بدر|Badr|Arabsat|26\.?0?\s*°?\s*E', caseSensitive: false), (satellite: 'Badr', position: '26.0° East')),
      (RegExp(r'يوتلسات\s*16|Eutelsat\s*16|16\.?0?\s*°?\s*E', caseSensitive: false), (satellite: 'Eutelsat 16', position: '16.0° East')),
      (RegExp(r'أموس|اموس|Amos|4\.?0?\s*°?\s*W', caseSensitive: false), (satellite: 'Amos', position: '4.0° West')),
      (RegExp(r'بلغاري|BulgariaSat|Bulgaria|1\.9\s*°?\s*E', caseSensitive: false), (satellite: 'BulgariaSat', position: '1.9° East')),
      (RegExp(r'هوت\s*بيرد|Hotbird|13\.?0?\s*°?\s*E', caseSensitive: false), (satellite: 'Hotbird', position: '13.0° East')),
      (RegExp(r'Astra|أسترا|استرا|19\.2\s*°?\s*E', caseSensitive: false), (satellite: 'Astra', position: '19.2° East')),
      (RegExp(r'28\.2\s*°?\s*E', caseSensitive: false), (satellite: 'Astra', position: '28.2° East')),
      (RegExp(r'ياه\s*سات|Yahsat|52\.5\s*°?\s*E', caseSensitive: false), (satellite: 'Yahsat', position: '52.5° East')),
      (RegExp(r'Eutelsat\s*5|5\.0\s*°?\s*W', caseSensitive: false), (satellite: 'Eutelsat 5W', position: '5.0° West')),
      (RegExp(r'Eutelsat\s*36|36\.0\s*°?\s*E', caseSensitive: false), (satellite: 'Eutelsat 36', position: '36.0° East')),
    ];
    for (final item in map) {
      if (item.$1.hasMatch(s)) return item.$2;
    }
    return null;
  }

  static ({String satellite, String position}) _normalizeSat(String sat, String pos) {
    final combined = '$sat $pos'.toLowerCase();
    final extracted = _extractSatellite(combined);
    if (extracted != null) return extracted;
    return _satelliteForChannel(sat);
  }

  static String? _extractFrequency(String s) {
    final m = RegExp(r'\b(1[01]\d{3}|12\d{3})\b').firstMatch(s);
    return m?.group(1);
  }

  static String? _extractPolarity(String s) {
    if (RegExp(r'\bV\b|عمودي|رأسي', caseSensitive: false).hasMatch(s)) return 'V';
    if (RegExp(r'\bH\b|أفقي|افقي', caseSensitive: false).hasMatch(s)) return 'H';
    return null;
  }

  static String? _extractSymbolRate(String s) {
    final m = RegExp(r'\b(22000|27500|28500|29700|29950|30000)\b').firstMatch(s);
    return m?.group(1);
  }

  static MatchChannel? _findKnown(String name, [String satHint = '']) {
    final n = _normalize(name);
    final satN = _normalize(satHint);

    if (satN.isNotEmpty) {
      for (final c in _knownChannels) {
        final sameName = _normalize(c.name) == n || n.contains(_normalize(c.name)) || _normalize(c.name).contains(n);
        final sameSat = _normalize(c.satellite).contains(satN) || _normalize(c.position).contains(satN) || satN.contains(_normalize(c.satellite));
        if (sameName && sameSat) return c;
      }
    }

    for (final c in _knownChannels) {
      if (_normalize(c.name) == n) return c;
    }
    for (final c in _knownChannels) {
      if (n.contains(_normalize(c.name)) || _normalize(c.name).contains(n)) return c;
    }

    if (n.contains('【entity-bein¦canonical_name=beIN】') && n.contains('mena')) {
      final numMatch = RegExp(r'(\d+)').firstMatch(n)?.group(1);
      if (numMatch != null) {
        return _knownChannels.firstWhere(
          (c) => c.name.contains('MENa $numMatch') || c.name.contains('MENA $numMatch'),
          orElse: () => _knownChannels.first,
        );
      }
    }
    if (n.contains('bein') && n.contains('france')) {
      return _knownChannels.firstWhere((c) => c.name.contains('France'), orElse: () => _knownChannels.first);
    }
    if (n.contains('sky') && n.contains('premier')) {
      return _knownChannels.firstWhere((c) => c.name == 'Sky Sports Premier League', orElse: () => _knownChannels.first);
    }
    if (n.contains('sky') && n.contains('germany')) {
      return _knownChannels.firstWhere((c) => c.name == 'Sky Sport 7 Germany', orElse: () => _knownChannels.first);
    }
    if (n.contains('sky') && n.contains('austria')) {
      return _knownChannels.firstWhere((c) => c.name == 'Sky Sport 7 Austria', orElse: () => _knownChannels.first);
    }
    if (n.contains('supersport')) {
      return _knownChannels.firstWhere((c) => c.name.contains('SuperSport'), orElse: () => _knownChannels.first);
    }
    if (n.contains('arena')) {
      return _knownChannels.firstWhere((c) => c.name.contains('Arena Sport'), orElse: () => _knownChannels.first);
    }
    if (n.contains('max sport')) {
      return _knownChannels.firstWhere((c) => c.name.contains('Max Sport'), orElse: () => _knownChannels.first);
    }
    if (n.contains('diema')) {
      return _knownChannels.firstWhere((c) => c.name.contains('Diema Sport'), orElse: () => _knownChannels.first);
    }
    return null;
  }

  static ({String satellite, String position}) _satelliteForChannel(String name) {
    final n = name.toLowerCase();
    if (n.contains('mena') || n.contains('premium') || n.contains('english') || n.contains('xtra') || n.contains('ssc') || n.contains('ksa') || n.contains('al kass') || n.contains('irib')) {
      return (satellite: 'Badr', position: '26.0° East');
    }
    if (n.contains('dubai') || n.contains('ad sports') || n.contains('on time') || n.contains('ahly') || n.contains('mbc')) {
      return (satellite: 'Nilesat', position: '7.0° West');
    }
    if (n.contains('arena') || n.contains('sport klub')) {
      return (satellite: 'Eutelsat 16', position: '16.0° East');
    }
    if (n.contains('max sport') || n.contains('diema')) {
      return (satellite: 'BulgariaSat', position: '1.9° East');
    }
    if (n.contains('sport 1') || n.contains('sport 2')) {
      return (satellite: 'Amos', position: '4.0° West');
    }
    if (n.contains('nova sport') || n.contains('【entity-sky¦canonical_name=Sky Sports Football】 sport serie') || n.contains('【entity-sky¦canonical_name=Sky Sports Football】')) {
      if (n.contains('serie')) return (satellite: 'Hotbird', position: '13.0° East');
      if (n.contains('germany') || n.contains('austria') || n.contains('bundesliga')) {
        return (satellite: 'Astra', position: '19.2° East');
      }
      return (satellite: 'Astra', position: '28.2° East');
    }
    if (n.contains('canal+') || n.contains('movistar') || n.contains('dazn')) {
      return (satellite: 'Astra', position: '19.2° East');
    }
    if (n.contains('【entity-supersport¦canonical_name=SuperSport】')) return (satellite: 'Eutelsat 36', position: '36.0° East');
    if (n.contains('【entity-bein¦canonical_name=beIN】') && n.contains('france')) return (satellite: 'Eutelsat 5W', position: '5.0° West');
    if (n.contains('persiana')) return (satellite: 'Yahsat', position: '52.5° East');
    if (n.contains('【entity-espn¦canonical_name=ESPN】')) return (satellite: 'Intelsat', position: '22.0° West');
    if (n.contains('tnt')) return (satellite: 'Astra', position: '28.2° East');
    return (satellite: 'Nilesat', position: '7.0° West');
  }

  static bool _defaultFreeByName(String name) {
    final n = name.toLowerCase();
    const freeKeys = [
      'irib', 'persiana', 'dubai sports', 'ad sports 1', 'ksa sports 1',
      'al kass', 'on time sports 1', '【entity-al ahly¦canonical_name=Al Ahly TV】', '【entity-mbc action¦canonical_name=MBC Action】',
      'xtra 1', 'xtra 2', 'ssc 1', '【entity-rai sport¦canonical_name=rai sport】',
    ];
    return freeKeys.any((k) => n.contains(k));
  }

  static (Color, String) _styleForName(String name) {
    final n = name.toLowerCase();
    if (n.contains('【entity-bein¦canonical_name=beIN】')) return (const Color(0xFF5E35B1), '【entity-beIN¦canonical_name=beIN】');
    if (n.contains('【entity-sky¦canonical_name=Sky Sports Football】')) return (const Color(0xFF001E62), '【entity-SKY¦canonical_name=Sky Sports Football】');
    if (n.contains('canal+')) return (const Color(0xFF111111), 'C+');
    if (n.contains('dazn')) return (const Color(0xFF111111), 'DAZN');
    if (n.contains('ssc')) return (const Color(0xFF00695C), 'SSC');
    if (n.contains('dubai')) return (const Color(0xFF00897B), 'DUBAI');
    if (n.contains('ad sports')) return (const Color(0xFFD32F2F), 'AD');
    if (n.contains('ksa')) return (const Color(0xFF2E7D32), 'KSA');
    if (n.contains('al kass')) return (const Color(0xFF6A1B9A), 'KASS');
    if (n.contains('irib')) return (const Color(0xFF1565C0), 'IRIB');
    if (n.contains('persiana')) return (const Color(0xFF004D40), 'PERS');
    if (n.contains('arena')) return (const Color(0xFF283593), 'ARENA');
    if (n.contains('max sport')) return (const Color(0xFFAD1457), 'MAX');
    if (n.contains('diema')) return (const Color(0xFF00695C), 'DIEMA');
    if (n.contains('【entity-espn¦canonical_name=ESPN】')) return (const Color(0xFFD32F2F), '【entity-ESPN¦canonical_name=ESPN】');
    if (n.contains('tnt')) return (const Color(0xFF000000), 'TNT');
    if (n.contains('【entity-supersport¦canonical_name=SuperSport】')) return (const Color(0xFF0277BD), 'SS');
    if (n.contains('movistar')) return (const Color(0xFF00A8E8), 'M+');
    if (n.contains('nova')) return (const Color(0xFF00695C), 'NOVA');
    if (n.contains('sport klub')) return (const Color(0xFF37474F), 'SK');
    return (const Color(0xFF0B3D3A), 'TV');
  }

  static MatchChannel _buildFromRaw({
    required String name,
    required String satellite,
    required String position,
    required bool isFree,
    String? frequency,
    String? polarity,
    String? symbolRate,
    String? quality,
  }) {
    final style = _styleForName(name);
    return MatchChannel(
      name: name,
      satellite: satellite,
      position: position,
      isFree: isFree,
      frequency: frequency,
      polarity: polarity,
      symbolRate: symbolRate,
      quality: quality,
      logoColor: style.$1,
      logoText: style.$2,
    );
  }

  static List<MatchChannel> _smartFallbackByLeague(LiveMatch match) {
    return _sortByPriority(_dedupe(_leagueCoreChannels(match)));
  }

  static List<String> _aliasesForMatch(LiveMatch m) {
    final out = <String>[];
    for (final team in [m.homeTeam, m.awayTeam]) {
      final low = team.toLowerCase();
      out.add(low);
      for (final entry in _teamAliases.entries) {
        if (low.contains(entry.key) || entry.key.contains(low)) {
          out.addAll(entry.value);
          break;
        }
      }
      final first = low.split(' ').first;
      if (first.length >= 4) out.add(first);
    }
    return out.toSet().toList();
  }

  static bool _teamsMatch(String h, String a, LiveMatch m) {
    final aliases = _aliasesForMatch(m);
    bool ok(String t) => aliases.any((al) => t.contains(al) || al.contains(t));
    return ok(h) && ok(a);
  }

  static String _normalize(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9\u0600-\u06FF\s]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static String _normalizeAr(String s) => _normalize(s)
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي');

  static List<MatchChannel> _dedupe(List<MatchChannel> list) {
    final seen = <String>{};
    final out = <MatchChannel>[];
    for (final c in list) {
      final key = '${_normalize(c.name)}_${_normalize(c.position)}';
      if (seen.add(key)) out.add(c);
    }
    return out;
  }

  static Map<String, dynamic> _channelToJson(MatchChannel c) => {
    'name': c.name,
    'sat': c.satellite,
    'pos': c.position,
    'free': c.isFree,
    'freq': c.frequency,
    'pol': c.polarity,
    'sr': c.symbolRate,
    'q': c.quality,
    'lc': c.logoColor?.value,
    'lt': c.logoText,
  };

  static MatchChannel _channelFromJson(Map<String, dynamic> j) => MatchChannel(
    name: j['name'] ?? '',
    satellite: j['sat'] ?? 'Nilesat',
    position: j['pos'] ?? '7.0° West',
    isFree: j['free'] == true,
    frequency: j['freq'],
    polarity: j['pol'],
    symbolRate: j['sr'],
    quality: j['q'],
    logoColor: j['lc'] != null ? Color(j['lc'] as int) : null,
    logoText: j['lt'],
  );
}
