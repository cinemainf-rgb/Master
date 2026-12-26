import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/language_service.dart';
import '../../core/services/theme_service.dart';
import 'matches_service.dart';

class MatchesScreen extends StatefulWidget {
  const MatchesScreen({super.key});
  @override
  State<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends State<MatchesScreen> {
  late Future<List<MatchItem>> _future;

  @override
  void initState() {
    super.initState();
    _future = MatchesService.fetchToday();
  }

  Future<void> _refresh() async {
    setState(() => _future = MatchesService.fetchToday());
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeService.bg(context),
      appBar: AppBar(
        backgroundColor: ThemeService.bg(context),
        elevation: 0,
        title: Text(
          LanguageService.tr('المباريات والقنوات الناقلة', 'Matches & TV Channels'),
          style: TextStyle(color: ThemeService.text(context), fontWeight: FontWeight.bold),
        ),
        iconTheme: IconThemeData(color: ThemeService.text(context)),
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _refresh,
        child: FutureBuilder<List<MatchItem>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: AppColors.primary));
            }
            final matches = snap.data ?? [];
            if (matches.isEmpty) {
              return ListView(
                children: [
                  const SizedBox(height: 200),
                  Center(child: Text(
                    LanguageService.tr('لا توجد مباريات اليوم', 'No matches today'),
                    style: TextStyle(color: ThemeService.textLight(context), fontSize: 16),
                  )),
                ],
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: matches.length,
              itemBuilder: (context, i) => _matchCard(matches[i]),
            );
          },
        ),
      ),
    );
  }

  Widget _matchCard(MatchItem m) {
    final time = DateFormat('h:mm a').format(m.date);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ThemeService.card(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: m.isLive ? AppColors.error : ThemeService.border(context), width: m.isLive ? 1.5 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(m.leagueName, style: const TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.bold, fontSize: 13)),
              if (m.isLive)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(color: AppColors.error, borderRadius: BorderRadius.circular(20)),
                  child: Text('مباشر ${m.clock}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                )
              else
                Text(m.isFinished ? 'انتهت' : time, style: TextStyle(color: ThemeService.textLight(context), fontSize: 13)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: Text(m.homeTeam, textAlign: TextAlign.center, style: TextStyle(color: ThemeService.text(context), fontWeight: FontWeight.bold, fontSize: 15))),
              Text(
                m.state == 'pre' ? 'VS' : '${m.homeScore} - ${m.awayScore}',
                style: TextStyle(color: ThemeService.text(context), fontWeight: FontWeight.w900, fontSize: 20),
              ),
              Expanded(child: Text(m.awayTeam, textAlign: TextAlign.center, style: TextStyle(color: ThemeService.text(context), fontWeight: FontWeight.bold, fontSize: 15))),
            ],
          ),
          const SizedBox(height: 12),
          ...m.channels.map((ch) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: ch.isFree ? AppColors.success : AppColors.error,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(ch.isFree ? 'مفتوح' : 'مشفر', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(ch.name, style: TextStyle(color: ThemeService.text(context), fontWeight: FontWeight.bold, fontSize: 13))),
                Text('${ch.satellite}  ${ch.frequency}', style: TextStyle(color: ThemeService.textLight(context), fontSize: 12)),
              ],
            ),
          )),
        ],
      ),
    );
  }
}
