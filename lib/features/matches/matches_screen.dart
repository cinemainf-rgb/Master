import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/theme_service.dart';
import 'models/match_models.dart';
import 'services/espn_service.dart';
import 'services/channels_service.dart';
import 'match_detail_screen.dart';

class MatchesScreen extends StatefulWidget {
  const MatchesScreen({super.key});
  @override
  State<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends State<MatchesScreen> {
  final Map<int, List<LiveMatch>> _matches = {};
  final Map<int, bool> _dayLoading = {0: true, 1: true, 2: true, 3: true};
  int _selectedDay = 1; // 0=أمس, 1=اليوم, 2=غداً, 3=بعد غد
  String _selectedLeagueId = 'all';

  static const List<String> _arDays = [
    'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس',
    'الجمعة', 'السبت', 'الأحد',
  ];

  DateTime _dateFor(int idx) {
    final now = DateTime.now();
    if (idx == 0) return now.subtract(const Duration(days: 1));
    if (idx == 1) return now;
    if (idx == 2) return now.add(const Duration(days: 1));
    return now.add(const Duration(days: 2));
  }

  String _dayTitle(int idx) {
    if (idx == 0) return 'أمس';
    if (idx == 1) return 'اليوم';
    return _arDays[_dateFor(idx).weekday - 1];
  }

  String _dayDate(int idx) {
    final d = _dateFor(idx);
    return '${d.day}/${d.month}';
  }

  @override
  void initState() {
    super.initState();
    _loadPriority();
  }

  Future<void> _loadPriority() async {
    // نحمّل اليوم الأول عشان يظهر بسرعة، وبعده الباقي بالترتيب
    for (final idx in const [1, 2, 3, 0]) {
      await _loadDay(idx);
      await Future.delayed(const Duration(milliseconds: 250));
    }
  }

  Future<void> _loadDay(int idx) async {
    try {
      final res = await 【entity-EspnService¦canonical_name=ESPN】.fetchMatchesForDate(_dateFor(idx));
      final withChannels = await Future.wait(res.map((m) async {
        final ch = await ChannelsService.fetchChannelsForMatch(m);
        return m.copyWith(channels: ch);
      }));
      if (mounted) {
        setState(() {
          _matches[idx] = withChannels;
          _dayLoading[idx] = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _dayLoading[idx] = false);
    }
  }

  Future<void> _refresh() async {
    setState(() => _dayLoading[_selectedDay] = true);
    await _loadDay(_selectedDay);
  }

  void _selectDay(int idx) {
    if (idx == _selectedDay) return;
    setState(() {
      _selectedDay = idx;
      _selectedLeagueId = 'all';
    });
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
            _buildHeader(textColor),
            _buildDaySelector(),
            const SizedBox(height: 10),
            Expanded(child: _buildDayView()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(Color textColor) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(Icons.sports_soccer, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'جدول المباريات',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: textColor),
                ),
                Text(
                  'الماتش بيتذاع على أي قمر وباقة',
                  style: TextStyle(fontSize: 11.5, color: ThemeService.textLight(context)),
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: ThemeService.card(context),
              shape: BoxShape.circle,
              border: Border.all(color: ThemeService.border(context)),
            ),
            child: IconButton(
              icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
              onPressed: _refresh,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDaySelector() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: ThemeService.card(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ThemeService.border(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: List.generate(4, (idx) {
          final selected = _selectedDay == idx;
          return Expanded(
            child: GestureDetector(
              onTap: () => _selectDay(idx),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  gradient: selected
                      ? const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark])
                      : null,
                  borderRadius: BorderRadius.circular(11),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: AppColors.primary.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  children: [
                    Text(
                      _dayTitle(idx),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: selected ? Colors.white : ThemeService.text(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _dayDate(idx),
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white70 : ThemeService.textLight(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildDayView() {
    final loading = _dayLoading[_selectedDay] ?? false;
    final list = _matches[_selectedDay] ?? [];

    if (loading && list.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }

    if (list.isEmpty) {
      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _refresh,
        child: ListView(
          children: [
            const SizedBox(height: 140),
            Center(
              child: Column(
                children: [
                  Icon(
                    Icons.sports_soccer_outlined,
                    size: 68,
                    color: ThemeService.textLight(context).withOpacity(0.4),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'لا توجد مباريات في هذا اليوم',
                    style: TextStyle(color: ThemeService.textLight(context), fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final Map<String, List<LiveMatch>> grouped = {};
    for (final m in list) {
      grouped.putIfAbsent(m.leagueId, () => []).add(m);
    }

    final leagues = grouped.keys.toList();
    final activeLeague = _selectedLeagueId == 'all' || !grouped.containsKey(_selectedLeagueId)
        ? 'all'
        : _selectedLeagueId;

    return Column(
      children: [
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _leagueChip('all', 'كل الدوريات (${list.length})', activeLeague == 'all'),
              ...leagues.map((lid) {
                final lm = grouped[lid]!.first;
                return _leagueChip(lid, '${lm.leagueName} (${grouped[lid]!.length})', activeLeague == lid);
              }),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 80),
              children: [
                if (activeLeague == 'all')
                  ...leagues.map((lid) => _leagueSection(grouped[lid]!, lid))
                else
                  _leagueSection(grouped[activeLeague]!, activeLeague),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _leagueChip(String id, String label, bool selected) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: ChoiceChip(
        label: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: selected ? Colors.white : ThemeService.text(context),
          ),
        ),
        selected: selected,
        selectedColor: AppColors.primary,
        backgroundColor: ThemeService.card(context),
        side: BorderSide(color: selected ? AppColors.primary : ThemeService.border(context)),
        showCheckmark: false,
        onSelected: (_) => setState(() => _selectedLeagueId = id),
      ),
    );
  }

  Widget _leagueSection(List<LiveMatch> matches, String leagueId) {
    final first = matches.first;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: ThemeService.card(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ThemeService.border(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primary.withOpacity(0.12),
                  AppColors.primary.withOpacity(0.04),
                ],
              ),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            ),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: first.leagueLogo.isNotEmpty
                      ? ClipOval(
                          child: Image.network(
                            first.leagueLogo,
                            width: 22,
                            height: 22,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.emoji_events,
                              size: 17,
                              color: AppColors.primary,
                            ),
                          ),
                        )
                      : const Icon(Icons.emoji_events, size: 17, color: AppColors.primary),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    first.leagueName,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                      color: ThemeService.text(context),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${matches.length} ماتش',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          ...List.generate(
            matches.length,
            (i) => _MatchCard(
              match: matches[i],
              showDivider: i != matches.length - 1,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => MatchDetailScreen(match: matches[i])),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MatchCard extends StatelessWidget {
  final LiveMatch match;
  final VoidCallback onTap;
  final bool showDivider;
  const _MatchCard({required this.match, required this.onTap, this.showDivider = false});

  @override
  Widget build(BuildContext context) {
    final text = ThemeService.text(context);
    final textL = ThemeService.textLight(context);
    final isLive = match.status == MatchStatus.live || match.status == MatchStatus.halftime;
    final isFinished = match.status == MatchStatus.finished;
    final sats = match.channels.map((c) => c.satellite).toSet().toList();
    final pkgs = match.channels.map((c) => c.name).toSet().toList();

    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              children: [
                _statusPill(isLive, isFinished, textL),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _team(context, match.homeTeam, match.homeLogo, text)),
                    _scoreBox(text, isLive || isFinished),
                    Expanded(child: _team(context, match.awayTeam, match.awayLogo, text)),
                  ],
                ),
                if (match.goals.isNotEmpty) ...[
                  const SizedBox(height: 9),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: ThemeService.cardMint2(context),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.sports_soccer, size: 12, color: AppColors.primary),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            match.goals.map((g) => '${g.scorer} ${g.minute}').join(' • '),
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: text),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (match.channels.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _channelsBox(context, text, textL, sats, pkgs),
                ],
              ],
            ),
          ),
          if (showDivider) Divider(height: 1, color: ThemeService.border(context)),
        ],
      ),
    );
  }

  Widget _statusPill(bool isLive, bool isFinished, Color textL) {
    if (isLive) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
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
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            ),
            const SizedBox(width: 4),
            Text(
              'مباشر ${match.minute ?? ''}',
              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      );
    }
    if (isFinished) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: textL.withOpacity(0.15),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          'انتهت',
          style: TextStyle(color: textL, fontSize: 10, fontWeight: FontWeight.bold),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.access_time, size: 12, color: AppColors.primary),
          const SizedBox(width: 4),
          Text(
            _fmt(match.kickoff),
            style: const TextStyle(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _scoreBox(Color text, bool showScore) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        showScore ? '${match.homeScore} - ${match.awayScore}' : 'VS',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: text),
      ),
    );
  }

  Widget _channelsBox(BuildContext context, Color text, Color textL, List<String> sats, List<String> pkgs) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: ThemeService.cardMint2(context).withOpacity(0.7),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.satellite_alt, size: 13, color: AppColors.primary),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  sats.take(3).join(' • ') + (sats.length > 3 ? ' +${sats.length - 3}' : ''),
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: text),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: match.channels.any((c) => c.isFree)
                      ? AppColors.success.withOpacity(0.15)
                      : AppColors.warning.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  match.channels.any((c) => c.isFree) ? 'مفتوحة' : 'مشفرة',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: match.channels.any((c) => c.isFree) ? AppColors.success : AppColors.warning,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.tv, size: 13, color: AppColors.primary),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  pkgs.take(3).join(' • ') + (pkgs.length > 3 ? ' +${pkgs.length - 3}' : ''),
                  style: TextStyle(fontSize: 10, color: textL, fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _team(BuildContext context, String name, String? logo, Color text) {
    return Column(
      children: [
        Container(
          width: 46,
          height: 46,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: ThemeService.cardMint2(context).withOpacity(0.6),
            shape: BoxShape.circle,
          ),
          child: logo != null && logo.isNotEmpty
              ? Image.network(
                  logo,
                  errorBuilder: (_, __, ___) =>
                      const Icon(Icons.shield, size: 26, color: AppColors.primary),
                )
              : const Icon(Icons.shield, size: 26, color: AppColors.primary),
        ),
        const SizedBox(height: 6),
        Text(
          name,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: text),
        ),
      ],
    );
  }

  String _fmt(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
}
