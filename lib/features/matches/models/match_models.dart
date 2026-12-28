import 'package:flutter/material.dart';

enum MatchStatus { live, finished, scheduled, halftime, postponed }

class MatchChannel {
  final String name;
  final String satellite;
  final String position;
  final bool isFree;
  final List<String> channels;
  final String? frequency;
  final Color? logoColor;
  final String? logoText;

  const MatchChannel({
    required this.name,
    required this.satellite,
    required this.position,
    required this.isFree,
    this.channels = const [],
    this.frequency,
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
  final String? commentator;
  final String? tvChannel;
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
    this.commentator,
    this.tvChannel,
    this.goals = const [],
    this.channels = const [],
  });

  LiveMatch copyWith({
    int? homeScore,
    int? awayScore,
    MatchStatus? status,
    String? minute,
    String? commentator,
    String? tvChannel,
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
        commentator: commentator ?? this.commentator,
        tvChannel: tvChannel ?? this.tvChannel,
        goals: goals ?? this.goals,
        channels: channels ?? this.channels,
      );
}
