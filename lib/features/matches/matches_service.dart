import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'matches_data.dart';

class MatchItem {
  final String leagueName;
  final String homeTeam;
  final String awayTeam;
  final String homeScore;
  final String awayScore;
  final DateTime date;
  final String state;
  final String clock;
  final List<TvChannel> channels;
  const MatchItem({required this.leagueName, required this.homeTeam, required this.awayTeam, required this.homeScore, required this.awayScore, required this.date, required this.state, required this.clock, required this.channels});
  bool get isLive => state == 'in';
  bool get isFinished => state == 'post';
}

class MatchesService {
  static Future<List<MatchItem>> fetchToday() async {
    final today = DateFormat('yyyyMMdd').format(DateTime.now());
    final results = await Future.wait(
      MatchesData.leagues.map((league) => _fetchLeague(league, today)),
    );
    final all = results.expand((e) => e).toList();
    all.sort((a, b) {
      if (a.isLive && !b.isLive) return -1;
      if (!a.isLive && b.isLive) return 1;
      return a.date.compareTo(b.date);
    });
    return all;
  }

  static Future<List<MatchItem>> _fetchLeague(LeagueInfo league, String today) async {
    try {
      final uri = Uri.parse('https://site.api.espn.com/apis/site/v2/sports/soccer/${league.id}/scoreboard?dates=$today');
      final res = await http.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return [];
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final events = (data['events'] as List?) ?? [];
      final List<MatchItem> list = [];
      for (final e in events) {
        final comp = (e['competitions'] as List).first;
        final competitors = comp['competitors'] as List;
        final home = competitors.firstWhere((c) => c['homeAway'] == 'home', orElse: () => competitors.first);
        final away = competitors.firstWhere((c) => c['homeAway'] == 'away', orElse: () => competitors.last);
        final status = e['status'] ?? {};
        final type = status['type'] ?? {};
        list.add(MatchItem(
          leagueName: league.nameAr,
          homeTeam: home['team']['displayName'] ?? '',
          awayTeam: away['team']['displayName'] ?? '',
          homeScore: (home['score'] ?? '0').toString(),
          awayScore: (away['score'] ?? '0').toString(),
          date: DateTime.parse(e['date']).toLocal(),
          state: (type['state'] ?? 'pre').toString(),
          clock: (status['displayClock'] ?? '').toString(),
          channels: league.channels,
        ));
      }
      return list;
    } catch (_) {
      return [];
    }
  }
}
