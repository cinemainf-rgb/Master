import 'dart:convert';
import 'package:http/http.dart' as http;
import 'matches_data.dart';

class MatchItem {
  final String id, leagueCode, leagueName, group;
  final String home, away, homeLogo, awayLogo;
  final int? homeScore, awayScore;
  final DateTime kickoff;
  final String state; // pre, in, post
  final String clock;
  const MatchItem({
    required this.id, required this.leagueCode, required this.leagueName,
    required this.group, required this.home, required this.away,
    required this.homeLogo, required this.awayLogo,
    required this.homeScore, required this.awayScore,
    required this.kickoff, required this.state, required this.clock,
  });
  bool get isLive => state == 'in';
  bool get isFinished => state == 'post';
}

class MatchesService {
  static String _d(DateTime d) =>
      '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

  static Future<List<MatchItem>> fetchDay(DateTime day) async {
    final results = await Future.wait(kLeagues.map((l) => _fetchLeague(l, day)));
    final all = results.expand((e) => e).toList();
    all.sort((a, b) {
      if (a.isLive != b.isLive) return a.isLive ? -1 : 1;
      return a.kickoff.compareTo(b.kickoff);
    });
    return all;
  }

  static Future<List<MatchItem>> _fetchLeague(LeagueInfo l, DateTime day) async {
    try {
      final code = l.code.trim();
      final uri = Uri.parse(
          'https://site.api.espn.com/apis/site/v2/sports/soccer/$code/scoreboard?dates=${_d(day)}&limit=100');
      final r = await http.get(uri).timeout(const Duration(seconds: 12));
      if (r.statusCode != 200) return [];
      final data = jsonDecode(r.body) as Map<String, dynamic>;
      final events = (data['events'] as List?) ?? [];
      return events.map((e) {
        final comp = ((e['competitions'] as List).first) as Map<String, dynamic>;
        final cs = (comp['competitors'] as List).cast<Map<String, dynamic>>();
        final home = cs.firstWhere((c) => c['homeAway'] == 'home', orElse: () => cs.first);
        final away = cs.firstWhere((c) => c['homeAway'] == 'away', orElse: () => cs.last);
        final status = e['status'] as Map<String, dynamic>;
        final type = status['type'] as Map<String, dynamic>;
        String name(Map<String, dynamic> c) =>
            (c['team'] as Map<String, dynamic>)['displayName']?.toString() ?? '';
        String logo(Map<String, dynamic> c) =>
            (c['team'] as Map<String, dynamic>)['logo']?.toString() ?? '';
        int? score(Map<String, dynamic> c) => int.tryParse('${c['score'] ?? ''}');
        return MatchItem(
          id: e['id'].toString(),
          leagueCode: code, leagueName: l.nameAr, group: l.group,
          home: name(home), away: name(away),
          homeLogo: logo(home), awayLogo: logo(away),
          homeScore: score(home), awayScore: score(away),
          kickoff: DateTime.parse(e['date'].toString()).toLocal(),
          state: type['state']?.toString() ?? 'pre',
          clock: status['displayClock']?.toString() ?? '',
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<Map<String, List<String>>> fetchLineup(MatchItem m) async {
    try {
      final uri = Uri.parse(
          'https://site.api.espn.com/apis/site/v2/sports/soccer/${m.leagueCode.trim()}/summary?event=${m.id}');
      final r = await http.get(uri).timeout(const Duration(seconds: 12));
      if (r.statusCode != 200) return {};
      final data = jsonDecode(r.body) as Map<String, dynamic>;
      final rosters = (data['rosters'] as List?) ?? [];
      final out = <String, List<String>>{};
      for (final ro in rosters.cast<Map<String, dynamic>>()) {
        final team = (ro['team'] as Map<String, dynamic>?)?['displayName']?.toString() ?? '';
        final players = ((ro['roster'] as List?) ?? [])
            .cast<Map<String, dynamic>>()
            .where((p) => p['starter'] == true)
            .map((p) {
              final a = p['athlete'] as Map<String, dynamic>?;
              final pos = (p['position'] as Map<String, dynamic>?)?['abbreviation'] ?? '';
              return '${a?['displayName'] ?? ''}  ($pos)';
            })
            .where((s) => s.trim().isNotEmpty)
            .toList();
        if (team.isNotEmpty && players.isNotEmpty) out[team] = players;
      }
      return out;
    } catch (_) {
      return {};
    }
  }
}
