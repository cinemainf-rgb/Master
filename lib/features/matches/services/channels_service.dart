import 'package:flutter/material.dart';
import '../models/match_models.dart';

class _SatPkg {
  final String satellite;
  final String position;
  final String package;
  final List<String> channels;
  final bool isFree;
  final Color color;
  final String logoText;

  const _SatPkg(
    this.satellite,
    this.position,
    this.package,
    this.channels,
    this.isFree,
    this.color,
    this.logoText,
  );
}

class ChannelsService {
  static const _beIn = Color(0xFF5E35B1);
  static const _arena = Color(0xFF283593);
  static const _super = Color(0xFF0277BD);
  static const _klub = Color(0xFF37474F);
  static const _nova = Color(0xFF00695C);
  static const _sky = Color(0xFF001E62);
  static const _diema = Color(0xFFAD1457);
  static const _max = Color(0xFF880E4F);
  static const _sport1 = Color(0xFF1565C0);
  static const _canal = Color(0xFF111111);
  static const _dazn = Color(0xFF111111);

  // ========== القنوات الناقلة على كل الأقمار ==========

  static const List<_SatPkg> _eng = [
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA',
        ['beIN Sports MENA 1', 'beIN Sports MENA 2', 'beIN Premium 1', 'beIN English 1'], false, _beIn, 'beIN'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA',
        ['beIN Sports MENA 1', 'beIN Sports MENA 2', 'beIN Premium 1', 'beIN English 1'], false, _beIn, 'beIN'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Arena Sport',
        ['Arena Sport 1', 'Arena Sport 2', 'Arena Sport 3'], false, _arena, 'ARENA'),
    _SatPkg('Eutelsat 16', '16.0° East', 'SuperSport (DigitAlb)',
        ['SuperSport 1', 'SuperSport 2', 'SuperSport 3'], false, _super, 'SS'),
    _SatPkg('Hotbird', '13.0° East', 'Nova Sport',
        ['Nova Sport 1', 'Nova Sport 2'], false, _nova, 'NOVA'),
    _SatPkg('BulgariaSat', '1.9° East', 'Diema Sport',
        ['Diema Sport 1', 'Diema Sport 2'], false, _diema, 'DIEMA'),
    _SatPkg('Astra', '28.2° East', 'Sky Sports UK',
        ['Sky Sports Premier League', 'Sky Sports Main Event'], false, _sky, 'SKY'),
    _SatPkg('Eutelsat 5W', '5.0° West', 'beIN Sports France',
        ['beIN Sports 1', 'beIN Sports 2', 'beIN Sports 3'], false, _beIn, 'beIN'),
  ];

  static const List<_SatPkg> _esp = [
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA',
        ['beIN Sports MENA 1', 'beIN Sports MENA 2', 'beIN Premium 2'], false, _beIn, 'beIN'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA',
        ['beIN Sports MENA 1', 'beIN Sports MENA 2', 'beIN Premium 2'], false, _beIn, 'beIN'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Arena Sport',
        ['Arena Sport 1', 'Arena Sport 2'], false, _arena, 'ARENA'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Sport Klub',
        ['Sport Klub 1', 'Sport Klub 2'], false, _klub, 'SK'),
    _SatPkg('Hotbird', '13.0° East', 'Nova Sport',
        ['Nova Sport 1', 'Nova Sport 2'], false, _nova, 'NOVA'),
    _SatPkg('BulgariaSat', '1.9° East', 'Max Sport',
        ['Max Sport 1', 'Max Sport 2', 'Max Sport 3'], false, _max, 'MAX'),
  ];

  static const List<_SatPkg> _ita = [
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA',
        ['beIN Sports MENA 3', 'beIN Premium 3'], false, _beIn, 'beIN'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA',
        ['beIN Sports MENA 3', 'beIN Premium 3'], false, _beIn, 'beIN'),
    _SatPkg('Hotbird', '13.0° East', 'Sky Sport Italia',
        ['Sky Sport Serie A', 'Sky Sport Calcio'], false, _sky, 'SKY'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Arena Sport',
        ['Arena Sport 1', 'Arena Sport 2'], false, _arena, 'ARENA'),
    _SatPkg('Astra', '19.2° East', 'DAZN',
        ['DAZN 1', 'DAZN 2'], false, _dazn, 'DAZN'),
  ];

  static const List<_SatPkg> _ger = [
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA',
        ['beIN Sports MENA 4', 'beIN Premium 2'], false, _beIn, 'beIN'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA',
        ['beIN Sports MENA 4', 'beIN Premium 2'], false, _beIn, 'beIN'),
    _SatPkg('Astra', '19.2° East', 'Sky Sport Bundesliga',
        ['Sky Sport Bundesliga 1', 'Sky Sport Bundesliga 2'], false, _sky, 'SKY'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Sport Klub',
        ['Sport Klub 1', 'Sport Klub 2'], false, _klub, 'SK'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Arena Sport',
        ['Arena Sport 1', 'Arena Sport 2'], false, _arena, 'ARENA'),
  ];

  static const List<_SatPkg> _fra = [
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA',
        ['beIN Sports MENA 2', 'beIN Premium 1'], false, _beIn, 'beIN'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA',
        ['beIN Sports MENA 2', 'beIN Premium 1'], false, _beIn, 'beIN'),
    _SatPkg('Eutelsat 5W', '5.0° West', 'beIN Sports France',
        ['beIN Sports 1', 'beIN Sports 2', 'beIN Sports 3'], false, _beIn, 'beIN'),
    _SatPkg('Astra', '19.2° East', 'DAZN',
        ['DAZN 1', 'DAZN 2'], false, _dazn, 'DAZN'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Sport Klub',
        ['Sport Klub 1', 'Sport Klub 2'], false, _klub, 'SK'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Arena Sport',
        ['Arena Sport 1', 'Arena Sport 2'], false, _arena, 'ARENA'),
  ];

  static const List<_SatPkg> _ucl = [
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA',
        ['beIN Sports MENA 1', 'beIN Sports MENA 2', 'beIN Premium 1', 'beIN English 1'], false, _beIn, 'beIN'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA',
        ['beIN Sports MENA 1', 'beIN Sports MENA 2', 'beIN Premium 1', 'beIN English 1'], false, _beIn, 'beIN'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Arena Sport',
        ['Arena Sport 1', 'Arena Sport 2', 'Arena Sport 3'], false, _arena, 'ARENA'),
    _SatPkg('Eutelsat 16', '16.0° East', 'SuperSport (DigitAlb)',
        ['SuperSport 1', 'SuperSport 2', 'SuperSport 3'], false, _super, 'SS'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Sport Klub',
        ['Sport Klub 1', 'Sport Klub 2'], false, _klub, 'SK'),
    _SatPkg('Hotbird', '13.0° East', 'Nova Sport',
        ['Nova Sport 1', 'Nova Sport 2'], false, _nova, 'NOVA'),
    _SatPkg('Hotbird', '13.0° East', 'Sky Sport Italia',
        ['Sky Sport 252', 'Sky Sport Football'], false, _sky, 'SKY'),
    _SatPkg('Amos', '4.0° West', 'Sport 1/2 Hungary',
        ['Sport 1', 'Sport 2'], false, _sport1, 'SPORT'),
    _SatPkg('BulgariaSat', '1.9° East', 'Max Sport',
        ['Max Sport 1', 'Max Sport 2', 'Max Sport 3'], false, _max, 'MAX'),
    _SatPkg('Astra', '19.2° East', 'Canal+ Sport',
        ['Canal+ Sport', 'Canal+ Foot'], false, _canal, 'C+'),
  ];

  static const List<_SatPkg> _default = [
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA',
        ['beIN Sports MENA 1', 'beIN Sports MENA 2'], false, _beIn, 'beIN'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA',
        ['beIN Sports MENA 1', 'beIN Sports MENA 2'], false, _beIn, 'beIN'),
  ];

  static const Map<String, List<_SatPkg>> _map = {
    'eng.1': _eng,
    'eng.fa': _eng,
    'eng.league_cup': _eng,
    'esp.1': _esp,
    'esp.copa_del_rey': _esp,
    'ita.1': _ita,
    'ita.coppa_italia': _ita,
    'ger.1': _ger,
    'ger.dfb_pokal': _ger,
    'fra.1': _fra,
    'fra.coupe_de_france': _fra,
    'uefa.champions': _ucl,
    'uefa.europa': _ucl,
    'uefa.europa.conf': _ucl,
    'uefa.super_cup': _ucl,
  };

  /// بيرجع كل الأقمار والباقات والقنوات لكل بطولة
  static Future<List<MatchChannel>> fetchChannelsForMatch(LiveMatch match) async {
    final list = _map[match.leagueId] ?? _default;
    return list
        .map((s) => MatchChannel(
              name: s.package,
              satellite: s.satellite,
              position: s.position,
              isFree: s.isFree,
              channels: s.channels,
              logoColor: s.color,
              logoText: s.logoText,
            ))
        .toList();
  }
}
