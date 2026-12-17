import 'package:flutter/material.dart';
import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/mikrotik_service.dart';
import '../../core/services/printer_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/secure_storage_service.dart';
import 'network_login_view.dart';
import 'network_active_tab.dart';
import 'network_cards_tab.dart';
import 'network_create_tab.dart';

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

  List<Map<String, dynamic>> _activeUsers = [];
  List<Map<String, dynamic>> _allUsers = [];

  String _healthText = 'CPU: --';
  Timer? _routerTimer;
  bool _wasDisconnected = false;
  final _player = AudioPlayer();

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this, initialIndex: 2);
    _loadSavedCredentials();
  }

  @override
  void dispose() {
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
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(LanguageService.tr('الراوتر فصل!', 'Router disconnected!')), backgroundColor: Colors.red),
          );
        }
      }
    });
  }

  Future<void> _disconnectAll() async {
    final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
      backgroundColor: Colors.white,
      title: Text(LanguageService.tr('فصل الكل؟', 'Disconnect all?')),
      content: Text(LanguageService.tr('هتفصل كل المتصلين دلوقتي', 'All active users will be disconnected')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(LanguageService.tr('لا', 'No'))),
        TextButton(onPressed: () => Navigator.pop(context, true), child: Text(LanguageService.tr('اه افصل', 'Yes'), style: const TextStyle(color: Colors.red))),
      ],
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
      backgroundColor: Colors.white,
      title: Text(LanguageService.tr('إعادة تشغيل الراوتر؟', 'Reboot router?')),
      content: Text(LanguageService.tr('الراوتر هيفصل دقيقتين ويرجع', 'Router will be back in 2 minutes')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(LanguageService.tr('لا', 'No'))),
        TextButton(onPressed: () => Navigator.pop(context, true), child: Text(LanguageService.tr('اه', 'Yes'), style: const TextStyle(color: Colors.orange))),
      ],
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
      setState(() { _isConnected = true; _isLoading = false; _connectionMsg = ''; });
      _fetchData();
      _fetchHealth();
      _startRouterWatch();
      PrinterService.autoConnect().then((_) => setState(() {}));
    } catch (e) {
      setState(() { _isLoading = false; _connectionMsg = LanguageService.tr('تعذر الاتصال، تأكد من الـ IP والباسورد', 'Connection failed, check IP & password'); });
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
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Widget _buildMainView() {
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.cardMint2,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.primary.withOpacity(0.25)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(Icons.thermostat, size: 16, color: AppColors.primaryDark),
                  const SizedBox(width: 4),
                  Text(_healthText, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textDark)),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.18), borderRadius: BorderRadius.circular(20)),
                    child: Text('${LanguageService.tr('متصل', 'Active')}: ${_activeUsers.length}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textDark)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _miniBtn(Icons.refresh, LanguageService.tr('تحديث', 'Refresh'), AppColors.primaryDark, _fetchHealth),
                  _miniBtn(Icons.power_off, LanguageService.tr('فصل الكل', 'Disconnect'), Colors.red, _disconnectAll),
                  _miniBtn(Icons.restart_alt, LanguageService.tr('ريستارت', 'Reboot'), Colors.orange, _rebootRouter),
                ],
              ),
            ],
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(color: AppColors.cardMint2, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.primary.withOpacity(0.25))),
          child: TabBar(
            controller: _tabController,
            labelColor: AppColors.textDark,
            unselectedLabelColor: AppColors.petrolSoft,
            indicatorColor: AppColors.primaryDark,
            dividerColor: Colors.transparent,
            indicator: BoxDecoration(color: const Color(0xFFA8EBDD), borderRadius: BorderRadius.circular(10)),
            labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            tabs: [
              Tab(text: LanguageService.tr('المتصلين', 'Active')),
              Tab(text: LanguageService.tr('الكروت', 'Cards')),
              Tab(text: LanguageService.tr('إنشاء', 'Create')),
            ],
          ),
        ),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: AppColors.primaryDark))
              : TabBarView(
                  controller: _tabController,
                  children: [
                    NetworkActiveTab(activeUsers: _activeUsers, allUsers: _allUsers, host: _hostCtrl.text.trim(), user: _userCtrl.text.trim(), pass: _passCtrl.text, onRefresh: _fetchData),
                    NetworkCardsTab(allUsers: _allUsers, onRefresh: _fetchData, host: _hostCtrl.text.trim(), user: _userCtrl.text.trim(), pass: _passCtrl.text),
                    NetworkCreateTab(host: _hostCtrl.text.trim(), user: _userCtrl.text.trim(), pass: _passCtrl.text, onCreated: (cards, price, quota, days) {
                      _playCardSound();
                      _fetchData();
                    }),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _miniBtn(IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(20), border: Border.all(color: color.withOpacity(0.4))),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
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
          title: Text(LanguageService.tr('شبكة المايكروتيك', 'MikroTik Network'), style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold, fontSize: 18)),
          iconTheme: const IconThemeData(color: AppColors.textDark),
          actions: [
            if (_isConnected) ...[
              IconButton(icon: const Icon(Icons.logout, color: Colors.red), onPressed: _logout, tooltip: LanguageService.tr('خروج', 'Logout')),
              IconButton(icon: const Icon(Icons.refresh, color: AppColors.primaryDark), onPressed: _fetchData, tooltip: LanguageService.tr('تحديث', 'Refresh')),
            ]
          ],
        ),
        body: _isConnected ? _buildMainView() : NetworkLoginView(
          hostCtrl: _hostCtrl,
          userCtrl: _userCtrl,
          passCtrl: _passCtrl,
          isLoading: _isLoading,
          connectionMsg: _connectionMsg,
          onLogin: _doLogin,
          onSave: _saveCredentials,
        ),
      ),
    );
  }
}
