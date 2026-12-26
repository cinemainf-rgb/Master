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
  // إنجلترا
  LeagueInfo('eng.1', 'الدوري الإنجليزي', 'eng'),
  LeagueInfo('eng.2', 'تشامبيونشيب إنجلترا', 'eng'),
  LeagueInfo('eng.fa', 'كأس إنجلترا', 'eng'),
  LeagueInfo('eng.league_cup', 'كأس الرابطة الإنجليزية', 'eng'),

  // الدوريات الكبيرة وكؤوسها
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

  // بطولات أوروبا
  LeagueInfo('【entity-uefa¦canonical_name=UEFA】.champions', 'دوري أبطال أوروبا', 'ucl'),
  LeagueInfo('【entity-uefa¦canonical_name=UEFA】.europa', 'الدوري الأوروبي', 'uel'),
  LeagueInfo('【entity-uefa¦canonical_name=UEFA】.europa.conf', 'المؤتمر الأوروبي', 'uel'),
  LeagueInfo('【entity-uefa¦canonical_name=UEFA】.super_cup', 'السوبر الأوروبي', 'ucl'),
  LeagueInfo('【entity-uefa¦canonical_name=UEFA】.youth', 'دوري أبطال أوروبا للشباب', 'ucl'),

  // مصر وأفريقيا والسعودي
  LeagueInfo('egy.1', 'الدوري المصري', 'egy'),
  LeagueInfo('mar.1', 'الدوري المغربي', 'afr'),
  LeagueInfo('alg.1', 'الدوري الجزائري', 'afr'),
  LeagueInfo('tun.1', 'الدوري التونسي', 'afr'),
  LeagueInfo('caf.champions', 'أبطال أفريقيا', 'caf'),
  LeagueInfo('caf.confed', 'الكونفدرالية الأفريقية', 'caf'),
  LeagueInfo('caf.nations', 'أمم أفريقيا', 'caf'),
  LeagueInfo('ksa.1', 'الدوري السعودي', 'ksa'),

  // أمريكا الجنوبية
  LeagueInfo('bra.1', 'الدوري البرازيلي', 'bra'),
  LeagueInfo('arg.1', 'الدوري الأرجنتيني', 'arg'),
  LeagueInfo('【entity-conmebol¦canonical_name=CONMEBOL】.libertadores', 'ليبرتادوريس', 'amr'),
  LeagueInfo('【entity-conmebol¦canonical_name=CONMEBOL】.sudamericana', 'سودأمريكانا', 'amr'),

  // آسيا
  LeagueInfo('afc.champions', 'أبطال آسيا', 'asia'),

  // منتخبات
  LeagueInfo('【entity-fifa¦canonical_name=FIFA】.world', 'كأس العالم', 'world'),
  LeagueInfo('【entity-fifa¦canonical_name=FIFA】.friendly', 'مباريات ودية دولية', 'world'),
  LeagueInfo('【entity-uefa¦canonical_name=UEFA】.euro', 'أمم أوروبا', 'world'),
  LeagueInfo('【entity-uefa¦canonical_name=UEFA】.nations', 'دوري الأمم الأوروبية', 'world'),
  LeagueInfo('【entity-conmebol¦canonical_name=CONMEBOL】.america', 'كوبا أمريكا', 'world'),

  // ناشئين
  LeagueInfo('【entity-fifa¦canonical_name=FIFA】.world.u20', 'كأس العالم تحت 20', 'youth'),
  LeagueInfo('【entity-fifa¦canonical_name=FIFA】.world.u17', 'كأس العالم تحت 17', 'youth'),
  LeagueInfo('【entity-uefa¦canonical_name=UEFA】.u21', 'أمم أوروبا تحت 21', 'youth'),
];

const _persiana = [
  ChannelInfo('Persiana Sport', '52E', '10762 V 27500', true),
  ChannelInfo('Persiana Sports 2', '52E', '10804 H 27500', true),
  ChannelInfo('Persiana Sports 3', '52E', '11344 H 27500', true),
  ChannelInfo('GEM Sport 1', '52E', '12034 V 27500', true),
];
const _bein = [
  ChannelInfo(' 【entity-beIN SPORTS¦canonical_name=beIN SPORTS】', 'نايل سات 7W', '11013 H 27500', false),
  ChannelInfo(' 【entity-beIN SPORTS¦canonical_name=beIN SPORTS】', 'سهيل سات 26E', '11547 V 27500', false),
];

const kChannels = <String, List<ChannelInfo>>{
  'eng': [
    ..._persiana,
    ChannelInfo('Idman TV', '46E', '11175 H 30000', true),
    ChannelInfo('CBC Sport', '46E', '11175 H 30000', true),
    ChannelInfo('IRIB TV3', '62E', '11555 V 30000', true),
    ..._bein,
  ],
  'esp': [..._persiana, ChannelInfo('IRIB TV3', '62E', '11555 V 30000', true), ..._bein],
  'ita': [..._persiana, ..._bein],
  'ger': [
    ..._persiana,
    ChannelInfo(' MBC Action', 'نايل سات 7W', '11559 V 27500', true),
    ChannelInfo(' SAT.1', '19.2E', '12545 H 22000', true),
    ..._bein,
  ],
  'fra': [..._persiana, ..._bein],
  'ucl': [
    ChannelInfo(' TRT 1', '42E', '11794 V 30000', true),
    ChannelInfo(' TRT Spor', '42E', '11794 V 30000', true),
    ChannelInfo('Ictimai TV', '46E', '11175 H 30000', true),
    ChannelInfo('CBC Sport', '46E', '11175 H 30000', true),
    ..._persiana,
    ..._bein,
  ],
  'uel': [
    ChannelInfo(' TRT 1', '42E', '11794 V 30000', true),
    ChannelInfo(' TRT Spor', '42E', '11794 V 30000', true),
    ChannelInfo('Ictimai TV', '46E', '11175 H 30000', true),
    ..._persiana,
    ..._bein,
  ],
  'tur': [
    ChannelInfo(' TRT Spor', '42E', '11794 V 30000', true),
    ChannelInfo(' A Spor', '42E', '12054 H 27500', true),
    ChannelInfo(' 【entity-beIN SPORTS¦canonical_name=beIN SPORTS】 TR', '42E', '11676 V 24444', false),
  ],
  'egy': [
    ChannelInfo(' ON Sport', 'نايل سات 7W', '11861 V 27500', true),
    ChannelInfo(' ON Sport Max', 'نايل سات 7W', '11861 V 27500', true),
  ],
  'ksa': [
    ChannelInfo('SSC', 'نايل سات 7W', '12523 H 27500', false),
    ChannelInfo('SSC', 'عرب سات 26E', '12418 H 27500', false),
  ],
  'caf': [..._bein, ChannelInfo(' ON Sport', 'نايل سات 7W', '11861 V 27500', true)],
  'world': [
    ChannelInfo(' TRT 1', '42E', '11794 V 30000', true),
    ChannelInfo('Ictimai TV', '46E', '11175 H 30000', true),
    ChannelInfo('IRIB TV3', '62E', '11555 V 30000', true),
    ..._bein,
  ],
};

List<ChannelInfo> channelsFor(String group) =>
    kChannels[group] ?? [..._persiana, ..._bein];
