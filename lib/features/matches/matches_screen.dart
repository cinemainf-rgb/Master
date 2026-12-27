import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/theme_service.dart';
import 'models/match_models.dart';
import 'services/espn_service.dart';
import 'services/channels_service.dart';
import 'match_detail_screen.dart';

DateTime egyptTime(DateTime dt) {
  final utc = dt.toUtc();
  DateTime lastWeekday(int year, int month, int weekday) {
    var d = DateTime.utc(year, month + 1, 0);
    while (d.weekday != weekday) {
      d = d.subtract(const Duration(days: 1));
    }
    return d;
  }
  final summerStart = lastWeekday(utc.year, 4, DateTime.friday);
  final summerEnd = lastWeekday(utc.year, 10, DateTime.thursday);
  final isSummer = utc.isAfter(summerStart) && utc.isBefore(summerEnd);
  return utc.add(Duration(hours: isSummer ? 3 : 2));
}

class MatchesScreen extends StatefulWidget {
  const MatchesScreen({super.key});
  @override
  State<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends State<MatchesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _dayTabs;
  final Map<int, List<LiveMatch>> _matches = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _dayTabs = TabController(length: 3, vsync: this);
    _cleanLegacyCache();
    _loadAll();
  }

  Future<void> _cleanLegacyCache() async {
    try {
      if (Hive.isBoxOpen('channels_cache')) {
        final box = Hive.box('channels_cache');
        final legacyKeys = box.keys
            .where((k) => !k.toString().startsWith('channels_v5_'))
            .toList();
        for (final k in legacyKeys) {
          await box.delete(k);
        }
      }
      await DbService.clearOldMatchesCache();
    } catch (_) {}
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    final todayEg = egyptTime(DateTime.now());
    final today = DateTime(todayEg.year, todayEg.month, todayEg.day);
    final dates = [
      today,
      today.add(const Duration(days: 1)),
      today.add(const Duration(days: 2)),
    ];
    final results = await Future.wait(
      dates.map((d) => 【entity-EspnService¦canonical_name=ESPN】.fetchMatchesForDate(d)),
    );
    for (int i = 0; i < results.length; i++) {
      final matches = results[i];
      final withChannels = await Future.wait(matches.map((m) async {
        final ch = await ChannelsService.fetchChannelsForMatch(m);
        return m.copyWith(channels: ch);
      }));
      _matches[i] = withChannels;
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _dayTabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bg = ThemeService.bg(context);
    final textColor = ThemeService.text(context);
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primary, AppColors.primaryDark],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.sports_soccer,
                        color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        LanguageService.tr('مباريات اليوم', "Today's Matches"),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: textColor,
                        ),
                      ),
                      Text(
                        LanguageService.tr(
                            'كل الدوريات والقنوات الناقلة • بتوقيت مصر',
                            'All leagues & channels • Egypt time'),
                        style: TextStyle(
                          fontSize: 11,
                          color: ThemeService.textLight(context),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.refresh_rounded,
                        color: AppColors.primary),
                    onPressed: _loadAll,
                  ),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: ThemeService.card(context),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: ThemeService.border(context)),
              ),
              child: TabBar(
                controller: _dayTabs,
                labelColor: Colors.white,
                unselectedLabelColor: ThemeService.textLight(context),
                labelStyle:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                unselectedLabelStyle: const TextStyle(fontSize: 13),
                indicator: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                indicatorPadding: const EdgeInsets.all(4),
                labelPadding: EdgeInsets.zero,
                dividerColor: Colors.transparent,
                tabs: [
                  Tab(text: LanguageService.tr('اليوم', 'Today')),
                  Tab(text: LanguageService.tr('غداً', 'Tomorrow')),
                  Tab(text: LanguageService.tr('بعد غد', 'Day After')),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const Center(
                      child:
                          CircularProgressIndicator(color: AppColors.primary),
                    )
                  : TabBarView(
                      controller: _dayTabs,
                      children: List.generate(3, (dayIdx) {
                        final list = _matches[dayIdx] ?? [];
                        if (list.isEmpty) return _emptyState(context);
                        return RefreshIndicator(
                          color: AppColors.primary,
                          onRefresh: _loadAll,
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                            itemCount: list.length,
                            itemBuilder: (_, i) => _MatchCard(
                              match: list[i],
                              onTap: () => _openDetails(list[i]),
                            ),
                          ),
                        );
                      }),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState(BuildContext context) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.sports_soccer_outlined,
              size: 64,
              color: ThemeService.textLight(context).withOpacity(0.4),
            ),
            const SizedBox(height: 12),
            Text(
              LanguageService.tr(
                  'لا توجد مباريات في هذا اليوم', 'No matches on this day'),
              style: TextStyle(
                  color: ThemeService.textLight(context), fontSize: 14),
            ),
          ],
        ),
      );

  Future<void> _openDetails(LiveMatch match) async {
    final detailed = await 【entity-EspnService¦canonical_name=ESPN】.fetchDetails(match);
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MatchDetailScreen(match: detailed)),
    );
  }
}

class _MatchCard extends StatelessWidget {
  final LiveMatch match;
  final VoidCallback onTap;
  const _MatchCard({required this.match, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = ThemeService.isDark.value;
    final card = ThemeService.card(context);
    final border = ThemeService.border(context);
    final text = ThemeService.text(context);
    final textL = ThemeService.textLight(context);
    final isLive =
        match.status == MatchStatus.live || match.status == MatchStatus.halftime;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.emoji_events,
                      color: AppColors.primary, size: 15),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    match.leagueName,
                    style: TextStyle(
                        fontSize: 12, fontWeight: FontWeight.bold, color: text),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (isLive)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.red.shade700,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 5,
                          height: 5,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          "${match.minute ?? ''}",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Text(
                    _formatTime(match.kickoff),
                    style: TextStyle(
                      fontSize: 12,
                      color: textL,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                    child: _teamCol(match.homeTeam, match.homeLogo, text, textL)),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    match.status == MatchStatus.scheduled
                        ? '- : -'
                        : '${match.homeScore} : ${match.awayScore}',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: text,
                    ),
                  ),
                ),
                Expanded(
                    child: _teamCol(match.awayTeam, match.awayLogo, text, textL)),
              ],
            ),
            if (match.goals.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: ThemeService.cardMint2(context),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.sports_soccer,
                        size: 12, color: AppColors.primary),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        match.goals
                            .map((g) => "${g.scorer} ${g.minute}")
                            .join(' • '),
                        style: TextStyle(
                          fontSize: 10,
                          color: text,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (match.channels.isNotEmpty) ...[
              const SizedBox(height: 10),
              Divider(color: border, height: 1),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.tv, size: 15, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      match.channels.map((c) => c.name).take(2).join(' • ') +
                          (match.channels.length > 2
                              ? " +${match.channels.length - 2}"
                              : ''),
                      style: TextStyle(
                        fontSize: 11,
                        color: text,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: match.channels.any((c) => c.isFree)
                          ? AppColors.success.withOpacity(0.15)
                          : AppColors.warning.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      match.channels.any((c) => c.isFree)
                          ? LanguageService.tr('مفتوحة', 'FTA')
                          : LanguageService.tr('مشفرة', 'Encrypted'),
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: match.channels.any((c) => c.isFree)
                            ? AppColors.success
                            : AppColors.warning,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _teamCol(String name, String? logo, Color text, Color textL) {
    return Column(
      children: [
        if (logo != null && logo.isNotEmpty)
          Image.network(
            logo,
            width: 34,
            height: 34,
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.shield, size: 30, color: AppColors.primary),
          )
        else
          const Icon(Icons.shield, size: 30, color: AppColors.primary),
        const SizedBox(height: 4),
        Text(
          name,
          textAlign: TextAlign.center,
          style:
              TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: text),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  String _formatTime(DateTime dt) {
    final eg = egyptTime(dt);
    final h = eg.hour.toString().padLeft(2, '0');
    final m = eg.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}
