class TvChannel {
  final String name;
  final String satellite;
  final String frequency;
  final bool isFree;

  const TvChannel({
    required this.name,
    required this.satellite,
    required this.frequency,
    required this.isFree,
  });
}

class LeagueInfo {
  final String id;
  final String nameAr;
  final List<TvChannel> channels;

  const LeagueInfo({
    required this.id,
    required this.nameAr,
    required this.channels,
  });
}

class MatchesData {
  static const List<TvChannel> _premierChannels = [
    TvChannel(name: 'Idman TV', satellite: '46E', frequency: '11175 H 30000', isFree: true),
    TvChannel(name: 'Persiana Sport', satellite: '52E', frequency: '10762 V 27500', isFree: true),
    TvChannel(name: 'IRIB Varzesh', satellite: '62E', frequency: '11555 V 30000', isFree: true),
    TvChannel(name: 'beIN Sports 1', satellite: 'Nilesat', frequency: '11013 H 27500', isFree: false),
  ];

  static const List<TvChannel> _beINChannels = [
    TvChannel(name: 'beIN Sports 1', satellite: 'Nilesat', frequency: '11013 H 27500', isFree: false),
    TvChannel(name: 'beIN Sports 2', satellite: 'Nilesat', frequency: '11054 H 27500', isFree: false),
  ];

  static const List<LeagueInfo> leagues = [
    LeagueInfo(id: 'eng.1', nameAr: 'الدوري الإنجليزي', channels: _premierChannels),
    LeagueInfo(id: 'esp.1', nameAr: 'الدوري الإسباني', channels: _beINChannels),
    LeagueInfo(id: 'ita.1', nameAr: 'الدوري الإيطالي', channels: _beINChannels),
    LeagueInfo(id: 'ger.1', nameAr: 'الدوري الألماني', channels: _beINChannels),
    LeagueInfo(id: 'fra.1', nameAr: 'الدوري الفرنساوي', channels: _beINChannels),
    LeagueInfo(id: 'uefa.champions', nameAr: 'أبطال أوروبا', channels: _beINChannels),
    LeagueInfo(id: 'egy.1', nameAr: 'الدوري المصري', channels: [
      TvChannel(name: 'ON Sport 1', satellite: 'Nilesat', frequency: '11861 V 27500', isFree: true),
      TvChannel(name: 'ON Sport 2', satellite: 'Nilesat', frequency: '10853 H 27500', isFree: true),
    ]),
  ];
}
