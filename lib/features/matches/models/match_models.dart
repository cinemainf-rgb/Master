import 'package:flutter/material.dart';

enum MatchStatus { live, finished, scheduled, halftime, postponed }

class MatchChannel {
  final String name;
  final String satellite;
  final String position;   // "26.0° East"
  final bool isFree;
  final String? frequency;
  final String? polarity;
  final String? symbolRate;
  final String? quality;
  final Color? logoColor;

  const MatchChannel({
    required this.name,
    required this.satellite,
    required this.position,
    required this.isFree,
    this.frequency,
    this.polarity,
    this.symbolRate,
    this.quality,
    this.logoColor,
  });
}

class GoalEvent {
  final String scorer;
  final String minute;
  final bool isHome;
  const GoalEvent({required this.scorer, required this.minute, required this.isHome});
}

class LineupPlayer {
  final String name;
  final String? number;
  final String position;   // G, D, M, F
  final double x;          // 0.0 -> 1.0 (يسار -> يمين)
  final double y;          // 0.0 -> 1.0 (أعلى -> أسفل)
  final bool isGoalkeeper;

  const LineupPlayer({
    required this.name,
    this.number,
    required this.position,
    required this.x,
    required this.y,
    this.isGoalkeeper = false,
  });
}

class TeamLineup {
  final String teamName;
  final String? formation;
  final List<LineupPlayer> players;
  const TeamLineup({required this.teamName, this.formation, required this.players});
}

class LiveMatch {
  final String id;
  final String leagueId;
  final String leagueName;
  final String leagueLogo;
  final String homeTeam;
  final String awayTeam;
  final String? homeLogo;
  final String? awayLogo;
  final int homeScore;
  final int awayScore;
  final MatchStatus status;
  final String? minute;
  final DateTime kickoff;
  final String? venue;
  final String? round;
  final List<GoalEvent> goals;
  final List<MatchChannel> channels;
  final TeamLineup? homeLineup;
  final TeamLineup? awayLineup;

  const LiveMatch({
    required this.id,
    required this.leagueId,
    required this.leagueName,
    required this.leagueLogo,
    required this.homeTeam,
    required this.awayTeam,
    this.homeLogo,
    this.awayLogo,
    this.homeScore = 0,
    this.awayScore = 0,
    required this.status,
    this.minute,
    required this.kickoff,
    this.venue,
    this.round,
    this.goals = const [],
    this.channels = const [],
    this.homeLineup,
    this.awayLineup,
  });

  LiveMatch copyWith({
    int? homeScore, int? awayScore, MatchStatus? status, String? minute,
    List<GoalEvent>? goals, List<MatchChannel>? channels,
    TeamLineup? homeLineup, TeamLineup? awayLineup,
  }) => LiveMatch(
    id: id, leagueId: leagueId, leagueName: leagueName, leagueLogo: leagueLogo,
    homeTeam: homeTeam, awayTeam: awayTeam, homeLogo: homeLogo, awayLogo: awayLogo,
    homeScore: homeScore ?? this.homeScore,
    awayScore: awayScore ?? this.awayScore,
    status: status ?? this.status,
    minute: minute ?? this.minute,
    kickoff: kickoff, venue: venue, round: round,
    goals: goals ?? this.goals,
    channels: channels ?? this.channels,
    homeLineup: homeLineup ?? this.homeLineup,
    awayLineup: awayLineup ?? this.awayLineup,
  );
}
