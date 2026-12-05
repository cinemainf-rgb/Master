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
  // متغيرات الاتصال
  bool _isConnected = false;
  bool _isLoading = false;
  String _connectionMsg = '';
  
  final _hostCtrl = TextEditingController(text: '10.10.10.1');
  final _userCtrl = TextEditingController(text: 'admin');
  final _passCtrl = TextEditingController();

  // متغيرات إنشاء الكروت
  String _profile = '20';
  int _count = 1;
  List<String> _created = [];
  String _msg = '';
  bool _busy = false;
  
  // متغيرات المتصلين والكروت
  List<Map<String, String>> _activeUsers = [];
  List<Map<String, String>> _allUsers = [];

  final PrinterService _printerService = PrinterService();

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
      await sp.setString('router_host', _hostCtrl.text.trim());
      await sp.setString('router_user', _userCtrl.text.trim());
      await sp.setString('router_pass', _passCtrl.text);

      setState(() { _isConnected = true; _isLoading = false; _connectionMsg = ''; });
      
      _fetchData(); // جلب المتصلين والكروت فوراً
      _printerService.autoConnect().then((_) => setState((){}));

    } catch (e) {
      setState(() { _isLoading = false; _connectionMsg = 'تعذر الاتصال، تأكد من الـ IP والباسورد'; });
    }
  }

  // 🌟 دالة جلب المتصلين والكروت
  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    try {
      final active = await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/ip/hotspot/active/print');
      final all = await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/ip/hotspot/user/print');
      setState(() {
        _activeUsers = active;
        _allUsers = all;
      });
    } catch (e) {
      debugPrint('Fetch error: $e');
    }
    setState(() => _isLoading = false);
  }

  // ================= واجهة تسجيل الدخول =================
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
          const SizedBox(height: 32),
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

  // ================= الواجهة الرئيسية بعد الدخول =================
  Widget _buildMainView() {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          // الشريط العلوي (حالة الراوتر + خروج)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('متصل بالراوتر ✅', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.bold)),
                TextButton.icon(
                  onPressed: () => setState(() => _isConnected = false),
                  icon: const Icon(Icons.logout, color: AppColors.error, size: 18),
                  label: const Text('خروج', style: TextStyle(color: AppColors.error)),
                ),
              ],
            ),
          ),
          
          // التبويبات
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
                    _buildActiveUsersTab(),
                    _buildAllCardsTab(),
                    _buildCreateCardsTab(),
                  ],
                ),
          ),
        ],
      ),
    );
  }

  // ================= تاب المتصلين =================
  Widget _buildActiveUsersTab() {
    if (_activeUsers.isEmpty) {
      return const Center(child: Text('لا يوجد متصلين حالياً', style: TextStyle(color: AppColors.textLight)));
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity, height: 45,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
              onPressed: () async {
                // اخراج الكل
                for (var user in _activeUsers) {
                  final id = user['.id'] ?? '';
                  if (id.isNotEmpty) {
                    try { await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/ip/hotspot/active/remove', ['=numbers=$id']); } catch (_) {}
                  }
                }
                _fetchData();
              },
              child: const Text('إخراج الكل (Kick All)'),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _activeUsers.length,
            itemBuilder: (context, index) {
              final user = _activeUsers[index];
              return Card(
                color: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Colors.black12)),
                child: ListTile(
                  leading: const Icon(Icons.wifi, color: AppColors.success),
                  title: Text('${user['name']} - نشط', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                  subtitle: Text('IP: ${user['address']} | وقت: ${user['uptime']}', style: const TextStyle(color: AppColors.textLight, fontSize: 12)),
                  trailing: IconButton(
                    icon: const Icon(Icons.logout, color: AppColors.error),
                    onPressed: () async {
                      final id = user['.id'] ?? '';
                      if (id.isNotEmpty) {
                        try { await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/ip/hotspot/active/remove', ['=numbers=$id']); } catch (_) {}
                        _fetchData();
                      }
                    },
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ================= تاب كل الكروت =================
  Widget _buildAllCardsTab() {
    if (_allUsers.isEmpty) {
      return const Center(child: Text('لا يوجد كروت على الراوتر', style: TextStyle(color: AppColors.textLight)));
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity, height: 45,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
              onPressed: () async {
                // حذف المنتهية (المعطلة)
                for (var user in _allUsers) {
                  final isDisabled = (user['disabled'] ?? 'false') == 'true';
                  final id = user['.id'] ?? '';
                  if (isDisabled && id.isNotEmpty) {
                    try { await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/ip/hotspot/user/remove', ['=numbers=$id']); } catch (_) {}
                  }
                }
                _fetchData();
              },
              child: const Text('حذف الكروت المنتهية'),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _allUsers.length,
            itemBuilder: (context, index) {
              final user = _allUsers[index];
              final isDisabled = (user['disabled'] ?? 'false') == 'true';
              return Card(
                color: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Colors.black12)),
                child: ListTile(
                  leading: Icon(Icons.card_membership, color: isDisabled ? AppColors.textLight : AppColors.primary),
                  title: Text(user['name'] ?? '', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                  subtitle: Text(isDisabled ? 'منتهي / معطل' : 'شغال', style: TextStyle(color: isDisabled ? AppColors.error : AppColors.success, fontSize: 12)),
                  trailing: isDisabled 
                    ? IconButton(
                        icon: const Icon(Icons.delete, color: AppColors.error),
                        onPressed: () async {
                          final id = user['.id'] ?? '';
                          if (id.isNotEmpty) {
                            try { await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/ip/hotspot/user/remove', ['=numbers=$id']); } catch (_) {}
                            _fetchData();
                          }
                        },
                      )
                    : null,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ================= تاب إنشاء الكروت =================
  Widget _buildCreateCardsTab() {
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
                    onTap: () => setState(() => _profile = p),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: _profile == p ? AppColors.primary : AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(p, style: TextStyle(color: _profile == p ? Colors.white : AppColors.primary, fontWeight: FontWeight.bold, fontSize: 18)),
                    ),
                  )).toList(),
                ),
                const SizedBox(height: 8),
                Text('${quotaFor(_profile)} جيجا - ${daysForProfile(_profile)} يوم', style: const TextStyle(color: AppColors.textLight, fontSize: 14)),
                const SizedBox(height: 24),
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
              label: Text(_printerService.printerName == 'غير متصلة' ? 'توصيل الطابعة' : 'الطابعة: ${_printerService.printerName}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
                        Text('Price: $_profile | Quota: ${quotaFor(_profile)}GB', style: const TextStyle(color: AppColors.textLight)),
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
      appBar: AppBar(title: const Text('شبكة المايكروتيك')),
      body: _isConnected ? _buildMainView() : _buildLoginView(),
    );
  }

  // ================= باقي الدوال =================
  Future<void> _pickPrinter() async {
    bool ok = await _printerService.pickAndConnect();
    if (ok) {
      setState((){});
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم الاتصال بالطابعة')));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر الاتصال')));
    }
  }

  Future<void> _create() async {
    setState(() { _busy = true; _msg = ''; _created = []; });
    try {
      final rnd = Random();
      final names = <String>[];
      for (int i = 0; i < _count; i++) {
        names.add('${1000000 + rnd.nextInt(9000000)}');
      }
      final todayStr = DateTime.now().toIso8601String().substring(0, 10);
      
      for (final name in names) {
        final res = await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/ip/hotspot/user/add', ['=name=$name', '=password=', '=profile=$_profile', '=server=all', '=comment=created:$todayStr']);
        if (res.any((m) => m['__type__'] == '!trap')) throw Exception('create failed');
        
        final check = await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/ip/hotspot/user/print');
        final found = check.where((m) => m['name'] == name).toList();
        if (found.isEmpty) throw Exception('not found');
        
        final id = found.first['.id'] ?? '';
        if (id.isNotEmpty) {
          await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/ip/hotspot/user/set', ['=numbers=$id', '=limit-uptime=${daysForProfile(_profile)}d', '=limit-bytes-total=${bytesFor(_profile)}']);
        }
        
        final card = NetCard(
          id: DateTime.now().millisecondsSinceEpoch.toString() + name,
          username: name,
          password: '',
          profile: _profile,
          date: todayStr,
        );
        await DbService.saveNetCard(card);
      }
      
      await DbService.sellNetCard((_count * double.parse(_profile)));
      
      setState(() { _created = names; _msg = 'تم إنشاء $_count كارت بنجاح'; });
      _fetchData(); // تحديث الكروت بعد الإنشاء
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
      await _printerService.printCard(num, _profile, quotaFor(_profile));
    }
    setState(() => _msg = 'تمت الطباعة');
  }
}
