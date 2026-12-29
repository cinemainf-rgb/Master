import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/language_service.dart';
import '../../core/services/theme_service.dart';
import 'match_detail_screen.dart';
import 'models/match_models.dart';
import 'services/channels_service.dart';
import 'services/espn_service.dart';

class MatchesScreen extends StatefulWidget {
  const MatchesScreen({super.key});
  @override
  State<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends State<MatchesScreen> {
  static const int _startOffset = -1;
  static const int _daysCount = 7;

  int _selectedIdx = 1;
  bool _onlyLive = false;
  bool _onlyFree = false;
  bool _searchOpen = false;
  String _query = '';
  final TextEditingController _searchCtrl = TextEditingController();

  final Map<int, List<LiveMatch>> _cache = {};
  final Map<int, bool> _loading = {};
  final Map<int, String?> _error = {};

  @override
  void initState() {
    super.initState();
    _loading[1] = true;
    _fetchDay(1);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  DateTime _dateFor(int idx) {
    final now = DateTime.now();
    final base = DateTime(now.year, now.month, now.day);
    return base.add(Duration(days: _startOffset + idx));
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _weekdayName(DateTime d) {
    if (LanguageService.isEnglish.value) {
      const wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      return wd[d.weekday - 1];
    }
    const wd = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
    return wd[d.weekday - 1];
  }

  String _stripTitle(int idx) {
    final d = _dateFor(idx);
    final now = DateTime.now();
    if (_sameDay(d, now)) return LanguageService.tr('اليوم', 'Today');
    if (_sameDay(d, now.subtract(const Duration(days: 1)))) {
      return LanguageService.tr('أمس', 'Yest.');
    }
    return _weekdayName(d);
  }

  String _fullDateLabel(DateTime d) {
    if (LanguageService.isEnglish.value) {
      const wd = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
      const mo = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${wd[d.weekday - 1]} • ${d.day} ${mo[d.month - 1]} ${d.year}';
    }
    const wd = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
    const mo = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
    return '${wd[d.weekday - 1]} • ${d.day} ${mo[d.month - 1]} ${d.year}';
  }

  String _errorMessage(Object e) {
    final s = e.toString();
    if (s.contains('حد الطلبات') || s.toLowerCase().contains('limit') || s.contains('مفتاح')) {
      return LanguageService.tr(
        'تم استهلاك حد الطلبات اليومي أو المفتاح غير صالح. حاول لاحقاً.',
        'Daily request limit reached or invalid key. Try again later.',
      );
    }
    if (s.contains('فشل الاتصال') || s.contains('TimeoutException') || s.contains('SocketException')) {
      return LanguageService.tr(
        'تعذر الاتصال بالإنترنت. تحقق من الشبكة وحاول مرة أخرى.',
        'Connection failed. Check your internet and try again.',
      );
    }
    return LanguageService.tr(
      'حدث خطأ أثناء جلب المباريات. اضغط لإعادة المحاولة.',
      'Something went wrong while fetching matches. Tap to retry.',
    );
  }

  Future<void> _fetchDay(int idx) async {
    try {
      final list = await EspnService.fetchMatchesForDate(_dateFor(idx));
      final withChannels = await Future.wait(list.map((m) async {
        final ch = await ChannelsService.fetchChannelsForMatch(m);
        return m.copyWith(channels: ch);
      }));
      if (!mounted) return;
      setState(() {
        _cache[idx] = withChannels;
        _loading[idx] = false;
        _error[idx] = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading[idx] = false;
        _error[idx] = _errorMessage(e);
      });
    }
  }

  Future<void> _loadDay(int idx, {bool force = false}) async {
    if (_loading[idx] == true) return;
    if (!force && _cache.containsKey(idx)) return;
    setState(() {
      _loading[idx] = true;
      _error[idx] = null;
    });
    await _fetchDay(idx);
  }

  void _selectDay(int idx) {
    if (idx == _selectedIdx) return;
    setState(() {
      _selectedIdx = idx;
      _onlyLive = false;
      _onlyFree = false;
      _query = '';
      _searchCtrl.clear();
    });
    if (_cache[idx] == null && _loading[idx] != true) {
      _loadDay(idx);
    }
  }

  String _normalize(String s) => s
      .toLowerCase()
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  List<LiveMatch> _applyFilters(List<LiveMatch> src) {
    final q = _normalize(_query.trim());
    return src.where((m) {
      if (_onlyLive &&
          !(m.status == MatchStatus.live || m.status == MatchStatus.halftime)) {
        return false;
      }
      if (_onlyFree && !m.channels.any((c) => c.isFree)) return false;
      if (q.isNotEmpty) {
        final hay = _normalize('${m.homeTeam} ${m.awayTeam} ${m.leagueName}');
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  int _leaguePriority(String id) {
    switch (id) {
      case 'eng.1':
        return 0;
      case 'esp.1':
        return 1;
      case 'ita.1':
        return 2;
      case 'ger.1':
        return 3;
      case 'fra.1':
        return 4;
      case 'uefa.champions':
        return 5;
      case 'uefa.europa':
      case 'uefa.europa.conf':
      case 'uefa.super_cup':
        return 6;
      case 'egy.1':
        return 7;
      case 'egy.cup':
        return 8;
      case 'egy.super_cup':
        return 9;
      case 'ksa.1':
        return 10;
      case 'caf.champions':
      case 'caf.confed':
      case 'afc.champions':
      case 'caf.nations':
        return 11;
      case 'mar.1':
        return 12;
      case 'tun.1':
        return 13;
      case 'alg.1':
        return 14;
      default:
        return 50;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ThemeService.isDark,
      builder: (context, isDark, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: LanguageService.isEnglish,
          builder: (context, isEn, __) {
            final selectedDate = _dateFor(_selectedIdx);
            final loadingSelected = _loading[_selectedIdx] == true;
            final hasCache = _cache[_selectedIdx] != null;
            return Scaffold(
              backgroundColor: ThemeService.bg(context),
              body: SafeArea(
                child: Column(
                  children: [
                    _buildHeader(context, isDark, selectedDate, loadingSelected),
                    if (_searchOpen) _buildSearchField(context),
                    _buildDaysStrip(context, isDark),
                    _buildFilterRow(context, isDark),
                    if (loadingSelected && hasCache)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                            minHeight: 2.5,
                            color: AppColors.primary,
                            backgroundColor: AppColors.primary.withOpacity(0.12),
                          ),
                        ),
                      ),
                    const SizedBox(height: 4),
                    Expanded(child: _buildBody(context, isDark)),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildHeader(
    BuildContext context,
    bool isDark,
    DateTime selectedDate,
    bool loadingSelected,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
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
                  color: AppColors.primary.withOpacity(isDark ? 0.25 : 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(Icons.sports_soccer_rounded, color: Colors.white, size: 25),
                Positioned(
                  top: 7,
                  right: 7,
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(color: AppColors.gold, shape: BoxShape.circle),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  LanguageService.tr('جدول المباريات', 'Matches Center'),
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: ThemeService.text(context),
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _fullDateLabel(selectedDate),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: ThemeService.textLight(context),
                  ),
                ),
              ],
            ),
          ),
          _circleBtn(
            context,
            icon: _searchOpen ? Icons.close_rounded : Icons.search_rounded,
            active: _searchOpen,
            onTap: () {
              setState(() {
                _searchOpen = !_searchOpen;
                if (!_searchOpen) {
                  _searchCtrl.clear();
                  _query = '';
                }
              });
            },
          ),
          const SizedBox(width: 8),
          _circleBtn(
            context,
            icon: Icons.refresh_rounded,
            onTap: () => _loadDay(_selectedIdx, force: true),
            loading: loadingSelected,
          ),
        ],
      ),
    );
  }

  Widget _circleBtn(
    BuildContext context, {
    required IconData icon,
    required VoidCallback onTap,
    bool active = false,
    bool loading = false,
  }) {
    return InkWell(
      onTap: loading ? null : onTap,
      borderRadius: BorderRadius.circular(50),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: active
              ? AppColors.primary.withOpacity(0.14)
              : ThemeService.card(context),
          shape: BoxShape.circle,
          border: Border.all(
            color: active ? AppColors.primary : ThemeService.border(context),
          ),
        ),
        child: loading
            ? const Padding(
                padding: EdgeInsets.all(11),
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary,
                ),
              )
            : Icon(
                icon,
                size: 20,
                color: active ? AppColors.primary : ThemeService.text(context),
              ),
      ),
    );
  }

  Widget _buildSearchField(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Container(
        decoration: BoxDecoration(
          color: ThemeService.card(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ThemeService.border(context)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: TextField(
          controller: _searchCtrl,
          autofocus: true,
          onChanged: (v) => setState(() => _query = v),
          style: TextStyle(color: ThemeService.text(context), fontSize: 13.5),
          decoration: InputDecoration(
            hintText: LanguageService.tr(
              'ابحث عن فريق أو دوري...',
              'Search team or league...',
            ),
            hintStyle: TextStyle(
              color: ThemeService.textLight(context),
              fontSize: 12.5,
            ),
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: AppColors.primary,
              size: 20,
            ),
            suffixIcon: _query.isNotEmpty
                ? IconButton(
                    icon: Icon(
                      Icons.cancel_rounded,
                      size: 18,
                      color: ThemeService.textLight(context),
                    ),
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() => _query = '');
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              vertical: 13,
              horizontal: 6,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDaysStrip(BuildContext context, bool isDark) {
    return SizedBox(
      height: 78,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _daysCount,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, idx) {
          final d = _dateFor(idx);
          final selected = _selectedIdx == idx;
          final isToday = _sameDay(d, DateTime.now());
          return GestureDetector(
            onTap: () => _selectDay(idx),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: 64,
              decoration: BoxDecoration(
                gradient: selected
                    ? const LinearGradient(
                        colors: [AppColors.primary, AppColors.primaryDark],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      )
                    : null,
                color: selected ? null : ThemeService.card(context),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected
                      ? AppColors.primary
                      : ThemeService.border(context),
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(isDark ? 0.25 : 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ]
                    : [
                        BoxShadow(
                          color: Colors.black.withOpacity(isDark ? 0.15 : 0.03),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _stripTitle(idx),
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? Colors.white70
                          : ThemeService.textLight(context),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${d.day}',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: selected
                          ? Colors.white
                          : ThemeService.text(context),
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 14,
                    height: 3,
                    decoration: BoxDecoration(
                      color: isToday
                          ? AppColors.gold
                          : (selected
                              ? Colors.white.withOpacity(0.7)
                              : Colors.transparent),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFilterRow(BuildContext context, bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      child: Row(
        children: [
          _filterChip(
            context,
            label: LanguageService.tr('الكل', 'All'),
            selected: !_onlyLive && !_onlyFree,
            onTap: () => setState(() {
              _onlyLive = false;
              _onlyFree = false;
            }),
          ),
          const SizedBox(width: 8),
          _filterChip(
            context,
            label: LanguageService.tr('مباشر', 'Live'),
            selected: _onlyLive,
            onTap: () => setState(() => _onlyLive = !_onlyLive),
            dotColor: const Color(0xFFE53935),
          ),
          const SizedBox(width: 8),
          _filterChip(
            context,
            label: LanguageService.tr('مفتوحة', 'Free'),
            selected: _onlyFree,
            onTap: () => setState(() => _onlyFree = !_onlyFree),
            leadingIcon: Icons.lock_open_rounded,
          ),
        ],
      ),
    );
  }

  Widget _filterChip(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
    Color? dotColor,
    IconData? leadingIcon,
  }) {
    final isDark = ThemeService.isDark.value;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withOpacity(isDark ? 0.22 : 0.13)
              : ThemeService.card(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : ThemeService.border(context),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null) ...[
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: dotColor.withOpacity(0.6), blurRadius: 4),
                  ],
                ),
              ),
              const SizedBox(width: 5),
            ],
            if (leadingIcon != null) ...[
              Icon(
                leadingIcon,
                size: 14,
                color: selected
                    ? AppColors.primary
                    : ThemeService.textLight(context),
              ),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: selected
                    ? AppColors.primary
                    : ThemeService.textLight(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, bool isDark) {
    final loading = _loading[_selectedIdx] == true;
    final error = _error[_selectedIdx];
    final raw = _cache[_selectedIdx];

    if (raw == null && loading) {
      return const _SkeletonList();
    }

    if (raw == null && error != null) {
      return _ErrorView(
        message: error,
        onRetry: () => _loadDay(_selectedIdx, force: true),
      );
    }

    final all = raw ?? const <LiveMatch>[];
    if (all.isEmpty) {
      return _EmptyDayView(
        dayLabel: _fullDateLabel(_dateFor(_selectedIdx)),
        onRefresh: () async => _loadDay(_selectedIdx, force: true),
      );
    }

    final filtered = _applyFilters(all);
    if (filtered.isEmpty) {
      String reason;
      if (_query.trim().isNotEmpty) {
        reason = LanguageService.tr(
          'لا توجد نتائج مطابقة لبحثك.',
          'No results match your search.',
        );
      } else if (_onlyLive) {
        reason = LanguageService.tr(
          'لا توجد مباريات مباشرة الآن.',
          'No live matches right now.',
        );
      } else if (_onlyFree) {
        reason = LanguageService.tr(
          'لا توجد باقات مفتوحة لهذه المباريات.',
          'No free-to-air packages for these matches.',
        );
      } else {
        reason = LanguageService.tr(
          'لا توجد نتائج مطابقة للفلاتر.',
          'No results match the filters.',
        );
      }
      return _NoResultsView(
        reason: reason,
        onReset: () {
          _searchCtrl.clear();
          setState(() {
            _query = '';
            _onlyLive = false;
            _onlyFree = false;
          });
        },
      );
    }

    final Map<String, List<LiveMatch>> grouped = {};
    for (final m in filtered) {
      grouped.putIfAbsent(m.leagueId, () => []).add(m);
    }

    final leagueKeys = grouped.keys.toList()
      ..sort((a, b) => _leaguePriority(a).compareTo(_leaguePriority(b)));

    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: ThemeService.card(context),
      onRefresh: () => _loadDay(_selectedIdx, force: true),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 100),
        itemCount: leagueKeys.length,
        itemBuilder: (_, i) {
          final lid = leagueKeys[i];
          final matches = List<LiveMatch>.from(grouped[lid]!);
          matches.sort((a, b) {
            final la = (a.status == MatchStatus.live ||
                    a.status == MatchStatus.halftime)
                ? 0
                : (a.status == MatchStatus.scheduled ? 1 : 2);
            final lb = (b.status == MatchStatus.live ||
                    b.status == MatchStatus.halftime)
                ? 0
                : (b.status == MatchStatus.scheduled ? 1 : 2);
            if (la != lb) return la.compareTo(lb);
            return a.kickoff.compareTo(b.kickoff);
          });
          return _LeagueCard(leagueId: lid, matches: matches);
        },
      ),
    );
  }
}

// ================= League Card =================

class _LeagueCard extends StatelessWidget {
  final String leagueId;
  final List<LiveMatch> matches;
  const _LeagueCard({required this.leagueId, required this.matches});

  String _formatRound(String? round) {
    if (round == null || round.isEmpty) return '';
    final n = RegExp(r'(\d+)').firstMatch(round)?.group(1);
    if (n != null) return '${LanguageService.tr('الجولة', 'Round')} $n';
    if (round.length <= 20) return round;
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final first = matches.first;
    final isDark = ThemeService.isDark.value;
    final roundText = _formatRound(first.round);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: ThemeService.card(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ThemeService.border(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.22 : 0.05),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? [
                          AppColors.primary.withOpacity(0.16),
                          AppColors.primaryDark.withOpacity(0.04),
                        ]
                      : [
                          AppColors.cardMint,
                          AppColors.primary.withOpacity(0.04),
                        ],
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkCardMint : Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.primary.withOpacity(0.25),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.12),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: first.leagueLogo.isNotEmpty
                        ? Image.network(
                            first.leagueLogo,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.emoji_events_rounded,
                              size: 20,
                              color: AppColors.primary,
                            ),
                          )
                        : const Icon(
                            Icons.emoji_events_rounded,
                            size: 20,
                            color: AppColors.primary,
                          ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          first.leagueName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: ThemeService.text(context),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            if (roundText.isNotEmpty) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withOpacity(
                                    isDark ? 0.25 : 0.13,
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  roundText,
                                  style: const TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                            ],
                            Text(
                              '${matches.length} ${LanguageService.tr('مباراة', 'matches')}',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: ThemeService.textLight(context),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              height: 1.2,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.gold.withOpacity(0.0),
                    AppColors.gold.withOpacity(isDark ? 0.45 : 0.55),
                    AppColors.gold.withOpacity(0.0),
                  ],
                ),
              ),
            ),
            ...List.generate(matches.length, (i) {
              return Column(
                children: [
                  _MatchRow(match: matches[i]),
                  if (i != matches.length - 1)
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: ThemeService.border(context).withOpacity(0.7),
                      indent: 12,
                      endIndent: 12,
                    ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }
}

// ================= Match Row =================

class _MatchRow extends StatelessWidget {
  final LiveMatch match;
  const _MatchRow({required this.match});

  String _timeLabel(DateTime dt) {
    final isEn = LanguageService.isEnglish.value;
    final h24 = dt.hour;
    final isPm = h24 >= 12;
    final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    if (isEn) return '$h12:$m ${isPm ? 'PM' : 'AM'}';
    return '$h12:$m ${isPm ? 'م' : 'ص'}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ThemeService.isDark.value;
    final isLive = match.status == MatchStatus.live ||
        match.status == MatchStatus.halftime;
    final isFinished = match.status == MatchStatus.finished;
    final text = ThemeService.text(context);
    final textL = ThemeService.textLight(context);

    final sats = match.channels.map((c) => c.satellite).toSet().toList();
    final pkgs = match.channels.map((c) => c.name).toSet().toList();

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => MatchDetailScreen(match: match)),
        );
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _team(
                    context,
                    name: match.homeTeam,
                    logo: match.homeLogo,
                    leading: false,
                  ),
                ),
                _centerBox(context, isLive, isFinished, isDark),
                Expanded(
                  child: _team(
                    context,
                    name: match.awayTeam,
                    logo: match.awayLogo,
                    leading: true,
                  ),
                ),
              ],
            ),
            if (match.goals.isNotEmpty) _goalsStrip(context, text),
            if (match.channels.isNotEmpty)
              _channelsStrip(context, text, textL, isDark, sats, pkgs),
          ],
        ),
      ),
    );
  }

  Widget _team(
    BuildContext context, {
    required String name,
    String? logo,
    required bool leading,
  }) {
    final logoWidget = Container(
      width: 34,
      height: 34,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: ThemeService.cardMint2(context).withOpacity(0.7),
        shape: BoxShape.circle,
        border: Border.all(
          color: ThemeService.border(context).withOpacity(0.5),
        ),
      ),
      child: logo != null && logo.isNotEmpty
          ? Image.network(
              logo,
              errorBuilder: (_, __, ___) => Icon(
                Icons.shield_rounded,
                size: 18,
                color: ThemeService.textLight(context),
              ),
            )
          : Icon(
              Icons.shield_rounded,
              size: 18,
              color: ThemeService.textLight(context),
            ),
    );

    final nameWidget = Flexible(
      child: Text(
        name,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: leading ? TextAlign.start : TextAlign.end,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
          color: ThemeService.text(context),
          height: 1.25,
        ),
      ),
    );

    return Row(
      mainAxisAlignment:
          leading ? MainAxisAlignment.start : MainAxisAlignment.end,
      children: leading
          ? [logoWidget, const SizedBox(width: 8), nameWidget]
          : [nameWidget, const SizedBox(width: 8), logoWidget],
    );
  }

  Widget _centerBox(
    BuildContext context,
    bool isLive,
    bool isFinished,
    bool isDark,
  ) {
    Color bg;
    Color borderC;
    Widget child;

    if (isLive) {
      final red = isDark ? const Color(0xFFFF6B6B) : AppColors.error;
      bg = red.withOpacity(isDark ? 0.14 : 0.08);
      borderC = red.withOpacity(0.35);
      child = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: red,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: red.withOpacity(0.7), blurRadius: 5),
                  ],
                ),
              ),
              const SizedBox(width: 5),
              Text(
                '${match.homeScore} - ${match.awayScore}',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: red,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            match.minute ?? LanguageService.tr('مباشر', 'Live'),
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              color: red,
            ),
          ),
        ],
      );
    } else if (isFinished) {
      bg = ThemeService.cardMint2(context);
      borderC = ThemeService.border(context);
      child = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${match.homeScore} - ${match.awayScore}',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: ThemeService.text(context),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            LanguageService.tr('انتهت', 'FT'),
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: ThemeService.textLight(context),
            ),
          ),
        ],
      );
    } else {
      bg = ThemeService.cardMint2(context);
      borderC = AppColors.primary.withOpacity(0.28);
      child = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _timeLabel(match.kickoff),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: ThemeService.text(context),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            LanguageService.tr('التوقيت', 'Kickoff'),
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w600,
              color: ThemeService.textLight(context),
            ),
          ),
        ],
      );
    }

    return Container(
      width: 86,
      padding: const EdgeInsets.symmetric(vertical: 7),
      margin: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderC),
      ),
      child: Center(child: child),
    );
  }

  Widget _goalsStrip(BuildContext context, Color text) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: ThemeService.cardMint2(context),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.sports_soccer_rounded,
            size: 12,
            color: AppColors.primary,
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              match.goals
                  .map((g) => '${g.scorer} ${g.minute}'.trim())
                  .join(' • '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: text,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _channelsStrip(
    BuildContext context,
    Color text,
    Color textL,
    bool isDark,
    List<String> sats,
    List<String> pkgs,
  ) {
    final anyFree = match.channels.any((c) => c.isFree);
    final satsPreview =
        sats.take(2).join(' • ') + (sats.length > 2 ? ' +${sats.length - 2}' : '');
    final pkgsPreview =
        pkgs.take(2).join(' • ') + (pkgs.length > 2 ? ' +${pkgs.length - 2}' : '');

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkCardMint2
            : AppColors.cardMint2.withOpacity(0.75),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: ThemeService.border(context).withOpacity(0.4),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.satellite_alt_rounded,
                size: 13,
                color: AppColors.primary,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  satsPreview,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: text,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: anyFree
                      ? AppColors.success.withOpacity(0.14)
                      : AppColors.warning.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      anyFree ? Icons.lock_open_rounded : Icons.lock_rounded,
                      size: 10.5,
                      color: anyFree ? AppColors.success : AppColors.warning,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      anyFree
                          ? LanguageService.tr('مفتوحة', 'FTA')
                          : LanguageService.tr('مشفرة', 'Enc'),
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        color: anyFree ? AppColors.success : AppColors.warning,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(
                Icons.tv_rounded,
                size: 13,
                color: AppColors.primary,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  pkgsPreview,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: textL,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ================= Skeleton =================

class _SkeletonList extends StatefulWidget {
  const _SkeletonList();
  @override
  State<_SkeletonList> createState() => _SkeletonListState();
}

class _SkeletonListState extends State<_SkeletonList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final t = 0.45 + _ctrl.value * 0.4;
        final card = ThemeService.card(context);
        final mint = ThemeService.cardMint2(context);
        final border = ThemeService.border(context);

        Widget box(double w, double h) => Container(
              width: w,
              height: h,
              decoration: BoxDecoration(
                color: mint.withOpacity(t),
                borderRadius: BorderRadius.circular(6),
              ),
            );

        Widget cardSkeleton() => Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: border),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: mint.withOpacity(t),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            box(120, 12),
                            const SizedBox(height: 6),
                            box(70, 9),
                          ],
                        ),
                      ),
                      box(54, 22),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            box(70, 12),
                            const SizedBox(width: 8),
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: mint.withOpacity(t),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 86,
                        height: 46,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          color: mint.withOpacity(t),
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: mint.withOpacity(t),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            box(70, 12),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          children: [cardSkeleton(), cardSkeleton(), cardSkeleton()],
        );
      },
    );
  }
}

// ================= Error / Empty / No Results =================

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: ThemeService.card(context),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: ThemeService.border(context)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.cloud_off_rounded,
                  color: AppColors.primary,
                  size: 32,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                LanguageService.tr('تعذر تحميل المباريات', 'Could not load matches'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: ThemeService.text(context),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: ThemeService.textLight(context),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(LanguageService.tr('إعادة المحاولة', 'Retry')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyDayView extends StatelessWidget {
  final String dayLabel;
  final Future<void> Function() onRefresh;
  const _EmptyDayView({required this.dayLabel, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: ThemeService.card(context),
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 110),
          Center(
            child: Column(
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.10),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.sports_soccer_outlined,
                    size: 42,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  LanguageService.tr(
                    'لا توجد مباريات في هذا اليوم',
                    'No matches on this day',
                  ),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: ThemeService.text(context),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  dayLabel,
                  style: TextStyle(
                    fontSize: 12,
                    color: ThemeService.textLight(context),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  LanguageService.tr(
                    'اسحب لأسفل لتحديث الجدول',
                    'Pull down to refresh',
                  ),
                  style: TextStyle(
                    fontSize: 11,
                    color: ThemeService.textLight(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NoResultsView extends StatelessWidget {
  final String reason;
  final VoidCallback onReset;
  const _NoResultsView({required this.reason, required this.onReset});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.filter_alt_off_rounded,
                size: 36,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              reason,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: ThemeService.text(context),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onReset,
              icon: const Icon(Icons.restart_alt_rounded, size: 18),
              label: Text(LanguageService.tr('مسح الفلاتر', 'Clear filters')),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
