import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/mikrotik_service.dart';
import '../../core/services/printer_service.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/secure_storage_service.dart';
import '../../core/services/theme_service.dart';
import '../../data/models/net_card.dart';

class NetworkScreen extends StatefulWidget {
  const NetworkScreen({super.key});
  @override
  State<NetworkScreen> createState() => _NetworkScreenState();
}

class _NetworkScreenState extends State<NetworkScreen> with SingleTickerProviderStateMixin {
  bool _isConnected = false;
  bool _isLoading = false;
  String _connectionMsg = '';

  final _hostCtrl = TextEditingController(text: '10.10.10.1');
  final _userCtrl = TextEditingController(text: 'admin');
  final _passCtrl = TextEditingController();

  String _profile = '20';
  int _count = 1;
  List<String> _created = [];
  String _msg = '';
  bool _busy = false;

  bool _isCustom = false;
  final _customPriceCtrl = TextEditingController();
  final _customQuotaCtrl = TextEditingController();
  final _customDaysCtrl = TextEditingController();
  String _lastPrice = '20';
  String _lastQuota = '2';
  String _lastDays = '3';

  List<Map<String, dynamic>> _activeUsers = [];
  List<Map<String, dynamic>> _allUsers = [];

  String _searchQuery = '';
  String _healthText = 'CPU: --';
  Timer? _routerTimer;
  bool _wasDisconnected = false;
  final _player = AudioPlayer();

  late AnimationController _anim;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat(reverse: true);
    _tabController = TabController(length: 3, vsync: this, initialIndex: 2);
    _loadSavedCredentials();
  }

  @override
  void dispose() {
    _anim.dispose();
    _tabController.dispose();
    _routerTimer?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<bool> _onWillPop() async {
    if (_isConnected) {
      await _logout();
      if (mounted) Navigator.pop(context);
      return false;
    }
    return true;
  }

  Widget _bg() {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) {
        return Stack(children: [
          Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppColors.cardMint2, AppColors.background, AppColors.cardMint]))),
          Positioned(top: 40 + _anim.value * 18, right: -30, child: _bubble(110, AppColors.primary.withOpacity(0.14))),
          Positioned(top: 220 - _anim.value * 22, left: -20, child: _bubble(80, Colors.white.withOpacity(0.35))),
          Positioned(bottom: 120 + _anim.value * 16, right: 40, child: _bubble(56, AppColors.primary.withOpacity(0.12))),
          Positioned(bottom: 40 - _anim.value * 10, left: 60, child: _bubble(36, AppColors.primary.withOpacity(0.18))),
        ]);
      },
    );
  }

  Widget _bubble(double s, Color c) => Container(width: s, height: s, decoration: BoxDecoration(color: c, shape: BoxShape.circle));

  BoxDecoration _glass({Color? color}) => BoxDecoration(
    color: color ?? AppColors.cardMint2,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: AppColors.primary.withOpacity(0.25)),
    boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.12), blurRadius: 18, offset: const Offset(0, 8))],
  );

  InputDecoration _field(String label, {IconData? icon}) => InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: AppColors.petrolSoft, fontWeight: FontWeight.bold),
    prefixIcon: icon != null ? Icon(icon, color: AppColors.primaryDark) : null,
    filled: true,
    fillColor: Colors.white.withOpacity(0.65),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.primary.withOpacity(0.35))),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.primary.withOpacity(0.35))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primaryDark, width: 1.6)),
  );

  Future<void> _playCardSound() async {
    try { await _player.play(AssetSource('sounds/success.mp3')); } catch (_) {}
  }

  Future<void> _fetchHealth() async {
    if (!_isConnected) return;
    try {
      final res = await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/system/resource/print');
      final cpu = res.isNotEmpty ? '${res.first['cpu-load'] ?? '--'}%' : '--';
      if (mounted) setState(() => _healthText = 'CPU: $cpu');
    } catch (_) {}
  }

  void _startRouterWatch() {
    _routerTimer?.cancel();
    _routerTimer = Timer.periodic(const Duration(seconds: 60), (_) async {
      if (!_isConnected || !mounted) return;
      try {
        await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/system/resource/print');
        _wasDisconnected = false;
      } catch (_) {
        if (!_wasDisconnected && mounted) {
          _wasDisconnected = true;
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('الراوتر فصل!', 'Router disconnected!')), backgroundColor: Colors.red));
        }
      }
    });
  }

  Map<String, dynamic> _cardRemaining(Map<String, dynamic> u) {
    final limitBytes = double.tryParse('${u['limit-bytes-total'] ?? 0}') ?? 0;
    final bytesOut = double.tryParse('${u['bytes-out'] ?? 0}') ?? 0;
    final bytesIn = double.tryParse('${u['bytes-in'] ?? 0}') ?? 0;
    final used = bytesIn + bytesOut;
    final remainingGB = limitBytes > 0 ? (limitBytes - used) / 1073741824 : 0.0;
    final limitUptime = _parseUptime('${u['limit-uptime'] ?? ''}');
    final uptime = _parseUptime('${u['uptime'] ?? ''}');
    final remainingDays = limitUptime > 0 ? ((limitUptime - uptime) / 86400).ceil() : 0;
    return {'remainingGB': remainingGB < 0 ? 0.0 : remainingGB, 'usedGB': used / 1073741824, 'remainingDays': remainingDays < 0 ? 0 : remainingDays};
  }

  int _parseUptime(String s) {
    if (s.isEmpty) return 0;
    int total = 0;
    for (final m in RegExp(r'(\d+)([dhms])').allMatches(s)) {
      final v = int.parse(m.group(1)!);
      if (m.group(2) == 'd') total += v * 86400;
      if (m.group(2) == 'h') total += v * 3600;
      if (m.group(2) == 'm') total += v * 60;
      if (m.group(2) == 's') total += v;
    }
    return total;
  }

  Future<void> _shareCardWhatsApp({required String number, required String price, required String quota, required String validity}) async {
    final msg = 'Fazlaka Wifi\n${LanguageService.tr('رقم الكارت', 'Card No')}: $number\n${LanguageService.tr('السعر', 'Price')}: $price\n${LanguageService.tr('الباقة', 'Quota')}: $quota\n${LanguageService.tr('الصلاحية', 'Validity')}: $validity';
    try {
      await Share.share(msg);
    } catch (_) {
      final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(msg)}');
      if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _showCardDetails(Map<String, dynamic> u) {
    final name = '${u['name'] ?? ''}';
    final r = _cardRemaining(u);
    final price = name.isNotEmpty ? _priceForCard(u) : '';
    showDialog(context: context, builder: (_) => AlertDialog(
      backgroundColor: AppColors.cardMint2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text('${LanguageService.tr('كارت', 'Card')} $name', style: const TextStyle(color: AppColors.textDark)),
      content: Text('${LanguageService.tr('فاضل', 'Remaining')}: ${(r['remainingGB'] as double).toStringAsFixed(2)} GB\n${LanguageService.tr('فاضل', 'Remaining')}: ${r['remainingDays']} ${LanguageService.tr('يوم', 'days')}\n${LanguageService.tr('استهلك', 'Used')}: ${(r['usedGB'] as double).toStringAsFixed(2)} GB', style: const TextStyle(color: AppColors.petrolSoft)),
      actions: [
        TextButton(onPressed: () { Navigator.pop(context); _shareCardWhatsApp(number: name, price: price, quota: '${_quotaForCard(u)}GB', validity: '${_daysForCard(u)} ${LanguageService.tr('يوم', 'days')}'); }, child: Text(LanguageService.tr('واتساب', 'WhatsApp'))),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(LanguageService.tr('تمام', 'OK'))),
      ],
    ));
  }

  String _priceForCard(Map<String, dynamic> u) {
    final p = '${u['profile'] ?? ''}';
    if (p == '20' || p == '50' || p == '100' || p == '200') return p;
    return '';
  }
  String _quotaForCard(Map<String, dynamic> u) {
    final limit = double.tryParse('${u['limit-bytes-total'] ?? 0}') ?? 0;
    if (limit > 0) return (limit / 1073741824).toStringAsFixed(0);
    return '';
  }
  int _daysForCard(Map<String, dynamic> u) {
    final up = _parseUptime('${u['limit-uptime'] ?? ''}');
    return up > 0 ? (up / 86400).ceil() : 0;
  }

  Future<void> _disconnectAll() async {
    final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
      backgroundColor: AppColors.cardMint2,
      title: Text(LanguageService.tr('فصل الكل؟', 'Disconnect all?'), style: const TextStyle(color: AppColors.textDark)),
      content: Text(LanguageService.tr('هتفصل كل المتصلين دلوقتي', 'All active users will be disconnected'), style: const TextStyle(color: AppColors.petrolSoft)),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: Text(LanguageService.tr('لا', 'No'))), TextButton(onPressed: () => Navigator.pop(context, true), child: Text(LanguageService.tr('اه افصل', 'Yes'), style: const TextStyle(color: Colors.red)))],
    ));
    if (ok != true) return;
    for (final u in List.of(_activeUsers)) {
      final id = u['.id']?.toString() ?? '';
      if (id.isNotEmpty) {
        try { await MikrotikService().kickUser(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, id); } catch (_) {}
      }
    }
    _fetchData();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('تم فصل الكل', 'All disconnected'))));
  }

  Future<void> _rebootRouter() async {
    final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
      backgroundColor: AppColors.cardMint2,
      title: Text(LanguageService.tr('إعادة تشغيل الراوتر؟', 'Reboot router?'), style: const TextStyle(color: AppColors.textDark)),
      content: Text(LanguageService.tr('الراوتر هيفصل دقيقتين ويرجع', 'Router will be back in 2 minutes'), style: const TextStyle(color: AppColors.petrolSoft)),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: Text(LanguageService.tr('لا', 'No'))), TextButton(onPressed: () => Navigator.pop(context, true), child: Text(LanguageService.tr('اه', 'Yes'), style: const TextStyle(color: Colors.orange)))],
    ));
    if (ok != true) return;
    try {
      await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/system/reboot');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('جارى إعادة التشغيل...', 'Rebooting...'))));
    } catch (_) {}
  }

  Future<void> _loadSavedCredentials() async {
    final sp = await SharedPreferences.getInstance();
    _hostCtrl.text = sp.getString('router_host') ?? '10.10.10.1';
    _userCtrl.text = sp.getString('router_user') ?? 'admin';
    _passCtrl.text = (await SecureStorageService.readRouterPass()) ?? '';
    if (mounted) setState(() {});
  }

  Future<void> _saveCredentials() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString('router_host', _hostCtrl.text.trim());
    await sp.setString('router_user', _userCtrl.text.trim());
    await SecureStorageService.saveRouterPass(_passCtrl.text);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('تم حفظ البيانات ✅', 'Saved ✅')), backgroundColor: AppColors.success));
  }

  Future<void> _doLogin() async {
    setState(() { _isLoading = true; _connectionMsg = LanguageService.tr('جاري الاتصال بالراوتر...', 'Connecting to router...'); });
    try {
      await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/ip/hotspot/user/print');
      if (!mounted) return;
      setState(() { _isConnected = true; _isLoading = false; _connectionMsg = ''; });
      _fetchData();
      _fetchHealth();
      _startRouterWatch();
      PrinterService.autoConnect().then((_) { if (mounted) setState(() {}); });
    } catch (e) {
      if (mounted) setState(() { _isLoading = false; _connectionMsg = LanguageService.tr('تعذر الاتصال، تأكد من الـ IP والباسورد', 'Connection failed, check IP & password'); });
    }
  }

  Future<void> _logout() async {
    _routerTimer?.cancel();
    await SecureStorageService.deleteRouterPass();
    if (!mounted) return;
    setState(() {
      _isConnected = false;
      _passCtrl.clear();
      _activeUsers.clear();
      _allUsers.clear();
    });
  }

  Future<void> _fetchData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final active = await MikrotikService().getActiveUsers(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text);
      final all = await MikrotikService().getAllUsers(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text);
      if (mounted) {
        setState(() {
          _activeUsers = active;
          _allUsers = all;
        });
      }
      _fetchHealth();
    } catch (e) {
      debugPrint('Fetch error: $e');
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _deleteExpired() async {
    setState(() => _isLoading = true);
    int deleted = 0;
    for (var user in _allUsers) {
      final isDisabled = (user['disabled'] ?? 'false') == 'true';
      final id = user['.id']?.toString() ?? '';
      if (isDisabled && id.isNotEmpty) {
        try {
          await MikrotikService().removeUser(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, id);
          deleted++;
        } catch (_) {}
      }
    }
    await _fetchData();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${LanguageService.tr('تم حذف', 'Deleted')} $deleted ${LanguageService.tr('كارت منتهي ✅', 'expired cards ✅')}'), backgroundColor: AppColors.success));
  }

  Widget _buildLoginView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.18), shape: BoxShape.circle, border: Border.all(color: AppColors.primary.withOpacity(0.4))),
            child: const Icon(Icons.router, size: 64, color: AppColors.primaryDark),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: _glass(),
            child: Column(children: [
              TextField(controller: _hostCtrl, decoration: _field('Server IP', icon: Icons.language)),
              const SizedBox(height: 16),
              TextField(controller: _userCtrl, decoration: _field(LanguageService.tr('اسم المستخدم', 'Username'), icon: Icons.person)),
              const SizedBox(height: 16),
              TextField(controller: _passCtrl, obscureText: true, decoration: _field(LanguageService.tr('كلمة السر', 'Password'), icon: Icons.lock)),
            ]),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity, height: 54,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              onPressed: _isLoading ? null : _doLogin,
              child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : Text(LanguageService.tr('دخول / CONNECT', 'CONNECT'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity, height: 50,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.primaryDark), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              onPressed: _saveCredentials,
              icon: const Icon(Icons.save, color: AppColors.primaryDark),
              label: Text(LanguageService.tr('حفظ البيانات', 'Save Credentials'), style: const TextStyle(color: AppColors.textDark, fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
          if (_connectionMsg.isNotEmpty) Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(_connectionMsg, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildMainView() {
    final tabs = [
      Tab(text: LanguageService.tr('المتصلين الآن', 'Active Now')),
      Tab(text: LanguageService.tr('كل الكروت', 'All Cards')),
      Tab(text: LanguageService.tr('إنشاء كروت', 'Create Cards')),
    ];
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          padding: const EdgeInsets.all(14),
          decoration: _glass(),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(Icons.thermostat, size: 20, color: AppColors.primaryDark),
                  const SizedBox(width: 6),
                  Expanded(child: Text(_healthText, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textDark))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.18), borderRadius: BorderRadius.circular(20)),
                    child: Text('${LanguageService.tr('متصل', 'Active')}: ${_activeUsers.length}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textDark)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _miniBtn(Icons.refresh, LanguageService.tr('تحديث', 'Refresh'), AppColors.primaryDark, _fetchHealth)),
                  const SizedBox(width: 8),
                  Expanded(child: _miniBtn(Icons.power_off, LanguageService.tr('فصل الكل', 'Disconnect All'), Colors.red, _disconnectAll)),
                  const SizedBox(width: 8),
                  Expanded(child: _miniBtn(Icons.restart_alt, LanguageService.tr('ريستارت', 'Reboot'), Colors.orange, _rebootRouter)),
                ],
              ),
            ],
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(color: AppColors.cardMint2, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.primary.withOpacity(0.25))),
          child: TabBar(
            controller: _tabController,
            labelColor: AppColors.textDark,
            unselectedLabelColor: AppColors.petrolSoft,
            indicatorColor: AppColors.primaryDark,
            indicator: BoxDecoration(color: const Color(0xFFA8EBDD), borderRadius: BorderRadius.circular(12)),
            tabs: tabs,
          ),
        ),
        Expanded(
          child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: AppColors.primaryDark))
            : TabBarView(
                controller: _tabController,
                children: [
                  _buildActiveTab(),
                  _buildAllCardsTab(),
                  _buildCreateTab(),
                ],
              ),
        ),
      ],
    );
  }

  Widget _miniBtn(IconData icon, String label, Color color, VoidCallback onTap) {
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(foregroundColor: color, side: BorderSide(color: color.withOpacity(0.5)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), backgroundColor: Colors.white.withOpacity(0.5), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10)),
      onPressed: onTap,
      icon: Icon(icon, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
    );
  }

  Widget _buildActiveTab() {
    if (_activeUsers.isEmpty) return Center(child: Text(LanguageService.tr('لا يوجد متصلين حالياً', 'No active users'), style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold)));
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _activeUsers.length,
      itemBuilder: (c, i) {
        final u = _activeUsers[i];
        final name = '${u['user'] ?? u['name'] ?? 'Unknown'}';
        final match = _allUsers.where((x) => '${x['name']}' == name).toList();
        final rem = match.isNotEmpty ? _cardRemaining(match.first) : {'remainingGB': 0.0, 'usedGB': 0.0};
        final usedGB = rem['usedGB'] as double;
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: _glass(),
          child: ListTile(
            leading: const CircleAvatar(backgroundColor: Color(0xFFD0F5E9), child: Icon(Icons.wifi, color: AppColors.primaryDark)),
            title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark)),
            subtitle: Text('IP: ${u['address']} | ${LanguageService.tr('استهلك', 'Used')}: ${usedGB.toStringAsFixed(2)}GB | ${LanguageService.tr('فاضل', 'Left')}: ${(rem['remainingGB'] as double).toStringAsFixed(2)}GB', style: const TextStyle(color: AppColors.petrolSoft)),
            trailing: IconButton(
              icon: const Icon(Icons.logout, color: Colors.red),
              onPressed: () async {
                final id = u['.id']?.toString() ?? '';
                if (id.isNotEmpty) {
                  await MikrotikService().kickUser(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, id);
                  _fetchData();
                }
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildAllCardsTab() {
    final filtered = _searchQuery.isEmpty
        ? _allUsers
        : _allUsers.where((u) => '${u['name'] ?? ''}'.contains(_searchQuery.trim())).toList();
    if (_allUsers.isEmpty) return Center(child: Text(LanguageService.tr('لا يوجد كروت', 'No cards'), style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold)));
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            decoration: _field(LanguageService.tr('ابحث برقم الكارت...', 'Search by card number...'), icon: Icons.search),
            onChanged: (v) => setState(() => _searchQuery = v),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              onPressed: _deleteExpired,
              icon: const Icon(Icons.delete_sweep),
              label: Text(LanguageService.tr('حذف الكروت المنتهية', 'Delete Expired Cards')),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: filtered.isEmpty
              ? Center(child: Text(LanguageService.tr('مفيش كارت بالرقم ده', 'No card found'), style: const TextStyle(color: AppColors.textDark)))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filtered.length,
                  itemBuilder: (c, i) {
                    final u = filtered[i];
                    final isDis = (u['disabled'] ?? 'false') == 'true';
                    final r = _cardRemaining(u);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: _glass(),
                      child: ListTile(
                        leading: CircleAvatar(backgroundColor: isDis ? Colors.red.withOpacity(0.15) : AppColors.primary.withOpacity(0.15), child: Icon(Icons.card_membership, color: isDis ? Colors.red : AppColors.primaryDark)),
                        title: Text(u['name'] ?? '', style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold)),
                        subtitle: Text('${isDis ? LanguageService.tr('منتهي', 'Expired') : LanguageService.tr('شغال', 'Active')} | ${LanguageService.tr('فاضل', 'Left')}: ${(r['remainingGB'] as double).toStringAsFixed(2)}GB | ${r['remainingDays']} ${LanguageService.tr('يوم', 'd')}', style: TextStyle(color: isDis ? Colors.red : AppColors.primaryDark)),
                        trailing: IconButton(icon: const Icon(Icons.share, color: AppColors.primaryDark), onPressed: () => _showCardDetails(u)),
                        onTap: () => _showCardDetails(u),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildCreateTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: _glass(),
            child: Column(
              children: [
                Text(LanguageService.tr('اختر فئة الكارت', 'Choose Card Category'), style: const TextStyle(color: AppColors.textDark, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: ['20', '50', '100', '200'].map((p) => GestureDetector(
                    onTap: () => setState(() { _profile = p; _isCustom = false; }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: !_isCustom && _profile == p ? AppColors.primary : Colors.white.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.primary.withOpacity(0.4)),
                      ),
                      child: Text(p, style: TextStyle(color: !_isCustom && _profile == p ? Colors.white : AppColors.textDark, fontWeight: FontWeight.bold, fontSize: 18)),
                    ),
                  )).toList(),
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () => setState(() => _isCustom = !_isCustom),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _isCustom ? AppColors.primary : Colors.white.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.primaryDark),
                    ),
                    child: Text(LanguageService.tr('باقة مخصوص', 'Custom Package'), textAlign: TextAlign.center, style: TextStyle(color: _isCustom ? Colors.white : AppColors.textDark, fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 16),
                if (_isCustom) ...[
                  TextField(controller: _customPriceCtrl, keyboardType: TextInputType.number, decoration: _field(LanguageService.tr('السعر', 'Price'))),
                  const SizedBox(height: 12),
                  TextField(controller: _customQuotaCtrl, keyboardType: TextInputType.number, decoration: _field(LanguageService.tr('الجيجا', 'Quota (GB)'))),
                  const SizedBox(height: 12),
                  TextField(controller: _customDaysCtrl, keyboardType: TextInputType.number, decoration: _field(LanguageService.tr('الأيام', 'Days'))),
                  const SizedBox(height: 12),
                ] else ...[
                  Text('${quotaFor(_profile)} ${LanguageService.tr('جيجا', 'GB')} - ${daysForProfile(_profile)} ${LanguageService.tr('يوم', 'days')}', style: const TextStyle(color: AppColors.petrolSoft, fontSize: 14, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${LanguageService.tr('عدد الكروت', 'Count')}:', style: const TextStyle(color: AppColors.textDark, fontSize: 16, fontWeight: FontWeight.bold)),
                    Row(
                      children: [
                        IconButton(icon: const Icon(Icons.remove_circle, color: Colors.red), onPressed: () { if (_count > 1) setState(() => _count--); }),
                        Text('$_count', style: const TextStyle(color: AppColors.textDark, fontSize: 22, fontWeight: FontWeight.bold)),
                        IconButton(icon: const Icon(Icons.add_circle, color: AppColors.primaryDark), onPressed: () => setState(() => _count++)),
                      ],
                    )
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity, height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                    onPressed: _busy ? null : _create,
                    child: Text(_busy ? '...' : LanguageService.tr('إنشاء', 'Create'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity, height: 52,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.primaryDark), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), backgroundColor: Colors.white.withOpacity(0.5)),
              onPressed: _print,
              child: Text(LanguageService.tr('طباعة', 'Print'), style: const TextStyle(color: AppColors.textDark, fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity, height: 52,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.cardMint, foregroundColor: AppColors.textDark, side: const BorderSide(color: AppColors.primaryDark), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              onPressed: _pickPrinter,
              icon: const Icon(Icons.bluetooth, color: AppColors.primaryDark),
              label: Text(PrinterService.printerName == 'غير متصلة' ? LanguageService.tr('توصيل الطابعة', 'Connect Printer') : '${LanguageService.tr('الطابعة', 'Printer')}: ${PrinterService.printerName}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 12),
          if (_msg.isNotEmpty) Text(_msg, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark)),
          if (_created.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: _glass(),
              child: Column(
                children: [
                  Align(alignment: Alignment.centerRight, child: Text(LanguageService.tr('الكروت الجاهزة', 'Generated Cards'), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark))),
                  const SizedBox(height: 8),
                  ..._created.map((c) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      children: [
                        const Text('FAZLAKA', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, letterSpacing: 3, color: AppColors.textDark)),
                        const Text('01016620065 - 01141418040', style: TextStyle(color: AppColors.petrolSoft)),
                        const Text('------------------------------', style: TextStyle(color: AppColors.petrolSoft)),
                        Text(c, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.textDark)),
                        Text('${LanguageService.tr('السعر', 'Price')}: $_lastPrice  |  ${LanguageService.tr('الباقة', 'Quota')}: ${_lastQuota}GB  |  ${LanguageService.tr('الصلاحية', 'Validity')}: $_lastDays ${LanguageService.tr('يوم', 'days')}', style: const TextStyle(color: AppColors.petrolSoft)),
                      ],
                    ),
                  )),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.cardMint2,
          elevation: 0,
          title: Text(LanguageService.tr('شبكة المايكروتيك', 'MikroTik Network'), style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold)),
          iconTheme: const IconThemeData(color: AppColors.textDark),
          actions: [
            if (_isConnected) ...[
              IconButton(icon: const Icon(Icons.logout, color: Colors.red), onPressed: _logout),
              IconButton(icon: const Icon(Icons.refresh, color: AppColors.primaryDark), onPressed: _fetchData),
            ]
          ],
        ),
        body: Stack(
          children: [
            _bg(),
            _isConnected ? _buildMainView() : _buildLoginView(),
          ],
        ),
      ),
    );
  }

  Future<void> _pickPrinter() async {
    bool ok = await PrinterService.pickAndConnect();
    if (!mounted) return;
    if (ok) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('تم الاتصال بالطابعة', 'Printer connected'))));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('تعذر الاتصال', 'Connection failed'))));
    }
  }

  Future<void> _create() async {
    String effProfile;
    String effPrice;
    String effQuota;
    int effDays;
    String effBytes;

    if (_isCustom) {
      if (_customPriceCtrl.text.trim().isEmpty || _customQuotaCtrl.text.trim().isEmpty || _customDaysCtrl.text.trim().isEmpty) {
        setState(() => _msg = LanguageService.tr('اكتب السعر والجيجا والأيام', 'Enter price, quota, and days'));
        return;
      }
      effProfile = 'custom';
      effPrice = _customPriceCtrl.text.trim();
      effQuota = _customQuotaCtrl.text.trim();
      effDays = int.tryParse(_customDaysCtrl.text.trim()) ?? 30;
      effBytes = (double.parse(effQuota) * 1024 * 1024 * 1024).toInt().toString();
    } else {
      effProfile = _profile;
      effPrice = _profile;
      effQuota = quotaFor(_profile);
      effDays = daysForProfile(_profile);
      effBytes = bytesFor(_profile);
    }

    setState(() { _busy = true; _msg = ''; _created = []; });
    try {
      final rnd = Random();
      final names = <String>[];
      for (int i = 0; i < _count; i++) {
        names.add('${1000000 + rnd.nextInt(9000000)}');
      }
      final todayStr = DateTime.now().toIso8601String().substring(0, 10);

      for (final name in names) {
        final res = await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/ip/hotspot/user/add', ['=name=$name', '=password=', '=profile=$effProfile', '=server=all', '=comment=created:$todayStr']);
        if (res.any((m) => m['__type__'] == '!trap')) throw Exception('create failed');

        final check = await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/ip/hotspot/user/print');
        final found = check.where((m) => m['name'] == name).toList();
        if (found.isEmpty) throw Exception('not found');

        final id = found.first['.id']?.toString() ?? '';
        if (id.isNotEmpty) {
          await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/ip/hotspot/user/set', ['=numbers=$id', '=limit-uptime=${effDays}d', '=limit-bytes-total=$effBytes']);
        }

        final card = NetCard(
          id: DateTime.now().millisecondsSinceEpoch.toString() + name,
          username: name,
          password: '',
          profile: effProfile,
          date: todayStr,
        );
        await DbService.saveNetCard(card);
      }

      final sellErr = await DbService.sellNetCard(double.parse(effPrice) * _count);
      if (sellErr != null) throw Exception(sellErr);

      if (mounted) setState(() { _created = names; _msg = '${LanguageService.tr('تم إنشاء', 'Created')} $_count ${LanguageService.tr('كارت بنجاح', 'cards successfully')}'; _lastPrice = effPrice; _lastQuota = effQuota; _lastDays = effDays.toString(); });
      _playCardSound();
      _fetchData();
    } catch (_) {
      if (mounted) setState(() => _msg = LanguageService.tr('تعذر إنشاء الكارت، تأكد من اتصال الراوتر', 'Failed to create card, check router'));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _print() async {
    if (_created.isEmpty) {
      setState(() => _msg = LanguageService.tr('أنشئ كارت أولاً', 'Create a card first'));
      return;
    }
    for (final num in _created) {
      await PrinterService.printNetCard(num, _lastPrice, _lastQuota, '$_lastDays ${LanguageService.tr('يوم', 'days')}');
    }
    if (mounted) setState(() => _msg = LanguageService.tr('تمت الطباعة', 'Printed'));
  }
}
