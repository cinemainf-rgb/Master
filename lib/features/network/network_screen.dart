import 'dart:math';
import 'package:flutter/material.dart';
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

  String _profile = '20';
  int _count = 1;
  List<String> _created = [];
  String _msg = '';
  bool _busy = false;

  bool _loadingCards = false;
  List> _activeUsers = [];
  List> _expiredUsers = [];

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  @override
  void dispose() {
    _hostCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSavedCredentials() async {
    final sp = await SharedPreferences.getInstance();
    if (!mounted) return;
    _hostCtrl.text = sp.getString('router_host') ?? '10.10.10.1';
    _userCtrl.text = sp.getString('router_user') ?? 'admin';
    _passCtrl.text = sp.getString('router_pass') ?? '';

    if (_passCtrl.text.isNotEmpty) {
      await _doLogin();
    } else {
      setState(() {});
    }
  }

  Future<void> _doLogin() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _connectionMsg = 'جاري الاتصال بالراوتر...';
    });

    try {
      final host = _hostCtrl.text.trim();
      final user = _userCtrl.text.trim();
      final pass = _passCtrl.text;

      await MikrotikService().run(host, user, pass, '/ip/hotspot/user/print');

      final sp = await SharedPreferences.getInstance();
      await sp.setString('router_host', host);
      await sp.setString('router_user', user);
      await sp.setString('router_pass', pass);

      if (!mounted) return;
      setState(() {
        _isConnected = true;
        _isLoading = false;
        _connectionMsg = '';
      });

      await PrinterService.autoConnect();
      await _loadHotspotUsers();
      if (mounted) setState(() {});
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _connectionMsg = 'تعذر الاتصال، تأكد من الـ IP وبيانات الدخول';
      });
    }
  }

  Future<void> _loadHotspotUsers() async {
    if (!mounted || !_isConnected) return;
    setState(() => _loadingCards = true);

    try {
      final host = _hostCtrl.text.trim();
      final user = _userCtrl.text.trim();
      final pass = _passCtrl.text;
      final api = MikrotikService();

      final activeRaw =
          await api.run(host, user, pass, '/ip/hotspot/active/print');
      final allUsersRaw =
          await api.run(host, user, pass, '/ip/hotspot/user/print');

      final activeNames = activeRaw
          .map((m) => (m['user'] ?? m['name'] ?? '').toString().trim())
          .where((n) => n.isNotEmpty)
          .toSet();

      final activeList = >[];
      final expiredList = >[];

      for (final u in allUsersRaw) {
        final name = (u['name'] ?? '').toString().trim();
        if (name.isEmpty || name == 'default-trial') continue;

        final id = (u['.id'] ?? '').toString().trim();
        final profile = (u['profile'] ?? '').toString().trim();
        final uptimeStr = (u['uptime'] ?? '0s').toString().trim();
        final uptimeSec = parseTime(uptimeStr);
        final limitSec = parseTime((u['limit-uptime'] ?? '').toString().trim());

        final bytesIn =
            int.tryParse((u['bytes-in'] ?? '0').toString().trim()) ?? 0;
        final bytesOut =
            int.tryParse((u['bytes-out'] ?? '0').toString().trim()) ?? 0;
        final usedBytes = bytesIn + bytesOut;
        final limitBytes =
            int.tryParse((u['limit-bytes-total'] ?? '0').toString().trim()) ??
                0;

        final isOnline = activeNames.contains(name);
        final timeExpired = limitSec > 0 && uptimeSec >= limitSec;
        final quotaExpired = limitBytes > 0 && usedBytes >= limitBytes;

        final item = <String, String>{
          '.id': id,
          'name': name,
          'profile': profile,
          'uptime': uptimeStr,
          'bytes': '${(usedBytes / (1024 * 1024)).toStringAsFixed(1)} MB',
        };

        if (isOnline) {
          activeList.add(item);
        } else if (timeExpired || quotaExpired) {
          expiredList.add(item);
        }
      }

      if (!mounted) return;
      setState(() {
        _activeUsers = activeList;
        _expiredUsers = expiredList;
        _loadingCards = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingCards = false);
    }
  }

  Future<String?> _resolveUserId(
    MikrotikService api,
    String host,
    String user,
    String pass,
    String name,
    String currentId,
  ) async {
    if (currentId.isNotEmpty) return currentId;
    final list = await api.run(host, user, pass, '/ip/hotspot/user/print');
    for (final row in list) {
      if ((row['name'] ?? '').toString().trim() == name) {
        final foundId = (row['.id'] ?? '').toString().trim();
        if (foundId.isNotEmpty) return foundId;
      }
    }
    return null;
  }

  Future<void> _removeLocalNetCard(String username) async {
    if (!DbService.netCardsBox.isOpen) return;
    final keysToDelete = <dynamic>[];
    for (final entry in DbService.netCardsBox.toMap().entries) {
      final val = entry.value;
      if (val is Map && val['username']?.toString().trim() == username) {
        keysToDelete.add(entry.key);
      }
    }
    for (final k in keysToDelete) {
      await DbService.netCardsBox.delete(k);
    }
  }

  Future<void> _deleteHotspotUser(Map<String, String> item) async {
    final name = (item['name'] ?? '').toString().trim();
    if (name.isEmpty) return;

    final confirm = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: Colors.white,
            title: const Text('حذف الكارت؟'),
            content: Text('هل تريد حذف الكارت ($name) من الراوتر؟'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('إلغاء'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text(
                  'حذف',
                  style: TextStyle(color: AppColors.error),
                ),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirm || !mounted) return;

    try {
      final host = _hostCtrl.text.trim();
      final user = _userCtrl.text.trim();
      final pass = _passCtrl.text;
      final api = MikrotikService();

      final targetId = await _resolveUserId(
        api,
        host,
        user,
        pass,
        name,
        (item['.id'] ?? '').toString().trim(),
      );

      if (targetId == null || targetId.isEmpty) {
        throw Exception('user id not found');
      }

      final res = await api.run(
        host,
        user,
        pass,
        '/ip/hotspot/user/remove',
        ['=.id=$targetId'],
      );
      if (res.any((m) => m['__type__'] == '!trap')) {
        throw Exception('remove failed');
      }

      await _removeLocalNetCard(name);
      await _loadHotspotUsers();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم حذف الكارت $name'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر حذف الكارت من الراوتر'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _deleteAllExpired() async {
    if (_expiredUsers.isEmpty || !mounted) return;

    final confirm = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: Colors.white,
            title: const Text('حذف الكروت المنتهية؟'),
            content:
                Text('سيتم حذف ${_expiredUsers.length} كارت منتهي من الراوتر.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('إلغاء'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text(
                  'حذف الكل',
                  style: TextStyle(color: AppColors.error),
                ),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirm || !mounted) return;

    try {
      final host = _hostCtrl.text.trim();
      final user = _userCtrl.text.trim();
      final pass = _passCtrl.text;
      final api = MikrotikService();

      for (final item in List>.from(_expiredUsers)) {
        final name = (item['name'] ?? '').toString().trim();
        final targetId = await _resolveUserId(
          api,
          host,
          user,
          pass,
          name,
          (item['.id'] ?? '').toString().trim(),
        );
        if (targetId != null && targetId.isNotEmpty) {
          final res = await api.run(
            host,
            user,
            pass,
            '/ip/hotspot/user/remove',
            ['=.id=$targetId'],
          );
          if (res.any((m) => m['__type__'] == '!trap')) {
            throw Exception('remove failed');
          }
          if (name.isNotEmpty) {
            await _removeLocalNetCard(name);
          }
        }
      }

      await _loadHotspotUsers();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم حذف الكروت المنتهية'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('حدث خطأ أثناء حذف الكروت المنتهية'),
          backgroundColor: AppColors.error,
        ),
      );
    }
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
          TextField(
            controller: _hostCtrl,
            decoration: const InputDecoration(labelText: 'Server IP'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _userCtrl,
            decoration: const InputDecoration(labelText: 'اسم المستخدم (User)'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _passCtrl,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'كلمة السر (Password)'),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _doLogin,
              child: _isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('دخول / CONNECT'),
            ),
          ),
          if (_connectionMsg.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                _connectionMsg,
                style: const TextStyle(
                  color: AppColors.error,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _renderHotspotUsersList({
    required String title,
    required Color badgeColor,
    required List> users,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(radius: 6, backgroundColor: badgeColor),
              const SizedBox(width: 8),
              Text(
                '$title (${users.length})',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (users.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'لا توجد كروت في هذا القسم',
                style: TextStyle(color: AppColors.textLight, fontSize: 13),
              ),
            )
          else
            ...users.map(
              (u) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            u['name'] ?? '',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            'باقة: ${u['profile'] ?? '-'} | استهلاك: ${u['bytes'] ?? '0 MB'} | مدة: ${u['uptime'] ?? '0s'}',
                            style: const TextStyle(
                              color: AppColors.textLight,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
                        color: AppColors.error,
                      ),
                      onPressed: () => _deleteHotspotUser(u),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMainView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.black12),
            ),
            child: Column(
              children: [
                const Text(
                  'اختر فئة الكارت',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: ['20', '50', '100', '200'].map((p) {
                    final selected = _profile == p;
                    return GestureDetector(
                      onTap: () => setState(() => _profile = p),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color:
                              selected ? AppColors.primary : AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          p,
                          style: TextStyle(
                            color: selected ? Colors.white : AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                Text(
                  '${quotaFor(_profile)} جيجا - ${daysForProfile(_profile)} يوم',
                  style: const TextStyle(
                    color: AppColors.textLight,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'عدد الكروت:',
                      style: TextStyle(color: AppColors.primary, fontSize: 16),
                    ),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.remove_circle,
                            color: AppColors.error,
                          ),
                          onPressed: () {
                            if (_count > 1) setState(() => _count--);
                          },
                        ),
                        Text(
                          '$_count',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.add_circle,
                            color: AppColors.success,
                          ),
                          onPressed: () => setState(() => _count++),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _busy ? null : _create,
                    child: Text(_busy ? '...' : 'إنشاء'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _busy ? null : _print,
              child: const Text(
                'طباعة',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.background,
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
              ),
              onPressed: _pickPrinter,
              icon: const Icon(Icons.bluetooth),
              label: Text(
                PrinterService.printerName == 'غير متصلة'
                    ? 'توصيل الطابعة'
                    : 'الطابعة: ${PrinterService.printerName}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_msg.isNotEmpty)
            Text(
              _msg,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          if (_created.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.black12),
              ),
              child: Column(
                children: [
                  const Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      'الكروت الجاهزة',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ..._created.map(
                    (c) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        children: [
                          const Text(
                            'FAZLAKA',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 3,
                              color: AppColors.primary,
                            ),
                          ),
                          const Text(
                            '01016620065 - 01141418040',
                            style: TextStyle(color: AppColors.textLight),
                          ),
                          const Text(
                            '------------------------------',
                            style: TextStyle(color: AppColors.textLight),
                          ),
                          Text(
                            c,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                          Text(
                            'Price: $_profile | Quota: ${quotaFor(_profile)}GB',
                            style: const TextStyle(color: AppColors.textLight),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'النشطة (${_activeUsers.length}) | المنتهية (${_expiredUsers.length})',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                  fontSize: 15,
                ),
              ),
              Row(
                children: [
                  if (_expiredUsers.isNotEmpty)
                    TextButton.icon(
                      onPressed: _loadingCards ? null : _deleteAllExpired,
                      icon: const Icon(
                        Icons.delete_sweep,
                        color: AppColors.error,
                        size: 18,
                      ),
                      label: const Text(
                        'حذف المنتهي',
                        style: TextStyle(color: AppColors.error, fontSize: 12),
                      ),
                    ),
                  IconButton(
                    icon: const Icon(Icons.refresh, color: AppColors.primary),
                    onPressed: _loadingCards ? null : _loadHotspotUsers,
                  ),
                ],
              ),
            ],
          ),
          if (_loadingCards)
            const Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          else ...[
            _renderHotspotUsersList(
              title: 'النشطة الآن (Active)',
              badgeColor: AppColors.success,
              users: _activeUsers,
            ),
            const SizedBox(height: 12),
            _renderHotspotUsersList(
              title: 'المنتهية (Expired)',
              badgeColor: AppColors.error,
              users: _expiredUsers,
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
          if (_isConnected)
            IconButton(
              tooltip: 'تحديث الكروت',
              icon: const Icon(Icons.sync),
              onPressed: _loadingCards ? null : _loadHotspotUsers,
            ),
          if (_isConnected)
            IconButton(
              tooltip: 'تغيير بيانات الراوتر',
              icon: const Icon(Icons.settings_ethernet),
              onPressed: () => setState(() => _isConnected = false),
            ),
        ],
      ),
      body: _isConnected ? _buildMainView() : _buildLoginView(),
    );
  }

  Future<void> _pickPrinter() async {
    final ok = await PrinterService.pickAndConnect();
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'تم الاتصال بالطابعة' : 'تعذر الاتصال'),
      ),
    );
  }

  Future<void> _create() async {
    if (!mounted) return;
    setState(() {
      _busy = true;
      _msg = '';
      _created = [];
    });

    try {
      final host = _hostCtrl.text.trim();
      final user = _userCtrl.text.trim();
      final pass = _passCtrl.text;
      final rnd = Random();
      final names = <String>[];

      for (int i = 0; i < _count; i++) {
        names.add('${1000000 + rnd.nextInt(9000000)}');
      }

      final todayStr = DateTime.now().toIso8601String().substring(0, 10);
      final api = MikrotikService();

      for (final name in names) {
        final res = await api.run(
          host,
          user,
          pass,
          '/ip/hotspot/user/add',
          [
            '=name=$name',
            '=password=',
            '=profile=$_profile',
            '=server=all',
            '=comment=created:$todayStr',
          ],
        );
        if (res.any((m) => m['__type__'] == '!trap')) {
          throw Exception('create failed');
        }

        final check = await api.run(
          host,
          user,
          pass,
          '/ip/hotspot/user/print',
        );
        final found = check.where((m) => m['name'] == name).toList();
        if (found.isEmpty) throw Exception('not found');

        final id = found.first['.id'] ?? '';
        if (id.isNotEmpty) {
          await api.run(
            host,
            user,
            pass,
            '/ip/hotspot/user/set',
            [
              '=.id=$id',
              '=limit-uptime=${daysForProfile(_profile)}d',
              '=limit-bytes-total=${bytesFor(_profile)}',
            ],
          );
        }

        final card = NetCard(
          id: '${DateTime.now().millisecondsSinceEpoch}_$name',
          username: name,
          password: '',
          profile: _profile,
          date: todayStr,
        );
        await DbService.saveNetCard(card);
      }

      final priceValue = double.tryParse(_profile) ?? 0.0;
      await DbService.sellNetCard(_count * priceValue);
      await _loadHotspotUsers();

      if (!mounted) return;
      setState(() {
        _created = names;
        _msg = 'تم إنشاء $_count كارت بنجاح';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _msg = 'تعذر إنشاء الكارت، تأكد من اتصال الراوتر');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _print() async {
    if (_created.isEmpty) {
      if (mounted) setState(() => _msg = 'أنشئ كارت أولاً');
      return;
    }

    if (!PrinterService.isConnected) {
      if (mounted) setState(() => _msg = 'الطابعة غير متصلة');
      return;
    }

    for (final num in _created) {
      await PrinterService.printNetCard(num, _profile, quotaFor(_profile));
    }
    if (mounted) setState(() => _msg = 'تمت الطباعة');
  }
}
