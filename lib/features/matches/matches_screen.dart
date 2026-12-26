import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'matches_data.dart';
import 'matches_service.dart';

const _primary = Color(0xFF00B8A9);
const _petrol = Color(0xFF0B3D3A);
const _bg = Color(0xFFF0FDF9);
const _mint = Color(0xFFCFF7EC);
const _gold = Color(0xFFD4AF37);

class _MatchNotifications {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static const _key = 'match_alert_ids';

  static Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _plugin.initialize(settings);
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    await android?.requestExactAlarmsPermission();
    _ready = true;
  }

  static Future<Set<String>> savedIds() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_key) ?? []).toSet();
  }

  static int _notifId(String matchId) => matchId.hashCode & 0x7fffffff;

  static Future<bool> toggle(MatchItem m) async {
    await _init();
    final prefs = await SharedPreferences.getInstance();
    final ids = (prefs.getStringList(_key) ?? []).toSet();

    if (ids.contains(m.id)) {
      ids.remove(m.id);
      await prefs.setStringList(_key, ids.toList());
      await _plugin.cancel(_notifId(m.id));
      return false;
    }

    final when = m.kickoff.subtract(const Duration(minutes: 15));
    if (when.isBefore(DateTime.now())) return false;

    await _plugin.zonedSchedule(
      _notifId(m.id),
      'الماتش قرب يبدأ',
      '${m.home} × ${m.away} - ${m.leagueName}',
      tz.TZDateTime.from(when, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'matches_alerts',
          'تنبيهات المباريات',
          channelDescription: 'تنبيه قبل بداية المباراة بـ15 دقيقة',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );

    ids.add(m.id);
    await prefs.setStringList(_key, ids.toList());
    return true;
  }
}

class MatchesScreen extends StatefulWidget {
  const MatchesScreen({super.key});
  @override
  State<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends State<MatchesScreen> {
  DateTime _day = DateTime.now();
  List<MatchItem> _matches = [];
  Set<String> _alerts = {};
  bool _loading = true;
  bool _liveOnly = false;
  String _query = '';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (mounted && _isToday) _load(silent: true);
    });
  }

  @override
  void dispose() { _timer?.cancel(); super.dispose(); }

  bool get _isToday {
    final n = DateTime.now();
    return _day.year == n.year && _day.month == n.month && _day.day == n.day;
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    final m = await MatchesService.fetchDay(_day);
    final a = await _MatchNotifications.savedIds();
    if (!mounted) return;
    setState(() { _matches = m; _alerts = a; _loading = false; });
  }

  List<MatchItem> get _shown => _matches.where((m) {
        if (_liveOnly && !m.isLive) return false;
        if (_query.isEmpty) return true;
        final q = _query.toLowerCase();
        return m.home.toLowerCase().contains(q) ||
            m.away.toLowerCase().contains(q) ||
            m.leagueName.contains(_query);
      }).toList();

  String _arabicDate(DateTime d) {
    const days = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
    const months = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
      'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
    return '${days[d.weekday - 1]} ${d.day} ${months[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final grouped = <String, List<MatchItem>>{};
    for (final m in _shown) {
      grouped.putIfAbsent(m.leagueName, () => []).add(m);
    }
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _petrol,
          foregroundColor: Colors.white,
          title: const Text('المباريات والقنوات الناقلة'),
          actions: [
            IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
          ],
        ),
        body: Column(children: [
          _dateBar(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(children: [
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() => _query = v.trim()),
                  decoration: InputDecoration(
                    hintText: 'دور على فريق أو بطولة',
                    prefixIcon: const Icon(Icons.search),
                    filled: true, fillColor: _mint,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('لايف بس'),
                selected: _liveOnly,
                selectedColor: _primary,
                onSelected: (v) => setState(() => _liveOnly = v),
              ),
            ]),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: _primary))
                : _shown.isEmpty
                    ? const Center(child: Text('مفيش ماتشات في اليوم ده'))
                    : ListView(
                        padding: const EdgeInsets.all(12),
                        children: [
                          for (final e in grouped.entries) ...[
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(e.key,
                                  style: const TextStyle(
                                      fontSize: 17, fontWeight: FontWeight.bold, color: _petrol)),
                            ),
                            ...e.value.map(_matchCard),
                          ],
                        ],
                      ),
          ),
        ]),
      ),
    );
  }

  Widget _dateBar() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: () { _day = _day.subtract(const Duration(days: 1)); _load(); },
        ),
        Text(_arabicDate(_day),
            style: const TextStyle(fontWeight: FontWeight.bold, color: _petrol)),
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () { _day = _day.add(const Duration(days: 1)); _load(); },
        ),
      ]),
    );
  }

  Widget _matchCard(MatchItem m) {
    final time = DateFormat('h:mm a').format(m.kickoff);
    final hasAlert = _alerts.contains(m.id);
    return Card(
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        onTap: () => _details(m),
        title: Text('${m.home} × ${m.away}',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(m.isLive
            ? 'لايف ${m.clock} - ${m.homeScore ?? 0} : ${m.awayScore ?? 0}'
            : m.isFinished
                ? 'انتهت ${m.homeScore ?? 0} : ${m.awayScore ?? 0}'
                : time),
        leading: m.isLive
            ? const Icon(Icons.circle, color: Colors.red, size: 14)
            : const Icon(Icons.sports_soccer, color: _primary),
        trailing: IconButton(
          icon: Icon(hasAlert ? Icons.notifications_active : Icons.notifications_none,
              color: hasAlert ? _gold : _petrol),
          onPressed: m.isFinished || m.isLive
              ? null
              : () async {
                  final on = await _MatchNotifications.toggle(m);
                  if (!mounted) return;
                  setState(() {
                    if (on) { _alerts.add(m.id); } else { _alerts.remove(m.id); }
                  });
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(on ? 'التنبيه اتفعل قبل الماتش بـ15 دقيقة' : 'التنبيه اتلغى')));
                },
        ),
      ),
    );
  }

  void _details(MatchItem m) {
    final channels = channelsFor(m.group);
    final freeCount = channels.where((c) => c.free).length;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _bg,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: DraggableScrollableSheet(
          expand: false, initialChildSize: 0.85,
          builder: (_, controller) => ListView(
            controller: controller,
            padding: const EdgeInsets.all(16),
            children: [
              Text('${m.home} × ${m.away}',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _petrol)),
              Text('${m.leagueName} - ${DateFormat('h:mm a').format(m.kickoff)}'),
              if (m.isLive || m.isFinished)
                Text('النتيجة ${m.homeScore ?? 0} : ${m.awayScore ?? 0} ${m.isLive ? m.clock : ''}',
                    style: const TextStyle(fontSize: 18, color: Colors.red)),
              const SizedBox(height: 14),
              Text('القنوات الناقلة (${channels.length} قناة - $freeCount مفتوحة)',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: _petrol)),
              ...channels.map((c) => ListTile(
                    dense: true,
                    leading: Icon(c.free ? Icons.lock_open : Icons.lock,
                        color: c.free ? _primary : _gold),
                    title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(c.sat),
                    trailing: Text(c.free ? 'مفتوحة' : 'مشفرة',
                        style: TextStyle(
                            color: c.free ? _primary : Colors.red,
                            fontWeight: FontWeight.bold)),
                  )),
              const SizedBox(height: 14),
              const Text('التشكيل الأساسي',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: _petrol)),
              FutureBuilder<Map<String, List<String>>>(
                future: MatchesService.fetchLineup(m),
                builder: (_, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator(color: _primary)),
                    );
                  }
                  final data = snap.data ?? {};
                  if (data.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('التشكيل لسه منزلش للماتش ده'),
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final e in data.entries) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 10, bottom: 4),
                          child: Text(e.key,
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                        ...e.value.map((p) => Text('• $p')),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
