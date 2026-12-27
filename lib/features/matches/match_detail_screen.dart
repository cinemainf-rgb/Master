import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/language_service.dart';
import '../../core/services/theme_service.dart';
import 'models/match_models.dart';

class MatchDetailScreen extends StatefulWidget {
  final LiveMatch match;
  const MatchDetailScreen({super.key, required this.match});
  @override
  State<MatchDetailScreen> createState() => _MatchDetailScreenState();
}

class _MatchDetailScreenState extends State<MatchDetailScreen> {
  int _selectedTeam = 0; // 0 = home, 1 = away

  @override
  Widget build(BuildContext context) {
    final bg = ThemeService.bg(context);
    final text = ThemeService.text(context);

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _topBar(context, text)),
            SliverToBoxAdapter(child: _heroCard(context)),
            SliverToBoxAdapter(child: _channelsCard(context)),
            SliverToBoxAdapter(child: _lineupCard(context)),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }

  // ===== الهيدر =====
  Widget _topBar(BuildContext context, Color text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: ThemeService.card(context),
              shape: BoxShape.circle,
              border: Border.all(color: ThemeService.border(context)),
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              icon: Icon(Icons.arrow_back_ios_new, color: text, size: 18),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          const Spacer(),
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryDark],
                  ),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 6),
              Text('Fazlaka', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: text)),
            ],
          ),
          const Spacer(),
          const SizedBox(width: 40),
        ],
      ),
    );
  }

  // ===== بطاقة الماتش (Hero) =====
  Widget _heroCard(BuildContext context) {
    final m = widget.match;
    final isLive = m.status == MatchStatus.live || m.status == MatchStatus.halftime;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [Color(0xFF072B2E), Color(0xFF0D4A49), Color(0xFF12716B)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF072B2E).withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // شريط الدوري + الحالة
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white24),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.emoji_events, color: AppColors.gold, size: 15),
                    const SizedBox(width: 6),
                    Text(
                      m.leagueName,
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (isLive)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.red.shade700,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${LanguageService.tr('مباشر', 'Live')} ${m.minute ?? ''}',
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${m.kickoff.hour.toString().padLeft(2, '0')}:${m.kickoff.minute.toString().padLeft(2, '0')}',
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // الفريقين والنتيجة
          Row(
            children: [
              Expanded(child: _teamHero(m.homeTeam, m.homeLogo)),
              Column(
                children: [
                  Text(
                    m.status == MatchStatus.scheduled
                        ? '- : -'
                        : '${m.homeScore} : ${m.awayScore}',
                    style: const TextStyle(color: Colors.white, fontSize: 44, fontWeight: FontWeight.w900),
                  ),
                  if (m.goals.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        m.goals.map((g) => "${g.scorer} ${g.minute}").join(' • '),
                        style: const TextStyle(color: Colors.white70, fontSize: 10),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
              Expanded(child: _teamHero(m.awayTeam, m.awayLogo)),
            ],
          ),
          const SizedBox(height: 16),

          // معلومات
          Row(
            children: [
              if (m.round != null)
                Expanded(
                  child: _infoChip(
                    Icons.sports_outlined,
                    '${LanguageService.tr('الجولة', 'Round')} ${m.round}',
                  ),
                ),
              const SizedBox(width: 6),
              if (m.venue != null)
                Expanded(child: _infoChip(Icons.stadium_outlined, m.venue!)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _teamHero(String name, String? logo) => Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24),
            ),
            child: logo != null && logo.isNotEmpty
                ? Padding(
                    padding: const EdgeInsets.all(8),
                    child: Image.network(
                      logo,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.shield, color: Colors.white, size: 30),
                    ),
                  )
                : const Icon(Icons.shield, color: Colors.white, size: 30),
          ),
          const SizedBox(height: 8),
          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      );

  Widget _infoChip(IconData icon, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white70, size: 13),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                text,
                style: const TextStyle(color: Colors.white, fontSize: 10),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );

  // ===== كارت القنوات =====
  Widget _channelsCard(BuildContext context) {
    final card = ThemeService.card(context);
    final text = ThemeService.text(context);
    final textL = ThemeService.textLight(context);
    final border = ThemeService.border(context);
    final channels = widget.match.channels;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.tv, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      LanguageService.tr('القنوات الناقلة للماتش ده', 'Broadcast Channels'),
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: text),
                    ),
                    Text(
                      LanguageService.tr('شاهد المباراة عبر القنوات التالية', 'Watch on these channels'),
                      style: TextStyle(fontSize: 11, color: textL),
                    ),
                  ],
                ),
              ),
              if (channels.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${channels.length} ${LanguageService.tr('قنوات', 'ch')}',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(color: border, height: 1),
          if (channels.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  LanguageService.tr('لم يتم رصد قنوات ناقلة لهذا الماتش', 'No channels yet'),
                  style: TextStyle(color: textL, fontSize: 12),
                ),
              ),
            )
          else
            ...List.generate(channels.length, (i) {
              final ch = channels[i];
              final logoColor = ch.logoColor ?? const Color(0xFF0B3D3A);
              final logoText = ch.logoText ??
                  ch.name.substring(0, ch.name.length > 4 ? 4 : ch.name.length);
              return Column(
                children: [
                  InkWell(
                    onTap: () => _showChannelDetails(ch),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: logoColor,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: logoColor.withOpacity(0.35),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                logoText,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  height: 1.1,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ch.name,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: text,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    Icon(Icons.satellite_alt, size: 13, color: textL),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        '${ch.satellite} • ${ch.position}',
                                        style: TextStyle(fontSize: 11, color: textL),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                            decoration: BoxDecoration(
                              color: ch.isFree
                                  ? AppColors.success.withOpacity(0.15)
                                  : AppColors.warning.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  ch.isFree ? Icons.lock_open_rounded : Icons.lock_rounded,
                                  size: 13,
                                  color: ch.isFree ? AppColors.success : AppColors.warning,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  ch.isFree
                                      ? LanguageService.tr('مفتوحة', 'FTA')
                                      : LanguageService.tr('مشفرة', 'Enc'),
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: ch.isFree ? AppColors.success : AppColors.warning,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (i != channels.length - 1) Divider(color: border, height: 1),
                ],
              );
            }),
          if (channels.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: ThemeService.cardMint2(context),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, size: 14, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      LanguageService.tr('اضغط على القناة لعرض الترددات', 'Tap channel for frequencies'),
                      style: TextStyle(fontSize: 10, color: text.withOpacity(0.85)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ===== Bottom Sheet تفاصيل القناة =====
  void _showChannelDetails(MatchChannel ch) {
    final logoColor = ch.logoColor ?? const Color(0xFF0B3D3A);
    final logoText = ch.logoText ??
        ch.name.substring(0, ch.name.length > 4 ? 4 : ch.name.length);

    showModalBottomSheet(
      context: context,
      backgroundColor: ThemeService.card(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: ThemeService.border(context),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: logoColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: logoColor.withOpacity(0.4),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  logoText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    height: 1.1,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              ch.name,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: ThemeService.text(context),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${ch.satellite} • ${ch.position}',
              style: TextStyle(fontSize: 12, color: ThemeService.textLight(context)),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: ch.isFree
                    ? AppColors.success.withOpacity(0.15)
                    : AppColors.warning.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                ch.isFree
                    ? LanguageService.tr('قناة مفتوحة', 'Free to air')
                    : LanguageService.tr('قناة مشفرة', 'Encrypted'),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: ch.isFree ? AppColors.success : AppColors.warning,
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (ch.frequency != null) _row('Frequency', ch.frequency!),
            if (ch.polarity != null) _row('Polarity', ch.polarity!),
            if (ch.symbolRate != null) _row('Symbol Rate', ch.symbolRate!),
            if (ch.quality != null) _row('Quality', ch.quality!),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  final freq =
                      '${ch.frequency ?? ''} ${ch.polarity ?? ''} ${ch.symbolRate ?? ''}'.trim();
                  Clipboard.setData(ClipboardData(text: freq));
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(LanguageService.tr('تم نسخ التردد', 'Frequency copied')),
                      backgroundColor: AppColors.primary,
                    ),
                  );
                },
                icon: const Icon(Icons.copy, size: 16),
                label: Text(LanguageService.tr('نسخ التردد', 'Copy Frequency')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Text(
                k,
                style: TextStyle(color: ThemeService.textLight(context), fontSize: 12),
              ),
            ),
            Text(
              v,
              style: TextStyle(
                color: ThemeService.text(context),
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );

  // ===== كارت التشكيل =====
  Widget _lineupCard(BuildContext context) {
    final m = widget.match;
    final homeL = m.homeLineup;
    final awayL = m.awayLineup;
    final activeLineup = _selectedTeam == 0 ? homeL : awayL;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ThemeService.card(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ThemeService.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.groups, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    LanguageService.tr('التشكيل الأساسي', 'Lineups'),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: ThemeService.text(context),
                    ),
                  ),
                  Text(
                    LanguageService.tr('تشكيلة الفريقين للمباراة', 'Both teams formation'),
                    style: TextStyle(
                      fontSize: 11,
                      color: ThemeService.textLight(context),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (homeL == null && awayL == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  LanguageService.tr('التشكيل لم يُعلن بعد', 'Lineups not announced yet'),
                  style: TextStyle(color: ThemeService.textLight(context), fontSize: 12),
                ),
              ),
            )
          else ...[
            // التبديل بين الفريقين
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: ThemeService.cardMint2(context),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(child: _teamTab(m.homeTeam, 0, homeL != null)),
                  Expanded(child: _teamTab(m.awayTeam, 1, awayL != null)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (activeLineup != null) _pitch(activeLineup),
          ],
        ],
      ),
    );
  }

  Widget _teamTab(String title, int idx, bool enabled) {
    final selected = _selectedTeam == idx;
    return GestureDetector(
      onTap: enabled ? () => setState(() => _selectedTeam = idx) : null,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0B3D3A) : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Center(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: selected ? Colors.white : ThemeService.textLight(context),
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }

  Widget _pitch(TeamLineup lineup) {
    return AspectRatio(
      aspectRatio: 0.78,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(
            colors: [Color(0xFF00796B), Color(0xFF00B8A9), Color(0xFF00796B)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: LayoutBuilder(
          builder: (context, c) {
            return Stack(
              children: [
                Positioned.fill(child: CustomPaint(painter: _PitchPainter())),
                ...lineup.players.map((p) {
                  return Positioned(
                    left: p.x * c.maxWidth - 22,
                    top: p.y * c.maxHeight - 30,
                    child: _player(p),
                  );
                }),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _player(LineupPlayer p) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: p.isGoalkeeper ? const Color(0xFFFFB300) : const Color(0xFF0B3D3A),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: const [
              BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 3)),
            ],
          ),
          child: Center(
            child: p.isGoalkeeper
                ? const Icon(Icons.sports_soccer, color: Colors.white, size: 16)
                : Text(
                    p.number ?? '',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 3),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          decoration: BoxDecoration(
            color: const Color(0xFF072B2E).withOpacity(0.85),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            p.name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 8,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

// ===== رسم الملعب =====
class _PitchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withOpacity(0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final rect = Rect.fromLTWH(8, 8, size.width - 16, size.height - 16);
    canvas.drawRect(rect, p);

    final midY = size.height / 2;
    canvas.drawLine(Offset(8, midY), Offset(size.width - 8, midY), p);
    canvas.drawCircle(Offset(size.width / 2, midY), size.width * 0.14, p);

    final boxW = size.width * 0.5, boxH = size.height * 0.14;
    canvas.drawRect(Rect.fromLTWH((size.width - boxW) / 2, 8, boxW, boxH), p);
    canvas.drawRect(
      Rect.fromLTWH((size.width - boxW) / 2, size.height - 8 - boxH, boxW, boxH),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
