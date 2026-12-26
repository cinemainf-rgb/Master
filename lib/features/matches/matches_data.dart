class LeagueInfo {
  final String code;
  final String nameAr;
  final String group;
  const LeagueInfo(this.code, this.nameAr, this.group);
}

class ChannelInfo {
  final String name;
  final String sat;
  final bool free;
  const ChannelInfo(this.name, this.sat, this.free);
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

// ===== مفتوحة =====
const _free = [
  ChannelInfo('Persiana Sport 1', 'موناكو سات 52E', true),
  ChannelInfo('Persiana Sports 2', 'موناكو سات 52E', true),
  ChannelInfo('Persiana Sports 3', 'موناكو سات 52E', true),
  ChannelInfo('Persiana Sports 4', 'موناكو سات 52E', true),
  ChannelInfo('GEM Sport 1', 'موناكو سات 52E', true),
  ChannelInfo('Varzish Sport (BISS وقت الماتش)', 'ياه سات 52.5E', true),
  ChannelInfo('Football HD (BISS وقت الماتش)', 'ياه سات 52.5E', true),
  ChannelInfo('IRIB TV3 (BISS وقت الماتش)', 'إيراني 62E', true),
  ChannelInfo('IRIB Varzesh (BISS وقت الماتش)', 'إيراني 62E', true),
  ChannelInfo('Idman TV (BISS وقت الماتش)', 'أذربيجان 46E', true),
  ChannelInfo('CBC Sport (BISS وقت الماتش)', 'أذربيجان 46E', true),
  ChannelInfo('Ictimai TV (BISS وقت الماتش)', 'أذربيجان 46E', true),
];
const _turkFree = [
  ChannelInfo('TRT 1 (BISS وقت الماتش)', 'ترك سات 42E', true),
  ChannelInfo('TRT Spor (BISS وقت الماتش)', 'ترك سات 42E', true),
  ChannelInfo('A Spor', 'ترك سات 42E', true),
  ChannelInfo('ATV تركيا', 'ترك سات 42E', true),
];

// ===== مشفرة =====
const _bein = [
  ChannelInfo(' 【entity-beIN SPORTS¦canonical_name=beIN SPORTS】', 'يوتلسات 7W', false),
  ChannelInfo(' 【entity-beIN SPORTS¦canonical_name=beIN SPORTS】', 'سهيل سات 26E', false),
];
const _europePay = [
  ChannelInfo('SuperSport Albania', 'يوتلسات 16E', false),
  ChannelInfo('Arena Sport', 'يوتلسات 16E', false),
  ChannelInfo('Tring Sport', 'يوتلسات 16E', false),
  ChannelInfo(' Canal+ Sport بولندا', 'هوت بيرد 13E', false),
  ChannelInfo('Eleven Sports بولندا', 'هوت بيرد 13E', false),
  ChannelInfo('Polsat Sport', 'هوت بيرد 13E', false),
  ChannelInfo('Nova Sport اليونان', 'هيلاس سات 39E', false),
  ChannelInfo('Diema Sport بلغاريا', 'هيلاس سات 39E', false),
  ChannelInfo('Digi Sport رومانيا', 'ثور 0.8W', false),
  ChannelInfo('Prima Sport رومانيا', 'ثور 0.8W', false),
  ChannelInfo('Sport 1 إسرائيل', 'أموس 4W', false),
  ChannelInfo('Sport 2 إسرائيل', 'أموس 4W', false),
  ChannelInfo('Ziggo Sport هولندا', 'أسترا 23.5E', false),
  ChannelInfo('Sport TV البرتغال', 'هيسباسات 30W', false),
];

const kChannels = <String, List<ChannelInfo>>{
  'eng': [
    ..._free, ..._bein, ..._europePay,
    ChannelInfo('Sky Sports Main Event', 'أسترا 28.2E', false),
    ChannelInfo('Sky Sports Premier League', 'أسترا 28.2E', false),
    ChannelInfo('【entity-TNT Sports¦canonical_name=TNT Sports】', 'أسترا 28.2E', false),
    ChannelInfo('Premier Sports', 'أسترا 28.2E', false),
  ],
  'esp': [
    ..._free, ..._bein, ..._europePay,
    ChannelInfo('Movistar LaLiga', 'أسترا 19.2E', false),
    ChannelInfo('DAZN إسبانيا', 'أسترا 19.2E', false),
  ],
  'ger': [
    ..._free, ..._bein, ..._europePay,
    ChannelInfo(' MBC Action', 'بدر 26E', true),
    ChannelInfo('SAT.1', 'أسترا 19.2E', true),
    ChannelInfo('ZDF', 'أسترا 19.2E', true),
    ChannelInfo('Sky Sport Bundesliga', 'أسترا 19.2E', false),
    ChannelInfo('DAZN ألمانيا', 'أسترا 19.2E', false),
  ],
  'ita': [
    ..._free, ..._bein, ..._europePay,
    ChannelInfo('DAZN إيطاليا', 'هوت بيرد 13E', false),
    ChannelInfo('Sky Sport إيطاليا', 'هوت بيرد 13E', false),
    ChannelInfo('Rai 1', 'هوت بيرد 13E', true),
  ],
  'fra': [
    ..._free, ..._bein, ..._europePay,
    ChannelInfo(' 【entity-beIN Sports¦canonical_name=beIN SPORTS】 فرنسا', 'أسترا 19.2E', false),
    ChannelInfo(' Canal+ فرنسا', 'أسترا 19.2E', false),
  ],
  'eur': [..._free, ..._bein, ..._europePay],
  'tur': [
    ..._turkFree, ..._free,
    ChannelInfo(' 【entity-beIN SPORTS¦canonical_name=beIN SPORTS】 تركيا', 'ترك سات 42E', false),
    ChannelInfo('【entity-S Sport¦canonical_name=S Sport】 تركيا', 'ترك سات 42E', false),
    ChannelInfo('Tivibu Spor', 'ترك سات 42E', false),
  ],
  'ucl': [
    ..._turkFree, ..._free, ..._bein, ..._europePay,
    ChannelInfo('【entity-TNT Sports¦canonical_name=TNT Sports】', 'أسترا 28.2E', false),
    ChannelInfo('【entity-Amazon Prime¦canonical_name=Amazon Prime】 / Paramount+', 'أسترا 19.2E', false),
    ChannelInfo('【entity-TVP Sport¦canonical_name=TVP Sport】 بولندا', 'هوت بيرد 13E', true),
  ],
  'uel': [
    ..._turkFree, ..._free, ..._bein, ..._europePay,
    ChannelInfo('【entity-TNT Sports¦canonical_name=TNT Sports】', 'أسترا 28.2E', false),
  ],
  'egy': [
    ChannelInfo(' ON Sport HD', 'نايل سات 7W', true),
    ChannelInfo(' ON Sport Max', 'نايل سات 7W', true),
    ChannelInfo(' ON Sport Plus', 'نايل سات 7W', true),
    ChannelInfo('Nile Sport', 'نايل سات 7W', true),
  ],
  'afr': [
    ChannelInfo('【entity-Arryadia¦canonical_name=Arryadia】 المغربية', 'نايل سات 7W', true),
    ChannelInfo('【entity-Arryadia¦canonical_name=Arryadia】', 'بدر 26E', true),
    ChannelInfo('ENTV الجزائرية (BISS وقت الماتش)', 'نايل سات 7W', true),
    ChannelInfo('Al Kass', 'نايل سات 7W', true),
    ChannelInfo('Al Kass', 'سهيل سات 26E', true),
    ..._bein,
  ],
  'caf': [
    ..._bein,
    ChannelInfo(' ON Sport HD', 'نايل سات 7W', true),
    ChannelInfo('【entity-Arryadia¦canonical_name=Arryadia】 المغربية', 'نايل سات 7W', true),
    ChannelInfo('ENTV الجزائرية (BISS وقت الماتش)', 'نايل سات 7W', true),
  ],
  'ksa': [
    ChannelInfo('ثمانية 1', 'بدر 26E', true),
    ChannelInfo('ثمانية 2', 'بدر 26E', true),
    ChannelInfo('ثمانية 3', 'بدر 26E', true),
    ChannelInfo('KSA Sports', 'نايل سات 7W', true),
    ChannelInfo('KSA Sports', 'بدر 26E', true),
  ],
  'bra': [..._free, ..._bein, ..._europePay],
  'arg': [..._free, ..._bein, ..._europePay],
  'amr': [..._free, ..._bein, ..._europePay],
  'asia': [
    ..._bein,
    ChannelInfo('Al Kass', 'نايل سات 7W', true),
    ChannelInfo('Al Kass', 'سهيل سات 26E', true),
    ChannelInfo('KSA Sports', 'نايل سات 7W', true),
    ChannelInfo('Dubai Sports', 'نايل سات 7W', true),
    ChannelInfo('Abu Dhabi Sports', 'نايل سات 7W', true),
    ChannelInfo('Sharjah Sport', 'نايل سات 7W', true),
  ],
  'world': [
    ..._turkFree, ..._free, ..._bein,
    ChannelInfo(' ON Sport HD', 'نايل سات 7W', true),
    ChannelInfo('【entity-Arryadia¦canonical_name=Arryadia】 المغربية', 'نايل سات 7W', true),
    ChannelInfo('Al Kass', 'نايل سات 7W', true),
    ChannelInfo('ZDF', 'أسترا 19.2E', true),
    ChannelInfo('Das Erste', 'أسترا 19.2E', true),
    ChannelInfo('Rai 1', 'هوت بيرد 13E', true),
    ChannelInfo('【entity-TVP Sport¦canonical_name=TVP Sport】 بولندا', 'هوت بيرد 13E', true),
  ],
  'youth': [..._turkFree, ..._free, ..._bein],
};

List<ChannelInfo> channelsFor(String group) =>
    kChannels[group] ?? [..._free, ..._bein, ..._europePay];
