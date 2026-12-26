class LeagueInfo {
  final String code;
  final String nameAr;
  final String group;
  const LeagueInfo(this.code, this.nameAr, this.group);
}

class ChannelInfo {
  final String name;
  final String sat;
  final String freq;
  final bool free;
  const ChannelInfo(this.name, this.sat, this.freq, this.free);
}

const kLeagues = <LeagueInfo>[
  LeagueInfo('eng.1', 'الدوري الإنجليزي', 'eng'),
  LeagueInfo('eng.2', 'تشامبيونشيب إنجلترا', 'eng'),
  LeagueInfo('eng.fa', 'كأس إنجلترا', 'eng'),
  LeagueInfo('eng.league_cup', 'كأس الرابطة الإنجليزية', 'eng'),
  LeagueInfo('esp.1', 'الدوري الإسباني', 'esp'),
  LeagueInfo('esp.copa_del_rey', 'كأس إسبانيا', 'esp'),
  LeagueInfo('ger.1', 'الدوري الألماني', 'ger'),
  LeagueInfo('ger.dfb_pokal', 'كأس ألمانيا', 'ger'),
  LeagueInfo('ita.1', 'الدوري الإيطالي', 'ita'),
  LeagueInfo('ita.coppa_italia', 'كأس إيطاليا', 'ita'),
  LeagueInfo('fra.1', 'الدوري الفرنسي', 'fra'),
  LeagueInfo('fra.coupe_de_france', 'كأس فرنسا', 'fra'),
  LeagueInfo('ned.1', 'الدوري الهولندي', 'eur'),
  LeagueInfo('por.1', 'الدوري البرتغالي', 'eur'),
  LeagueInfo('tur.1', 'الدوري التركي', 'tur'),
  LeagueInfo('uefa.champions', 'دوري أبطال أوروبا', 'ucl'),
  LeagueInfo('uefa.europa', 'الدوري الأوروبي', 'uel'),
  LeagueInfo('uefa.europa.conf', 'المؤتمر الأوروبي', 'uel'),
  LeagueInfo('uefa.super_cup', 'السوبر الأوروبي', 'ucl'),
  LeagueInfo('uefa.youth', 'دوري أبطال أوروبا للشباب', 'ucl'),
  LeagueInfo('egy.1', 'الدوري المصري', 'egy'),
  LeagueInfo('mar.1', 'الدوري المغربي', 'afr'),
  LeagueInfo('alg.1', 'الدوري الجزائري', 'afr'),
  LeagueInfo('tun.1', 'الدوري التونسي', 'afr'),
  LeagueInfo('caf.champions', 'أبطال أفريقيا', 'caf'),
  LeagueInfo('caf.confed', 'الكونفدرالية الأفريقية', 'caf'),
  LeagueInfo('caf.nations', 'أمم أفريقيا', 'caf'),
  LeagueInfo('ksa.1', 'الدوري السعودي', 'ksa'),
  LeagueInfo('bra.1', 'الدوري البرازيلي', 'bra'),
  LeagueInfo('arg.1', 'الدوري الأرجنتيني', 'arg'),
  LeagueInfo('conmebol.libertadores', 'ليبرتادوريس', 'amr'),
  LeagueInfo('conmebol.sudamericana', 'سودأمريكانا', 'amr'),
  LeagueInfo('afc.champions', 'أبطال آسيا', 'asia'),
  LeagueInfo('fifa.world', 'كأس العالم', 'world'),
  LeagueInfo('fifa.friendly', 'مباريات ودية دولية', 'world'),
  LeagueInfo('uefa.euro', 'أمم أوروبا', 'world'),
  LeagueInfo('uefa.nations', 'دوري الأمم الأوروبية', 'world'),
  LeagueInfo('conmebol.america', 'كوبا أمريكا', 'world'),
  LeagueInfo('fifa.world.u20', 'كأس العالم تحت 20', 'youth'),
  LeagueInfo('fifa.world.u17', 'كأس العالم تحت 17', 'youth'),
  LeagueInfo('uefa.u21', 'أمم أوروبا تحت 21', 'youth'),
];

// ===== قنوات مشتركة =====
const _persiana = [
  ChannelInfo('Persiana Sport 1', 'موناكو سات 52E', '10762 V 27500', true),
  ChannelInfo('Persiana Sports 2', 'موناكو سات 52E', '10804 H 27500', true),
  ChannelInfo('Persiana Sports 3', 'موناكو سات 52E', '11344 H 27500', true),
];
const _iran = [
  ChannelInfo('Varzish Sport (BISS وقت الماتش)', 'ياه سات 52.5E', '11785 H 27500', true),
  ChannelInfo('IRIB TV3 (BISS وقت الماتش)', 'إيراني 62E', '11555 V 30000', true),
];
const _azeri = [
  ChannelInfo('Idman TV (BISS وقت الماتش)', 'أذربيجان 46E', '11175 H 27500', true),
  ChannelInfo('CBC Sport (BISS وقت الماتش)', 'أذربيجان 46E', '11175 H 27500', true),
];
const _turk = [
  ChannelInfo('TRT 1 (BISS وقت الماتش)', 'ترك سات 42E', '11054 V 30000', true),
  ChannelInfo('TRT Spor (BISS وقت الماتش)', 'ترك سات 42E', '11054 V 30000', true),
  ChannelInfo('A Spor', 'ترك سات 42E', '12054 H 27500', true),
];
const _bein = [
  ChannelInfo('【entity-beIN SPORTS¦canonical_name=beIN】', 'يوتلسات 7W', '12245 V 27500', false),
  ChannelInfo('【entity-beIN SPORTS¦canonical_name=beIN】 1-3', 'سهيل سات 26E', '10810 H 27500', false),
  ChannelInfo('【entity-beIN SPORTS¦canonical_name=beIN】 4-6', 'سهيل سات 26E', '11390 V 27500', false),
];
const _europePay = [
  ChannelInfo('SuperSport Albania', 'يوتلسات 16E', '10845 H 30000', false),
  ChannelInfo('Arena Sport', 'يوتلسات 16E', '11678 V 30000', false),
  ChannelInfo('【entity-Canal+ Sport¦canonical_name=Canal+ Sport】 بولندا', 'هوت بيرد 13E', '11278 V 27500', false),
];

const kChannels = <String, List<ChannelInfo>>{
  'eng': [
    ..._persiana, ..._iran, ..._azeri, ..._bein, ..._europePay,
    ChannelInfo('Sky Sports Main Event', 'أسترا 28.2E', '12012 V 27500', false),
    ChannelInfo('TNT Sports', 'أسترا 28.2E', '11582 H 23000', false),
  ],
  'esp': [
    ..._persiana, ..._iran, ..._bein, ..._europePay,
    ChannelInfo('Movistar / DAZN إسبانيا', 'أسترا 19.2E', '10729 V 22000', false),
  ],
  'ger': [
    ..._persiana, ..._iran, ..._bein, ..._europePay,
    ChannelInfo('【entity-MBC Action¦canonical_name=MBC Action】', 'بدر 26E', '11270 V 27500', true),
    ChannelInfo('Sky Sport Bundesliga', 'أسترا 19.2E', '11914 H 27500', false),
  ],
  'ita': [..._persiana, ..._iran, ..._bein, ..._europePay],
  'fra': [
    ..._persiana, ..._iran, ..._bein, ..._europePay,
    ChannelInfo('【entity-beIN Sports¦canonical_name=beIN】 فرنسا', 'أسترا 19.2E', '12168 V 29700', false),
  ],
  'eur': [..._persiana, ..._bein, ..._europePay],
  'tur': [
    ..._turk, ..._persiana,
    ChannelInfo('【entity-beIN SPORTS¦canonical_name=beIN】 تركيا', 'ترك سات 42E', '11676 V 24444', false),
  ],
  'ucl': [
    ..._turk, ..._azeri, ..._persiana, ..._iran, ..._bein, ..._europePay,
    ChannelInfo('TNT Sports', 'أسترا 28.2E', '11582 H 23000', false),
  ],
  'uel': [..._turk, ..._azeri, ..._persiana, ..._iran, ..._bein, ..._europePay],
  'egy': [
    ChannelInfo('【entity-ON Sport¦canonical_name=ON Sport】 HD / Max / Plus', 'نايل سات 7W', '11977 V 27500', true),
    ChannelInfo('【entity-ON Sport¦canonical_name=ON Sport】', 'نايل سات 7W', '12015 V 27500', true),
  ],
  'afr': [
    ChannelInfo('Arryadia المغربية', 'نايل سات 7W', '11476 V 27500', true),
    ChannelInfo('Al Kass', 'نايل سات 7W', '11919 H 27500', true),
    ..._bein,
  ],
  'caf': [
    ..._bein,
    ChannelInfo('ON Sport HD', 'نايل سات 7W', '11977 V 27500', true),
    ChannelInfo('Arryadia المغربية', 'نايل سات 7W', '11476 V 27500', true),
  ],
  'ksa': [
    ChannelInfo('ثمانية 1-3', 'بدر 26E', '11919 H 27500', true),
    ChannelInfo('KSA Sports', 'نايل سات 7W', '12149 H 27500', true),
  ],
  'bra': [..._persiana, ..._bein, ..._europePay],
  'arg': [..._persiana, ..._bein, ..._europePay],
  'amr': [..._persiana, ..._bein, ..._europePay],
  'asia': [
    ..._bein,
    ChannelInfo('Al Kass', 'نايل سات 7W', '11919 H 27500', true),
    ChannelInfo('KSA Sports', 'نايل سات 7W', '12149 H 27500', true),
  ],
  'world': [
    ..._turk, ..._azeri, ..._persiana, ..._iran, ..._bein,
    ChannelInfo('ON Sport HD', 'نايل سات 7W', '11977 V 27500', true),
    ChannelInfo('Arryadia المغربية', 'نايل سات 7W', '11476 V 27500', true),
  ],
  'youth': [..._turk, ..._persiana, ..._bein],
};

List<ChannelInfo> channelsFor(String group) =>
    kChannels[group] ?? [..._persiana, ..._bein, ..._europePay];
