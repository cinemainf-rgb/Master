import 'package:flutter/material.dart';

enum MatchStatus { live, finished, scheduled, halftime, postponed }

class MatchChannel {
  final String name;              // اسم الباقة
  final String satellite;         // القمر
  final String position;          // الدرجة
  final bool isFree;
  final List<String> channels;    // القنوات داخل الباقة
  final Color? logoColor;
  final String? logoText;

  const MatchChannel({
    required this.name,
    required this.satellite,
    required this.position,
    required this.isFree,
    this.channels = const [],
    this.logoColor,
    this.logoText,
  });
}

class GoalEvent {
  final String scorer;
  final String minute;
  final bool isHome;
  const GoalEvent({required this.scorer, required this.minute, required this.isHome});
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
  });

  LiveMatch copyWith({
    int? homeScore,
    int? awayScore,
    MatchStatus? status,
    String? minute,
    List<GoalEvent>? goals,
    List<MatchChannel>? channels,
  }) =>
      LiveMatch(
        id: id,
        leagueId: leagueId,
        leagueName: leagueName,
        leagueLogo: leagueLogo,
        homeTeam: homeTeam,
        awayTeam: awayTeam,
        homeLogo: homeLogo,
        awayLogo: awayLogo,
        homeScore: homeScore ?? this.homeScore,
        awayScore: awayScore ?? this.awayScore,
        status: status ?? this.status,
        minute: minute ?? this.minute,
        kickoff: kickoff,
        venue: venue,
        round: round,
        goals: goals ?? this.goals,
        channels: channels ?? this.channels,
      );
}
