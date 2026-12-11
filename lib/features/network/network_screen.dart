import 'package:flutter/material.dart';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/mikrotik_service.dart';
import '../../core/services/printer_service.dart';
import '../../core/services/db_service.dart';
import '../../data/models/net_card.dart';

class NetworkScreen extends StatefulWidget {
  const NetworkScreen({super.key});
  @override
  State<NetworkScreen> createState() => _NetworkScreenState();
}

class _NetworkScreenState extends State<NetworkScreen> {
  bool _isConnected = false;
  bool _isLoading = false;
  String _connectionMsg = '';
  
  final _hostCtrl = TextEditingController(text: '10.10.10.1');
  final _userCtrl = TextEditingController(text: 'admin');
  final _passCtrl = TextEditingController();
  bool _rememberMe = true;

  String _profile = '20';
  int _count = 1;
  List<String> _created = [];
  String _msg = '';
  bool _busy = false;

  // باقة مخصوص
  bool _isCustom = false;
  final _customPriceCtrl = TextEditingController();
  final _customQuotaCtrl = TextEditingController();
  final _customDaysCtrl = TextEditingController();
  String _lastPrice = '20';
  String _lastQuota = '2';
  String _lastDays = '3';

  List<Map<String, dynamic>> _activeUsers = [];
  List<Map<String, dynamic>> _allUsers = [];

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  Future<void> _loadSavedCredentials() async {
    final sp = await SharedPreferences.getInstance();
    _hostCtrl.text = sp.getString('router_host') ?? '10.10.10.1';
    _userCtrl.text = sp.getString('router_user') ?? 'admin';
    _passCtrl.text = sp.getString('router_pass') ?? '';
    if (_passCtrl.text.isNotEmpty) {
      _doLogin();
    } else {
      setState(() {}); 
    }
  }

  Future<void> _doLogin() async {
    setState(() { _isLoading = true; _connectionMsg = 'جاري الاتصال بالراوتر...'; });
    try {
      await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/ip/hotspot/user/print');
      final sp = await SharedPreferences.getInstance();
      if (_rememberMe) {
        await sp.setString('router_host', _hostCtrl.text.trim());
        await sp.setString('router_user', _userCtrl.text.trim());
        await sp.setString('router_pass', _passCtrl.text);
      } else {
        await sp.remove('router_host');
        await sp.remove('router_user');
        await sp.remove('router_pass');
      }
      setState(() { _isConnected = true; _isLoading = false; _connectionMsg = ''; });
      _fetchData(); 
      PrinterService.autoConnect().then((_) => setState((){}));
    } catch (e) {
      final sp = await SharedPreferences.getInstance();
      await sp.remove('router_pass');
      setState(() { _isLoading = false; _connectionMsg = 'تعذر الاتصال، تأكد من الـ IP والباسورد'; });
    }
  }

  Future<void> _logout() async {
    final sp = await SharedPreferences.getInstance();
    await sp.remove('router_pass');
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
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم حذف $deleted كارت منتهي ✅'), backgroundColor: AppColors.success));
  }

  Widget _buildLoginView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 40),
          const Icon(Icons.router, size: 80, color: AppColors.primary),
          const SizedBox(height: 32),
          TextField(controller: _hostCtrl, decoration: const InputDecoration(labelText: 'Server IP')),
          const SizedBox(height: 16),
          TextField(controller: _userCtrl, decoration: const InputDecoration(labelText: 'اسم المستخدم (User)')),
          const SizedBox(height: 16),
          TextField(controller: _passCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'كلمة السر (Password)')),
          Row(
            children: [
              Checkbox(
                value: _rememberMe, 
                activeColor: AppColors.primary,
                onChanged: (v) => setState(() => _rememberMe = v ?? true)
              ),
              const Text('تذكر كلمة المرور', style: TextStyle(color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity, height: 52,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _doLogin,
              child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text('دخول / CONNECT'),
            ),
          ),
          if (_connectionMsg.isNotEmpty) Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(_connectionMsg, style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildMainView() {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          const TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textLight,
            indicatorColor: AppColors.primary,
            tabs: [
              Tab(text: 'المتصلين الآن'),
              Tab(text: 'كل الكروت'),
              Tab(text: 'إنشاء كروت'),
            ],
          ),
          Expanded(
            child: _isLoading 
              ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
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

  Widget _buildActiveTab() {
    if (_activeUsers.isEmpty) return const Center(child: Text('لا يوجد متصلين حالياً'));
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _activeUsers.length,
      itemBuilder: (c, i) {
        final u = _activeUsers[i];
        return Card(
          color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            leading: const Icon(Icons.wifi, color: AppColors.success),
            title: Text(u['user'] ?? u['name'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('IP: ${u['address']} | وقت: ${u['uptime']}'),
            trailing: IconButton(
              icon: const Icon(Icons.logout, color: AppColors.error),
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
    if (_allUsers.isEmpty) return const Center(child: Text('لا يوجد كروت'));
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
              onPressed: _deleteExpired,
              icon: const Icon(Icons.delete_sweep),
              label: const Text('حذف الكروت المنتهية'),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _allUsers.length,
            itemBuilder: (c, i) {
              final u = _allUsers[i];
              final isDis = (u['disabled'] ?? 'false') == 'true';
              return Card(
                color: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  leading: Icon(Icons.card_membership, color: isDis ? AppColors.error : AppColors.primary),
                  title: Text(u['name'] ?? ''),
                  subtitle: Text(isDis ? 'منتهي / معطل' : 'شغال', style: TextStyle(color: isDis ? AppColors.error : AppColors.success)),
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
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.black12)),
            child: Column(
              children: [
                const Text('اختر فئة الكارت', style: TextStyle(color: AppColors.primary, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: ['20', '50', '100', '200'].map((p) => GestureDetector(
                    onTap: () => setState(() { _profile = p; _isCustom = false; }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: !_isCustom && _profile == p ? AppColors.primary : AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(p, style: TextStyle(color: !_isCustom && _profile == p ? Colors.white : AppColors.primary, fontWeight: FontWeight.bold, fontSize: 18)),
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
                      color: _isCustom ? AppColors.primary : AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.primary),
                    ),
                    child: Text('باقة مخصوص', textAlign: TextAlign.center, style: TextStyle(color: _isCustom ? Colors.white : AppColors.primary, fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 16),
                if (_isCustom) ...[
                  TextField(controller: _customPriceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'السعر')),
                  const SizedBox(height: 12),
                  TextField(controller: _customQuotaCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الجيجا')),
                  const SizedBox(height: 12),
                  TextField(controller: _customDaysCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الأيام')),
                  const SizedBox(height: 12),
                ] else ...[
                  Text('${quotaFor(_profile)} جيجا - ${daysForProfile(_profile)} يوم', style: const TextStyle(color: AppColors.textLight, fontSize: 14)),
                  const SizedBox(height: 12),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('عدد الكروت:', style: TextStyle(color: AppColors.primary, fontSize: 16)),
                    Row(
                      children: [
                        IconButton(icon: const Icon(Icons.remove_circle, color: AppColors.error), onPressed: () { if (_count > 1) setState(() => _count--); }),
                        Text('$_count', style: const TextStyle(color: AppColors.primary, fontSize: 22, fontWeight: FontWeight.bold)),
                        IconButton(icon: const Icon(Icons.add_circle, color: AppColors.success), onPressed: () => setState(() => _count++)),
                      ],
                    )
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity, height: 52,
                  child: ElevatedButton(onPressed: _busy ? null : _create, child: Text(_busy ? '...' : 'إنشاء')),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity, height: 52,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.primary), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: _print,
              child: const Text('طباعة', style: TextStyle(color: AppColors.primary, fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity, height: 52,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.background, foregroundColor: AppColors.primary, side: const BorderSide(color: AppColors.primary)),
              onPressed: _pickPrinter,
              icon: const Icon(Icons.bluetooth),
              label: Text(PrinterService.printerName == 'غير متصلة' ? 'توصيل الطابعة' : 'الطابعة: ${PrinterService.printerName}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 12),
          if (_msg.isNotEmpty) Text(_msg, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
          if (_created.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.black12)),
              child: Column(
                children: [
                  const Align(alignment: Alignment.centerRight, child: Text('الكروت الجاهزة', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary))),
                  const SizedBox(height: 8),
                  ..._created.map((c) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      children: [
                        const Text('FAZLAKA', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, letterSpacing: 3, color: AppColors.primary)),
                        const Text('01016620065 - 01141418040', style: TextStyle(color: AppColors.textLight)),
                        const Text('------------------------------', style: TextStyle(color: AppColors.textLight)),
                        Text(c, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.primary)),
                        Text('Price: $_lastPrice | Quota: ${_lastQuota}GB', style: const TextStyle(color: AppColors.textLight)),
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
        title: const Text('شبكة المايكروتيك'),
        actions: [
          if (_isConnected) ...[
            IconButton(
              icon: const Icon(Icons.logout, color: AppColors.error), 
              onPressed: _logout,
              tooltip: 'خروج',
            ),
            IconButton(
              icon: const Icon(Icons.refresh, color: AppColors.primary), 
              onPressed: _fetchData
            ),
          ]
        ],
      ),
      body: _isConnected ? _buildMainView() : _buildLoginView(),
    );
  }

  Future<void> _pickPrinter() async {
    bool ok = await PrinterService.pickAndConnect();
    if (ok) {
      setState((){});
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم الاتصال بالطابعة')));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر الاتصال')));
    }
  }

  Future<void> _create() async {
    // تحديد القيم - ثابتة أو مخصوصة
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
      
      await DbService.sellNetCard(double.parse(effPrice) * _count);
      
      setState(() { _created = names; _msg = 'تم إنشاء $_count كارت بنجاح'; _lastPrice = effPrice; _lastQuota = effQuota; _lastDays = effDays.toString(); });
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
