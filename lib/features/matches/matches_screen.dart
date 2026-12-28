import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/language_service.dart';
import '../../core/services/theme_service.dart';
import 'models/match_models.dart';
import 'services/channels_service.dart';
import 'services/espn_service.dart';
import 'match_detail_screen.dart';

class MatchesScreen extends StatefulWidget {
  const MatchesScreen({super.key});
  @override
  State<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends State<MatchesScreen> {
  int _tab = 1; // أمس 0، اليوم 1، غداً 2، بعد غداً 3
  bool _loading = true;
  List<LiveMatch> _matches = [];

  static const _tabsAr = ['أمس', 'اليوم', 'غداً', 'بعد غداً'];
  static const _tabsEn = ['Yesterday', 'Today', 'Tomorrow', 'In 2 days'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  DateTime get _date =>
      DateTime.now().add(Duration(days: _tab - 1));

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await 【entity-EspnService¦canonical_name=ESPN】.fetchMatches(_date);
      // ترتيب بالوقت
      list.sort((a, b) => a.kickoff.compareTo(b.kickoff));
      if (!mounted) return;
      setState(() {
        _matches = list;
        _loading = false;
      });
      _enrich(list);
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  // ملء القنوات والمعلق في الخلفية من غير ما نعطل الشاشة
  Future<void> _enrich(List<LiveMatch> list) async {
    for (var i = 0; i < list.length; i++) {
      final m = list[i];
      try {
        final channels = await ChannelsService.fetchChannelsForMatch(m);
        final info = await ChannelsService.fetchBroadcastInfo(m);
        if (!mounted) return;
        // لو المستخدم غير التاب، بلاش نكتب على قائمة قديمة
        if (!identical(_matches, list)) return;
        setState(() {
          _matches[i] = m.copyWith(
            channels: channels,
            commentator: info.commentator,
            tvChannel: info.tvChannel,
          );
        });
      } catch (_) {
        // فشل ماتش واحد ما يوقعش الباقي
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bg = ThemeService.bg(context);
    final text = ThemeService.text(context);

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
                      color: ThemeService.card(context),
                      shape: BoxShape.circle,
                      border:
                          Border.all(color: ThemeService.border(context)),
                    ),
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      icon: Icon(Icons.arrow_back_ios_new,
                          color: text, size: 18),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    LanguageService.tr('المباريات', 'Matches'),
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: text),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: Icon(Icons.refresh, color: text),
                    onPressed: _load,
                  ),
                ],
              ),
            ),
            _tabsBar(context),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _matches.isEmpty
                      ? Center(
                          child: Text(
                            LanguageService.tr(
                                'لا توجد مباريات', 'No matches'),
                            style: TextStyle(
                                color: ThemeService.textLight(context)),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                            itemCount: _matches.length,
                            itemBuilder: (_, i) =>
                                _matchCard(context, _matches[i]),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabsBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: List.generate(4, (i) {
          final selected = i == _tab;
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(left: i == 3 ? 0 : 8),
              child: GestureDetector(
                onTap: () {
                  if (_tab == i) return;
                  setState(() => _tab = i);
                  _load();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  decoration: BoxDecoration(
                    gradient: selected
                        ? const LinearGradient(colors: [
                            AppColors.primary,
                            AppColors.primaryDark
                          ])
                        : null,
                    color: selected ? null : ThemeService.card(context),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected
                          ? Colors.transparent
                          : ThemeService.border(context),
                    ),
                  ),
                  child: Text(
                    LanguageService.tr(_tabsAr[i], _tabsEn[i]),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: selected
                          ? Colors.white
                          : ThemeService.text(context),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _matchCard(BuildContext context, LiveMatch m) {
    final card = ThemeService.card(context);
    final text = ThemeService.text(context);
    final textL = ThemeService.textLight(context);
    final isLive = m.status == MatchStatus.live ||
        m.status == MatchStatus.halftime;
    final time =
        '${m.kickoff.hour.toString().padLeft(2, '0')}:${m.kickoff.minute.toString().padLeft(2, '0')}';

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => MatchDetailScreen(match: m)),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: ThemeService.border(context)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.emoji_events,
                    color: AppColors.gold, size: 14),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    m.leagueName,
                    style: TextStyle(fontSize: 11, color: textL),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (isLive)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.red.shade700,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${LanguageService.tr('مباشر', 'Live')} ${m.minute ?? ''}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold),
                    ),
                  )
                else
                  Text(
                    m.status == MatchStatus.finished
                        ? LanguageService.tr('انتهت', 'FT')
                        : time,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: textL),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _team(m.homeTeam, m.homeLogo, text)),
                Text(
                  m.status == MatchStatus.scheduled
                      ? '- : -'
                      : '${m.homeScore} : ${m.awayScore}',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: text),
                ),
                Expanded(child: _team(m.awayTeam, m.awayLogo, text)),
              ],
            ),
            if (m.tvChannel != null || m.commentator != null) ...[
              const SizedBox(height: 12),
              Divider(color: ThemeService.border(context), height: 1),
              const SizedBox(height: 8),
              Row(
                children: [
                  if (m.tvChannel != null) ...[
                    const Icon(Icons.tv,
                        size: 14, color: AppColors.primary),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        m.tvChannel!,
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: text),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  if (m.tvChannel != null && m.commentator != null)
                    const SizedBox(width: 14),
                  if (m.commentator != null) ...[
                    const Icon(Icons.mic,
                        size: 14, color: AppColors.primary),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        m.commentator!,
                        style: TextStyle(fontSize: 11, color: textL),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _team(String name, String? logo, Color text) {
    return Column(
      children: [
        if (logo != null && logo.isNotEmpty)
          Image.network(
            logo,
            width: 38,
            height: 38,
            errorBuilder: (_, __, ___) =>
                Icon(Icons.shield, color: text, size: 32),
          )
        else
          Icon(Icons.shield, color: text, size: 32),
        const SizedBox(height: 6),
        Text(
          name,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              fontSize: 12, fontWeight: FontWeight.bold, color: text),
        ),
      ],
    );
  }
}
