import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/language_service.dart';
import '../../core/services/theme_service.dart';
import 'models/match_models.dart';

class MatchDetailScreen extends StatelessWidget {
  final LiveMatch match;
  const MatchDetailScreen({super.key, required this.match});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeService.bg(context),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _topBar(context)),
            SliverToBoxAdapter(child: _heroCard(context)),
            SliverToBoxAdapter(child: _channelsCard(context)),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }

  Widget _topBar(BuildContext context) {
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
              icon: Icon(Icons.arrow_back_ios_new, color: ThemeService.text(context), size: 18),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          const Spacer(),
          Text('Fazlaka', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: ThemeService.text(context))),
          const Spacer(),
          const SizedBox(width: 40),
        ],
      ),
    );
  }

  Widget _heroCard(BuildContext context) {
    final m = match;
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
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.emoji_events, color: AppColors.gold, size: 15),
                    const SizedBox(width: 6),
                    Text(m.leagueName, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: isLive ? Colors.red.shade700 : Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isLive ? 'مباشر ${m.minute ?? ''}' : (m.status == MatchStatus.finished ? 'انتهت' : '${m.kickoff.hour.toString().padLeft(2, '0')}:${m.kickoff.minute.toString().padLeft(2, '0')}'),
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _teamHero(m.homeTeam, m.homeLogo)),
              Text(
                m.status == MatchStatus.scheduled ? 'VS' : '${m.homeScore} : ${m.awayScore}',
                style: const TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.w900),
              ),
              Expanded(child: _teamHero(m.awayTeam, m.awayLogo)),
            ],
          ),
          if (m.goals.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(10)),
              child: Text(
                m.goals.map((g) => '${g.scorer} ${g.minute}').join(' • '),
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
            ),
          ],
          if (m.venue != null) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.stadium_outlined, color: Colors.white70, size: 14),
                const SizedBox(width: 5),
                Flexible(child: Text(m.venue!, style: const TextStyle(color: Colors.white, fontSize: 11), overflow: TextOverflow.ellipsis)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _teamHero(String name, String? logo) => Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24),
            ),
            child: logo != null && logo.isNotEmpty
                ? Padding(padding: const EdgeInsets.all(8), child: Image.network(logo, errorBuilder: (_, __, ___) => const Icon(Icons.shield, color: Colors.white, size: 30)))
                : const Icon(Icons.shield, color: Colors.white, size: 30),
          ),
          const SizedBox(height: 8),
          Text(name, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
        ],
      );

  Widget _channelsCard(BuildContext context) {
    final text = ThemeService.text(context);
    final textL = ThemeService.textLight(context);
    final border = ThemeService.border(context);
    final channels = match.channels;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ThemeService.card(context),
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
                decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.tv, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(LanguageService.tr('الماتش ده يتذاع فين؟', 'Where to watch?'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: text)),
                    Text('على كل الأقمار والباقات', style: TextStyle(fontSize: 11, color: textL)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(color: border, height: 1),
          ...List.generate(channels.length, (i) {
            final ch = channels[i];
            final logoColor = ch.logoColor ?? const Color(0xFF0B3D3A);
            final logoText = ch.logoText ?? ch.name;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(color: logoColor, shape: BoxShape.circle),
                        child: Center(
                          child: Text(
                            logoText,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900, height: 1.1),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${ch.satellite} • ${ch.position}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: text)),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(color: logoColor.withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
                              child: Text('باقة ${ch.name}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: logoColor)),
                            ),
                            if (ch.channels.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(ch.channels.join(' • '), style: TextStyle(fontSize: 11, color: textL, height: 1.3)),
                            ],
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color: ch.isFree ? AppColors.success.withOpacity(0.15) : AppColors.warning.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          ch.isFree ? 'مفتوحة' : 'مشفرة',
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: ch.isFree ? AppColors.success : AppColors.warning),
                        ),
                      ),
                    ],
                  ),
                ),
                if (i != channels.length - 1) Divider(color: border, height: 1),
              ],
            );
          }),
        ],
      ),
    );
  }
}
