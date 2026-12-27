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

  const _SatPkg(this.satellite, this.position, this.package, this.channels, this.isFree, this.color, this.logoText);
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
  static const _movistar = Color(0xFF00A8E8);
  static const _viaplay = Color(0xFF6A1B9A);
  static const _ssc = Color(0xFF00695C);
  static const _onTime = Color(0xFFC62828);
  static const _trt = Color(0xFF00897B);
  static const _arryadia = Color(0xFF2E7D32);
  static const _watania = Color(0xFFD32F2F);
  static const _epTV = Color(0xFF00695C);
  static const _sportTv = Color(0xFF00838F);
  static const _espn = Color(0xFFD32F2F);
  static const _foxtel = Color(0xFF5E35B1);
  static const _persiana = Color(0xFF004D40);

  // ===== مجموعات الأقمار والباقات =====

  static const List<_SatPkg> _eng = [
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA', ['beIN Sports MENA 1', 'beIN Sports MENA 2', 'beIN Premium 1', 'beIN English 1'], false, _beIn, 'beIN'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA', ['beIN Sports MENA 1', 'beIN Sports MENA 2', 'beIN Premium 1', 'beIN English 1'], false, _beIn, 'beIN'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Arena Sport', ['Arena Sport 1', 'Arena Sport 2', 'Arena Sport 3'], false, _arena, 'ARENA'),
    _SatPkg('Eutelsat 16', '16.0° East', 'SuperSport (DigitAlb)', ['SuperSport 1', 'SuperSport 2', 'SuperSport 3'], false, _super, 'SS'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Sport Klub', ['Sport Klub 1', 'Sport Klub 2'], false, _klub, 'SK'),
    _SatPkg('Hotbird', '13.0° East', 'Nova Sport', ['Nova Sport 1', 'Nova Sport 2'], false, _nova, 'NOVA'),
    _SatPkg('Amos', '4.0° West', 'Sport 1/2 Hungary', ['Sport 1', 'Sport 2'], false, _sport1, 'SPORT'),
    _SatPkg('BulgariaSat', '1.9° East', 'Diema Sport', ['Diema Sport 1', 'Diema Sport 2'], false, _diema, 'DIEMA'),
    _SatPkg('Astra', '28.2° East', 'Sky Sports UK', ['Sky Sports Premier League', 'Sky Sports Main Event', 'Sky Sports Football'], false, _sky, 'SKY'),
    _SatPkg('Eutelsat 5W', '5.0° West', 'beIN Sports France', ['beIN Sports 1', 'beIN Sports 2', 'beIN Sports 3'], false, _beIn, 'beIN'),
    _SatPkg('Intelsat 20', '68.5° East', 'SuperSport Africa (DStv)', ['SuperSport Premier League', 'SuperSport Football'], false, _super, 'SS'),
  ];

  static const List<_SatPkg> _engCups = [
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA', ['beIN Sports MENA 1', 'beIN Sports MENA 2'], false, _beIn, 'beIN'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA', ['beIN Sports MENA 1', 'beIN Sports MENA 2'], false, _beIn, 'beIN'),
    _SatPkg('Astra', '28.2° East', 'Sky Sports UK', ['Sky Sports Football', 'Sky Sports Main Event'], false, _sky, 'SKY'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Arena Sport', ['Arena Sport 1', 'Arena Sport 2'], false, _arena, 'ARENA'),
    _SatPkg('Hotbird', '13.0° East', 'Nova Sport', ['Nova Sport 1', 'Nova Sport 2'], false, _nova, 'NOVA'),
    _SatPkg('BulgariaSat', '1.9° East', 'Diema Sport', ['Diema Sport 1', 'Diema Sport 2'], false, _diema, 'DIEMA'),
  ];

  static const List<_SatPkg> _esp = [
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA', ['beIN Sports MENA 1', 'beIN Sports MENA 2', 'beIN Premium 2'], false, _beIn, 'beIN'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA', ['beIN Sports MENA 1', 'beIN Sports MENA 2', 'beIN Premium 2'], false, _beIn, 'beIN'),
    _SatPkg('Astra', '19.2° East', 'Movistar+', ['Movistar+ LaLiga', 'Movistar+ Deportes'], false, _movistar, 'M+'),
    _SatPkg('Astra', '19.2° East', 'DAZN España', ['DAZN 1 España', 'DAZN 2 España'], false, _dazn, 'DAZN'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Arena Sport', ['Arena Sport 1', 'Arena Sport 2'], false, _arena, 'ARENA'),
    _SatPkg('Eutelsat 16', '16.0° East', 'SuperSport (DigitAlb)', ['SuperSport 1', 'SuperSport 2'], false, _super, 'SS'),
    _SatPkg('Hotbird', '13.0° East', 'Nova Sport', ['Nova Sport 1', 'Nova Sport 2'], false, _nova, 'NOVA'),
    _SatPkg('BulgariaSat', '1.9° East', 'Max Sport', ['Max Sport 1', 'Max Sport 2'], false, _max, 'MAX'),
    _SatPkg('Intelsat 20', '68.5° East', 'SuperSport Africa (DStv)', ['SuperSport LaLiga', 'SuperSport Football'], false, _super, 'SS'),
  ];

  static const List<_SatPkg> _ita = [
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA', ['beIN Sports MENA 3', 'beIN Premium 3'], false, _beIn, 'beIN'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA', ['beIN Sports MENA 3', 'beIN Premium 3'], false, _beIn, 'beIN'),
    _SatPkg('Hotbird', '13.0° East', 'Sky Sport Italia', ['Sky Sport Serie A', 'Sky Sport Calcio'], false, _sky, 'SKY'),
    _SatPkg('Astra', '19.2° East', 'DAZN Italia', ['DAZN 1', 'DAZN 2'], false, _dazn, 'DAZN'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Arena Sport', ['Arena Sport 1', 'Arena Sport 2'], false, _arena, 'ARENA'),
    _SatPkg('Hotbird', '13.0° East', 'Nova Sport', ['Nova Sport 1', 'Nova Sport 2'], false, _nova, 'NOVA'),
    _SatPkg('BulgariaSat', '1.9° East', 'Max Sport', ['Max Sport 1', 'Max Sport 2'], false, _max, 'MAX'),
    _SatPkg('Intelsat 20', '68.5° East', 'SuperSport Africa (DStv)', ['SuperSport Serie A', 'SuperSport Football'], false, _super, 'SS'),
  ];

  static const List<_SatPkg> _ger = [
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA', ['beIN Sports MENA 4', 'beIN Premium 2'], false, _beIn, 'beIN'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA', ['beIN Sports MENA 4', 'beIN Premium 2'], false, _beIn, 'beIN'),
    _SatPkg('Astra', '19.2° East', 'Sky Deutschland', ['Sky Sport Bundesliga 1', 'Sky Sport Bundesliga 2'], false, _sky, 'SKY'),
    _SatPkg('Astra', '19.2° East', 'DAZN Deutschland', ['DAZN 1', 'DAZN 2'], false, _dazn, 'DAZN'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Sport Klub', ['Sport Klub 1', 'Sport Klub 2'], false, _klub, 'SK'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Arena Sport', ['Arena Sport 1', 'Arena Sport 2'], false, _arena, 'ARENA'),
    _SatPkg('Hotbird', '13.0° East', 'Nova Sport', ['Nova Sport 1', 'Nova Sport 2'], false, _nova, 'NOVA'),
    _SatPkg('BulgariaSat', '1.9° East', 'Max Sport', ['Max Sport 1', 'Max Sport 2'], false, _max, 'MAX'),
    _SatPkg('Intelsat 20', '68.5° East', 'SuperSport Africa (DStv)', ['SuperSport Bundesliga'], false, _super, 'SS'),
  ];

  static const List<_SatPkg> _fra = [
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA', ['beIN Sports MENA 2', 'beIN Premium 1'], false, _beIn, 'beIN'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA', ['beIN Sports MENA 2', 'beIN Premium 1'], false, _beIn, 'beIN'),
    _SatPkg('Eutelsat 5W', '5.0° West', 'beIN Sports France', ['beIN Sports 1', 'beIN Sports 2', 'beIN Sports 3'], false, _beIn, 'beIN'),
    _SatPkg('Astra', '19.2° East', 'Canal+', ['Canal+ Sport', 'Canal+ Foot', 'Canal+ Live 4'], false, _canal, 'C+'),
    _SatPkg('Astra', '19.2° East', 'DAZN France', ['DAZN 1', 'DAZN 2'], false, _dazn, 'DAZN'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Sport Klub', ['Sport Klub 1', 'Sport Klub 2'], false, _klub, 'SK'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Arena Sport', ['Arena Sport 1', 'Arena Sport 2'], false, _arena, 'ARENA'),
    _SatPkg('Intelsat 20', '68.5° East', 'SuperSport Africa (DStv)', ['SuperSport Ligue 1'], false, _super, 'SS'),
  ];

  static const List<_SatPkg> _ned = [
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA', ['beIN Sports MENA 2', 'beIN Premium 1'], false, _beIn, 'beIN'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA', ['beIN Sports MENA 2', 'beIN Premium 1'], false, _beIn, 'beIN'),
    _SatPkg('Astra', '19.2° East', 'Viaplay / ESPN', ['Viaplay Sports 1', 'ESPN 2'], false, _viaplay, 'VIA'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Sport Klub', ['Sport Klub 1', 'Sport Klub 2'], false, _klub, 'SK'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Arena Sport', ['Arena Sport 1'], false, _arena, 'ARENA'),
  ];

  static const List<_SatPkg> _por = [
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA', ['beIN Sports MENA 1', 'beIN Sports MENA 2'], false, _beIn, 'beIN'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA', ['beIN Sports MENA 1', 'beIN Sports MENA 2'], false, _beIn, 'beIN'),
    _SatPkg('Hispasat', '30.0° West', 'Sport TV / DAZN', ['Sport TV 1', 'Sport TV 2', 'DAZN 1 Portugal'], false, _sportTv, 'SPORT'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Arena Sport', ['Arena Sport 1', 'Arena Sport 2'], false, _arena, 'ARENA'),
  ];

  static const List<_SatPkg> _tur = [
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA', ['beIN Sports MENA 5', 'beIN Premium 2'], false, _beIn, 'beIN'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA', ['beIN Sports MENA 5', 'beIN Premium 2'], false, _beIn, 'beIN'),
    _SatPkg('Turksat', '42.0° East', 'beIN Sports Turkey', ['beIN Sports 1', 'beIN Sports 2', 'beIN Sports 3'], false, _beIn, 'beIN'),
    _SatPkg('Turksat', '42.0° East', 'TRT', ['TRT 1', 'TRT Spor'], true, _trt, 'TRT'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Sport Klub', ['Sport Klub 1'], false, _klub, 'SK'),
  ];

  static const List<_SatPkg> _bel = [
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA', ['beIN Sports MENA 3', 'beIN Premium 2'], false, _beIn, 'beIN'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA', ['beIN Sports MENA 3', 'beIN Premium 2'], false, _beIn, 'beIN'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Arena Sport', ['Arena Sport 1', 'Arena Sport 2'], false, _arena, 'ARENA'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Sport Klub', ['Sport Klub 1', 'Sport Klub 2'], false, _klub, 'SK'),
  ];

  static const List<_SatPkg> _sco = [
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA', ['beIN Sports MENA 2', 'beIN Premium 1'], false, _beIn, 'beIN'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA', ['beIN Sports MENA 2', 'beIN Premium 1'], false, _beIn, 'beIN'),
    _SatPkg('Astra', '28.2° East', 'Sky Sports UK', ['Sky Sports Football', 'Sky Sports Main Event'], false, _sky, 'SKY'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Arena Sport', ['Arena Sport 1'], false, _arena, 'ARENA'),
  ];

  static const List<_SatPkg> _ucl = [
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA', ['beIN Sports MENA 1', 'beIN Sports MENA 2', 'beIN Premium 1', 'beIN English 1'], false, _beIn, 'beIN'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA', ['beIN Sports MENA 1', 'beIN Sports MENA 2', 'beIN Premium 1', 'beIN English 1'], false, _beIn, 'beIN'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Arena Sport', ['Arena Sport 1', 'Arena Sport 2', 'Arena Sport 3'], false, _arena, 'ARENA'),
    _SatPkg('Eutelsat 16', '16.0° East', 'SuperSport (DigitAlb)', ['SuperSport 1', 'SuperSport 2', 'SuperSport 3'], false, _super, 'SS'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Sport Klub', ['Sport Klub 1', 'Sport Klub 2'], false, _klub, 'SK'),
    _SatPkg('Hotbird', '13.0° East', 'Nova Sport', ['Nova Sport 1', 'Nova Sport 2'], false, _nova, 'NOVA'),
    _SatPkg('Hotbird', '13.0° East', 'Sky Sport Italia', ['Sky Sport 252', 'Sky Sport Football'], false, _sky, 'SKY'),
    _SatPkg('Amos', '4.0° West', 'Sport 1/2 Hungary', ['Sport 1', 'Sport 2'], false, _sport1, 'SPORT'),
    _SatPkg('BulgariaSat', '1.9° East', 'Max Sport', ['Max Sport 1', 'Max Sport 2', 'Max Sport 3'], false, _max, 'MAX'),
    _SatPkg('Astra', '19.2° East', 'Canal+ Sport', ['Canal+ Sport', 'Canal+ Foot', 'Canal+ Live'], false, _canal, 'C+'),
    _SatPkg('Astra', '19.2° East', 'Sky Deutschland', ['Sky Sport Austria 1'], false, _sky, 'SKY'),
    _SatPkg('Astra', '28.2° East', 'TNT Sports UK', ['TNT Sports 1', 'TNT Sports 2'], false, _sky, 'TNT'),
    _SatPkg('Eutelsat 5W', '5.0° West', 'beIN Sports France', ['beIN Sports 1', 'beIN Sports 2'], false, _beIn, 'beIN'),
    _SatPkg('Intelsat 20', '68.5° East', 'SuperSport Africa (DStv)', ['SuperSport Premier League', 'SuperSport Football'], false, _super, 'SS'),
  ];

  static const List<_SatPkg> _uel = [
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA', ['beIN Sports MENA 2', 'beIN Sports MENA 3', 'beIN Premium 2'], false, _beIn, 'beIN'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA', ['beIN Sports MENA 2', 'beIN Sports MENA 3', 'beIN Premium 2'], false, _beIn, 'beIN'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Arena Sport', ['Arena Sport 1', 'Arena Sport 2'], false, _arena, 'ARENA'),
    _SatPkg('Eutelsat 16', '16.0° East', 'SuperSport (DigitAlb)', ['SuperSport 1', 'SuperSport 2'], false, _super, 'SS'),
    _SatPkg('Hotbird', '13.0° East', 'Nova Sport', ['Nova Sport 1', 'Nova Sport 2'], false, _nova, 'NOVA'),
    _SatPkg('Amos', '4.0° West', 'Sport 1/2 Hungary', ['Sport 1', 'Sport 2'], false, _sport1, 'SPORT'),
    _SatPkg('BulgariaSat', '1.9° East', 'Max Sport', ['Max Sport 1', 'Max Sport 2'], false, _max, 'MAX'),
    _SatPkg('Astra', '19.2° East', 'Canal+ Sport', ['Canal+ Sport 1'], false, _canal, 'C+'),
  ];

  static const List<_SatPkg> _egypt = [
    _SatPkg('Nilesat', '7.0° West', 'ON Time Sports', ['ON Time Sports 1', 'ON Time Sports 2', 'ON Time Sports 3'], false, _onTime, 'ON'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA', ['beIN Sports MENA 1'], false, _beIn, 'beIN'),
  ];

  static const List<_SatPkg> _maroc = [
    _SatPkg('Nilesat', '7.0° West', 'Arryadia', ['Arryadia 1', 'Arryadia 2'], true, _arryadia, 'ARR'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA', ['beIN Sports MENA 1'], false, _beIn, 'beIN'),
  ];

  static const List<_SatPkg> _tunis = [
    _SatPkg('Nilesat', '7.0° West', 'Watania / ON', ['El Watania 1', 'ON Time Sports 1'], true, _watania, 'WAT'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA', ['beIN Sports MENA 1'], false, _beIn, 'beIN'),
  ];

  static const List<_SatPkg> _alger = [
    _SatPkg('Nilesat', '7.0° West', 'EPTV', ['EPTV 1', 'Canal Algérie'], true, _epTV, 'EPTV'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA', ['beIN Sports MENA 1'], false, _beIn, 'beIN'),
  ];

  static const List<_SatPkg> _saudi = [
    _SatPkg('Badr', '26.0° East', 'SSC', ['SSC 1', 'SSC Extra 1', 'SSC Extra 2'], false, _ssc, 'SSC'),
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA', ['beIN Sports MENA 1', 'beIN Sports MENA 2'], false, _beIn, 'beIN'),
  ];

  static const List<_SatPkg> _caf = [
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA', ['beIN Sports MENA 1', 'beIN Sports MENA 2'], false, _beIn, 'beIN'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA', ['beIN Sports MENA 1', 'beIN Sports MENA 2'], false, _beIn, 'beIN'),
    _SatPkg('Nilesat', '7.0° West', 'ON Time Sports', ['ON Time Sports 1'], false, _onTime, 'ON'),
    _SatPkg('Intelsat 20', '68.5° East', 'SuperSport Africa (DStv)', ['SuperSport Football', 'SuperSport Variety'], false, _super, 'SS'),
  ];

  static const List<_SatPkg> _afc = [
    _SatPkg('Badr', '26.0° East', 'SSC', ['SSC 1', 'SSC Extra 1'], false, _ssc, 'SSC'),
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA', ['beIN Sports MENA 1'], false, _beIn, 'beIN'),
  ];

  static const List<_SatPkg> _bra = [
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA', ['beIN Sports MENA 2'], false, _beIn, 'beIN'),
    _SatPkg('Intelsat', '22.0° West', 'ESPN', ['ESPN', 'ESPN 2'], false, _espn, 'ESPN'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Arena Sport', ['Arena Sport 1', 'Arena Sport 2'], false, _arena, 'ARENA'),
  ];

  static const List<_SatPkg> _arg = [
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA', ['beIN Sports MENA 2'], false, _beIn, 'beIN'),
    _SatPkg('Intelsat', '22.0° West', 'ESPN', ['ESPN', 'ESPN 2'], false, _espn, 'ESPN'),
  ];

  static const List<_SatPkg> _libertadores = [
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA', ['beIN Sports MENA 1', 'beIN Sports MENA 2'], false, _beIn, 'beIN'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA', ['beIN Sports MENA 1', 'beIN Sports MENA 2'], false, _beIn, 'beIN'),
    _SatPkg('Intelsat', '22.0° West', 'ESPN', ['ESPN', 'ESPN 2'], false, _espn, 'ESPN'),
  ];

  static const List<_SatPkg> _intl = [
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA', ['beIN Sports MENA 1', 'beIN Sports MENA 2', 'beIN Premium 1'], false, _beIn, 'beIN'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA', ['beIN Sports MENA 1', 'beIN Sports MENA 2', 'beIN Premium 1'], false, _beIn, 'beIN'),
    _SatPkg('Eutelsat 16', '16.0° East', 'Arena Sport', ['Arena Sport 1', 'Arena Sport 2'], false, _arena, 'ARENA'),
    _SatPkg('Eutelsat 16', '16.0° East', 'SuperSport (DigitAlb)', ['SuperSport 1', 'SuperSport 2'], false, _super, 'SS'),
    _SatPkg('Hotbird', '13.0° East', 'Nova Sport', ['Nova Sport 1'], false, _nova, 'NOVA'),
    _SatPkg('Astra', '19.2° East', 'Canal+ Sport', ['Canal+ Sport'], false, _canal, 'C+'),
    _SatPkg('Astra', '28.2° East', 'Sky Sports UK', ['Sky Sports Football'], false, _sky, 'SKY'),
    _SatPkg('Intelsat 20', '68.5° East', 'SuperSport Africa (DStv)', ['SuperSport Football'], false, _super, 'SS'),
  ];

  static const List<_SatPkg> _friendly = [
    _SatPkg('Nilesat', '7.0° West', 'beIN MENA', ['beIN Sports MENA 1', 'beIN Sports MENA 2'], false, _beIn, 'beIN'),
    _SatPkg('Badr', '26.0° East', 'beIN MENA', ['beIN Sports MENA 1', 'beIN Sports MENA 2'], false, _beIn, 'beIN'),
    _SatPkg('Nilesat', '7.0° West', 'Dubai Sports', ['Dubai Sports 1', 'Dubai Sports 2'], true, _persiana, 'DUBAI'),
    _SatPkg('Badr', '26.0° East', 'SSC', ['SSC 1', 'SSC Extra 1'], false, _ssc, 'SSC'),
  ];

  static const Map<String, List<_SatPkg>> _map = {
    'eng.1': _eng, 'eng.2': _eng,
    'eng.fa': _engCups, 'eng.league_cup': _engCups,
    'esp.1': _esp, 'esp.copa_del_rey': _esp,
    'ita.1': _ita, 'ita.coppa_italia': _ita,
    'ger.1': _ger, 'ger.dfb_pokal': _ger,
    'fra.1': _fra, 'fra.coupe_de_france': _fra,
    'ned.1': _ned, 'por.1': _por, 'tur.1': _tur, 'bel.1': _bel, 'sco.1': _sco,
    'uefa.champions': _ucl, 'uefa.europa': _uel,
    'uefa.europa.conf': _uel, 'uefa.super_cup': _ucl,
    'egy.1': _egypt, 'mar.1': _maroc, 'tun.1': _tunis, 'alg.1': _alger,
    'ksa.1': _saudi,
    'caf.champions': _caf, 'caf.confed': _caf, 'afc.champions': _afc,
    'bra.1': _bra, 'arg.1': _arg,
    'conmebol.libertadores': _libertadores, 'conmebol.sudamericana': _libertadores,
    'fifa.world': _intl, 'uefa.euro': _intl, 'caf.nations': _caf,
    'fifa.friendly': _friendly, 'club.friendly': _friendly,
  };

  static Future<List<MatchChannel>> fetchChannelsForMatch(LiveMatch match) async {
    final list = _map[match.leagueId] ?? _friendly;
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
