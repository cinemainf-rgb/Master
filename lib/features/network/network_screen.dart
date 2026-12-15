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
import '../../core/services/secure_storage_service.dart';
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
  final _rnd = Random();

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat(reverse: true);
    _loadSavedCredentials();
  }

  @override
  void dispose() {
    _anim.dispose();
    _routerTimer?.cancel();
    _player.dispose();
    super.dispose();
  }

  Widget _bg() {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) {
        return Stack(children: [
          Container(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppColors.cardMint2, AppColors.background, AppColors.cardMint]))),
          Positioned(top: 40 + _anim.value * 18, right: -30, child: _bubble(110, AppColors.primary.withOpacity(0.14))),
          Positioned(top: 220 - _anim.value * 22, left: -20, child: _bubble(80, Colors.white.withOpacity(0.35))),
          Positioned(bottom: 120 + _anim.value * 16, right: 40, child: _bubble(56, AppColors.primary.withOpacity(0.12))),
          Positioned(bottom: 40 - _anim.value * 10, left: 60, child: _bubble(36, AppColors.primary.withOpacity(0.18))),
          Positioned(top: 160 + _anim.value * 10, left: 30, child: Icon(Icons.wifi, size: 26, color: AppColors.primary.withOpacity(0.25))),
          Positioned(bottom: 200, right: 24, child: Icon(Icons.router, size: 30, color: AppColors.primary.withOpacity(0.22))),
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
      String temp = '--';
      try {
        final h = await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/system/health/print');
        for (final x in h) {
          if ('${x['name'] ?? ''}'.toLowerCase().contains('temp')) temp = '${x['value']}°';
        }
      } catch (_) {}
      if (mounted) setState(() => _healthText = temp == '--' ? 'CPU: $cpu' : 'حرارة: $temp | CPU: $cpu');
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
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('الراوتر فصل! اتأكد من النت والكهربا'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 5),
            ),
          );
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
    final msg = 'Fazlaka Wifi\nرقم الكارت: $number\nالسعر: $price\nالباقة: $quota\nالصلاحية: $validity\n\nللتفعيل: افتح الواي فاي واكتب الرقم بس';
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
      title: Text('كارت $name', style: const TextStyle(color: AppColors.textDark)),
      content: Text('فاضل: ${(r['remainingGB'] as double).toStringAsFixed(2)} GB\nفاضل: ${r['remainingDays']} يوم\nاستهلك: ${(r['usedGB'] as double).toStringAsFixed(2)} GB', style: const TextStyle(color: AppColors.petrolSoft)),
      actions: [
        TextButton(onPressed: () { Navigator.pop(context); _shareCardWhatsApp(number: name, price: price, quota: '${_quotaForCard(u)}GB', validity: '${_daysForCard(u)} يوم'); }, child: const Text('ابعت واتساب', style: TextStyle(color: AppColors.primaryDark))),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('تمام', style: TextStyle(color: AppColors.textDark))),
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
      title: const Text('فصل الكل؟', style: TextStyle(color: AppColors.textDark)),
      content: const Text('هتفصل كل المتصلين دلوقتي', style: TextStyle(color: AppColors.petrolSoft)),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('لا')), TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('اه افصل', style: TextStyle(color: Colors.red)))],
    ));
    if (ok != true) return;
    for (final u in List.of(_activeUsers)) {
      final id = u['.id']?.toString() ?? '';
      if (id.isNotEmpty) {
        try { await MikrotikService().kickUser(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, id); } catch (_) {}
      }
    }
    _fetchData();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم فصل الكل')));
  }

  Future<void> _rebootRouter() async {
    final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
      backgroundColor: AppColors.cardMint2,
      title: const Text('إعادة تشغيل الراوتر؟', style: TextStyle(color: AppColors.textDark)),
      content: const Text('الراوتر هيفصل دقيقتين ويرجع', style: TextStyle(color: AppColors.petrolSoft)),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('لا')), TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('اه', style: TextStyle(color: Colors.orange)))],
    ));
    if (ok != true) return;
    try {
      await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/system/reboot');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('جارى إعادة التشغيل...')));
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
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حفظ البيانات ✅'), backgroundColor: AppColors.success));
    }
  }

  Future<void> _doLogin() async {
    setState(() { _isLoading = true; _connectionMsg = 'جاري الاتصال بالراوتر...'; });
    try {
      await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/ip/hotspot/user/print');
      setState(() { _isConnected = true; _isLoading = false; _connectionMsg = ''; });
      _fetchData();
      _fetchHealth();
      _startRouterWatch();
      PrinterService.autoConnect().then((_) => setState(() {}));
    } catch (e) {
      setState(() { _isLoading = false; _connectionMsg = 'تعذر الاتصال، تأكد من الـ IP والباسورد'; });
    }
  }

  Future<void> _logout() async {
    _routerTimer?.cancel();
    await SecureStorageService.deleteRouterPass();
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
      setState(() {
        _activeUsers = active;
        _allUsers = all;
      });
      _fetchHealth();
    } catch (e) {
      debugPrint('Fetch error: $e');
      if (mounted) {
        _connectionMsg = 'الراوتر مش بيرد، جرب تحديث';
      }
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
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم حذف $deleted كارت منتهي ✅'), backgroundColor: AppColors.success));
  }

  Widget _buildLoginView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.18), shape: BoxShape.circle, border: Border.all(color: AppColors.primary.withOpacity(0.4))),
            child: const Icon(Icons.router, size: 72, color: AppColors.primaryDark),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: _glass(),
            child: Column(children: [
              TextField(controller: _hostCtrl, decoration: _field('Server IP', icon: Icons.language)),
              const SizedBox(height: 16),
              TextField(controller: _userCtrl, decoration: _field('اسم المستخدم (User)', icon: Icons.person)),
              const SizedBox(height: 16),
              TextField(controller: _passCtrl, obscureText: true, decoration: _field('كلمة السر (Password)', icon: Icons.lock)),
            ]),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity, height: 54,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), elevation: 4, shadowColor: AppColors.primary.withOpacity(0.4)),
              onPressed: _isLoading ? null : _doLogin,
              child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text('دخول / CONNECT', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity, height: 50,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.primaryDark),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                backgroundColor: Colors.white.withOpacity(0.5),
              ),
              onPressed: _saveCredentials,
              icon: const Icon(Icons.save, color: AppColors.primaryDark),
              label: const Text('حفظ البيانات', style: TextStyle(color: AppColors.textDark, fontSize: 16, fontWeight: FontWeight.bold)),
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
    return DefaultTabController(
      length: 3,
      initialIndex: 2,
      child: Column(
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
                      child: Text('متصل: ${_activeUsers.length}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textDark)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _miniBtn(Icons.refresh, 'تحديث', AppColors.primaryDark, _fetchHealth)),
                    const SizedBox(width: 8),
                    Expanded(child: _miniBtn(Icons.power_off, 'فصل الكل', Colors.red, _disconnectAll)),
                    const SizedBox(width: 8),
                    Expanded(child: _miniBtn(Icons.restart_alt, 'ريستارت', Colors.orange, _rebootRouter)),
                  ],
                ),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(color: AppColors.cardMint2, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.primary.withOpacity(0.25))),
            child: const TabBar(
              labelColor: AppColors.textDark,
              unselectedLabelColor: AppColors.petrolSoft,
              indicatorColor: AppColors.primaryDark,
              indicator: BoxDecoration(color: Color(0xFFA8EBDD), borderRadius: BorderRadius.all(Radius.circular(12))),
              tabs: [
                Tab(text: 'المتصلين الآن'),
                Tab(text: 'كل الكروت'),
                Tab(text: 'إنشاء كروت'),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: AppColors.primaryDark))
              : TabBarView(
                  children: [
                    _buildActiveTab(),
                    _buildAllCardsTab(),
                    _buildCreateTab(),
                  ],
                ),
          ),
        ],
      ),
    );
  }

  Widget _miniBtn(IconData icon, String label, Color color, VoidCallback onTap) {
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(foregroundColor: color, side: BorderSide(color: color.withOpacity(0.5)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), backgroundColor: Colors.white.withOpacity(0.5)),
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildActiveTab() {
    if (_activeUsers.isEmpty) return const Center(child: Text('لا يوجد متصلين حالياً', style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold)));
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
            subtitle: Text('IP: ${u['address']} | وقت: ${u['uptime']}\nاستهلك: ${usedGB.toStringAsFixed(2)}GB | فاضل: ${(rem['remainingGB'] as double).toStringAsFixed(2)}GB', style: const TextStyle(color: AppColors.petrolSoft)),
            isThreeLine: true,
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
    if (_allUsers.isEmpty) return const Center(child: Text('لا يوجد كروت', style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold)));
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            decoration: _field('ابحث برقم الكارت...', icon: Icons.search),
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
              label: const Text('حذف الكروت المنتهية'),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('مفيش كارت بالرقم ده', style: TextStyle(color: AppColors.textDark)))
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
                        subtitle: Text('${isDis ? 'منتهي / معطل' : 'شغال'} | فاضل: ${(r['remainingGB'] as double).toStringAsFixed(2)}GB | ${r['remainingDays']} يوم', style: TextStyle(color: isDis ? Colors.red : AppColors.primaryDark)),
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
                const Text('اختر فئة الكارت', style: TextStyle(color: AppColors.textDark, fontSize: 18, fontWeight: FontWeight.bold)),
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
                    child: Text('باقة مخصوص', textAlign: TextAlign.center, style: TextStyle(color: _isCustom ? Colors.white : AppColors.textDark, fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 16),
                if (_isCustom) ...[
                  TextField(controller: _customPriceCtrl, keyboardType: TextInputType.number, decoration: _field('السعر')),
                  const SizedBox(height: 12),
                  TextField(controller: _customQuotaCtrl, keyboardType: TextInputType.number, decoration: _field('الجيجا')),
                  const SizedBox(height: 12),
                  TextField(controller: _customDaysCtrl, keyboardType: TextInputType.number, decoration: _field('الأيام')),
                  const SizedBox(height: 12),
                ] else ...[
                  Text('${quotaFor(_profile)} جيجا - ${daysForProfile(_profile)} يوم', style: const TextStyle(color: AppColors.petrolSoft, fontSize: 14, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('عدد الكروت:', style: TextStyle(color: AppColors.textDark, fontSize: 16, fontWeight: FontWeight.bold)),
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
                    onPressed: _busy ? null : _create, child: Text(_busy ? '...' : 'إنشاء', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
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
              child: const Text('طباعة', style: TextStyle(color: AppColors.textDark, fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity, height: 52,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.cardMint, foregroundColor: AppColors.textDark, side: const BorderSide(color: AppColors.primaryDark), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              onPressed: _pickPrinter,
              icon: const Icon(Icons.bluetooth, color: AppColors.primaryDark),
              label: Text(PrinterService.printerName == 'غير متصلة' ? 'توصيل الطابعة' : 'الطابعة: ${PrinterService.printerName}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
                  const Align(alignment: Alignment.centerRight, child: Text('الكروت الجاهزة', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark))),
                  const SizedBox(height: 8),
                  ..._created.map((c) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      children: [
                        const Text('FAZLAKA', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, letterSpacing: 3, color: AppColors.textDark)),
                        const Text('01016620065 - 01141418040', style: TextStyle(color: AppColors.petrolSoft)),
                        const Text('------------------------------', style: TextStyle(color: AppColors.petrolSoft)),
                        Text(c, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.textDark)),
                        Text('السعر: $_lastPrice  |  الباقة: ${_lastQuota}GB  |  الصلاحية: $_lastDays يوم', style: const TextStyle(color: AppColors.petrolSoft)),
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
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.cardMint2,
        elevation: 0,
        title: const Text('شبكة المايكروتيك', style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: AppColors.textDark),
        actions: [
          if (_isConnected) ...[
            IconButton(icon: const Icon(Icons.logout, color: Colors.red), onPressed: _logout, tooltip: 'خروج'),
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
    );
  }

  Future<void> _pickPrinter() async {
    bool ok = await PrinterService.pickAndConnect();
    if (ok) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم الاتصال بالطابعة')));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر الاتصال')));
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
        setState(() => _msg = 'اكتب السعر والجيجا والأيام');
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

      setState(() { _created = names; _msg = 'تم إنشاء $_count كارت بنجاح'; _lastPrice = effPrice; _lastQuota = effQuota; _lastDays = effDays.toString(); });
      _playCardSound();
      _fetchData();
    } catch (_) {
      setState(() => _msg = 'تعذر إنشاء الكارت، تأكد من اتصال الراوتر');
    }
    setState(() => _busy = false);
  }

  Future<void> _print() async {
    if (_created.isEmpty) {
      setState(() => _msg = 'أنشئ كارت أولاً');
      return;
    }
    for (final num in _created) {
      await PrinterService.printNetCard(num, _lastPrice, _lastQuota, '${_lastDays} يوم');
    }
    setState(() => _msg = 'تمت الطباعة');
  }
}
