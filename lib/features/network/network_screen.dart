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
  bool ar = true;
  int _tab = 0; // 0 = إنشاء، 1 = إدارة

  final _hostCtrl = TextEditingController(text: '10.10.10.1');
  final _userCtrl = TextEditingController(text: 'admin');
  final _passCtrl = TextEditingController();

  bool _connected = false;
  bool _loading = false;
  String _msg = '';

  String _profile = '20';
  int _count = 1;
  List<String> _created = [];

  List> _active = [];
  List> _all = [];
  bool _showActive = true;
  String _search = '';
  final _searchCtrl = TextEditingController();

  final _mikrotik = MikrotikService();

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  @override
  void dispose() {
    _hostCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSaved() async {
    final sp = await SharedPreferences.getInstance();
    if (!mounted) return;
    _hostCtrl.text = sp.getString('router_host') ?? '10.10.10.1';
    _userCtrl.text = sp.getString('router_user') ?? 'admin';
    _passCtrl.text = sp.getString('router_pass') ?? '';
    if (_passCtrl.text.isNotEmpty) {
      await _login();
    } else {
      setState(() {});
    }
  }

  Future<void> _login() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _msg = '';
    });

    try {
      final host = _hostCtrl.text.trim();
      final user = _userCtrl.text.trim();
      final pass = _passCtrl.text;

      await _mikrotik.run(host, user, pass, '/ip/hotspot/user/print');

      final sp = await SharedPreferences.getInstance();
      await sp.setString('router_host', host);
      await sp.setString('router_user', user);
      await sp.setString('router_pass', pass);

      await PrinterService.autoConnect();
      await _loadCards();

      if (!mounted) return;
      setState(() {
        _connected = true;
        _loading = false;
        _msg = '';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _connected = false;
        _loading = false;
        _msg = ar ? 'تعذر الاتصال' : 'Cannot connect';
      });
    }
  }

  Future<void> _loadCards() async {
    if (!mounted) return;
    setState(() => _loading = true);

    try {
      final host = _hostCtrl.text.trim();
      final user = _userCtrl.text.trim();
      final pass = _passCtrl.text;

      final activeRaw =
          await _mikrotik.run(host, user, pass, '/ip/hotspot/active/print');
      final allRaw =
          await _mikrotik.run(host, user, pass, '/ip/hotspot/user/print');

      final activeList = activeRaw
          .map((m) => m.map((k, v) => MapEntry(k.toString(), v.toString())))
          .toList();

      final allList = allRaw
          .where((m) =>
              (m['name'] ?? '').toString().isNotEmpty &&
              (m['name'] ?? '').toString() != 'default-trial')
          .map((m) => m.map((k, v) => MapEntry(k.toString(), v.toString())))
          .toList();

      if (!mounted) return;
      setState(() {
        _active = activeList;
        _all = allList;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _create() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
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

      for (final name in names) {
        final res = await _mikrotik.run(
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

        final check =
            await _mikrotik.run(host, user, pass, '/ip/hotspot/user/print');
        final found = check.where((m) => m['name'] == name).toList();
        if (found.isEmpty) throw Exception('not found');

        final id = found.first['.id'] ?? '';
        if (id.isNotEmpty) {
          await _mikrotik.run(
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
      await _loadCards();

      if (!mounted) return;
      setState(() {
        _created = names;
        _loading = false;
        _msg = ar ? 'تم إنشاء ${names.length} كارت' : 'Created ${names.length} cards';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _msg = ar ? 'تعذر إنشاء الكارت' : 'Cannot create card';
      });
    }
  }

  Future<void> _print() async {
    if (_created.isEmpty) {
      if (mounted) {
        setState(() => _msg = ar ? 'أنشئ كارت أولاً' : 'Create a card first');
      }
      return;
    }

    if (!PrinterService.isConnected) {
      if (mounted) {
        setState(() => _msg = ar ? 'اختر الطابعة أولاً' : 'Choose printer first');
      }
      return;
    }

    for (final num in _created) {
      await PrinterService.printNetCard(num, _profile, quotaFor(_profile));
    }

    if (!mounted) return;
    setState(() => _msg = ar ? 'تمت الطباعة' : 'Printed');
  }

  Future<void> _kickActive(Map<String, String> m) async {
    final id = (m['.id'] ?? '').trim();
    if (id.isEmpty) return;
    await _mikrotik.run(
      _hostCtrl.text.trim(),
      _userCtrl.text.trim(),
      _passCtrl.text,
      '/ip/hotspot/active/remove',
      ['=.id=$id'],
    );
    await _loadCards();
  }

  Future<void> _kickAllActive() async {
    for (final m in List>.from(_active)) {
      final id = (m['.id'] ?? '').trim();
      if (id.isNotEmpty) {
        await _mikrotik.run(
          _hostCtrl.text.trim(),
          _userCtrl.text.trim(),
          _passCtrl.text,
          '/ip/hotspot/active/remove',
          ['=.id=$id'],
        );
      }
    }
    await _loadCards();
  }

  Future<void> _deleteExpiredUsers() async {
    final host = _hostCtrl.text.trim();
    final user = _userCtrl.text.trim();
    final pass = _passCtrl.text;

    final activeNames = _active
        .map((m) => (m['user'] ?? m['name'] ?? '').trim())
        .where((n) => n.isNotEmpty)
        .toSet();

    for (final u in List>.from(_all)) {
      final name = (u['name'] ?? '').trim();
      final id = (u['.id'] ?? '').trim();
      if (name.isEmpty || id.isEmpty || activeNames.contains(name)) continue;

      final uptimeSec = parseTime((u['uptime'] ?? '0s').trim());
      final limitSec = parseTime((u['limit-uptime'] ?? '').trim());
      final bytesIn = int.tryParse((u['bytes-in'] ?? '0').trim()) ?? 0;
      final bytesOut = int.tryParse((u['bytes-out'] ?? '0').trim()) ?? 0;
      final usedBytes = bytesIn + bytesOut;
      final limitBytes = int.tryParse((u['limit-bytes-total'] ?? '0').trim()) ?? 0;

      final isExpired = (limitSec > 0 && uptimeSec >= limitSec) ||
          (limitBytes > 0 && usedBytes >= limitBytes);

      if (isExpired) {
        await _mikrotik.run(
          host,
          user,
          pass,
          '/ip/hotspot/user/remove',
          ['=.id=$id'],
        );
      }
    }
    await _loadCards();
  }

  Future<void> _deleteSingleUser(Map<String, String> u) async {
    final id = (u['.id'] ?? '').trim();
    if (id.isEmpty) return;
    await _mikrotik.run(
      _hostCtrl.text.trim(),
      _userCtrl.text.trim(),
      _passCtrl.text,
      '/ip/hotspot/user/remove',
      ['=.id=$id'],
    );
    await _loadCards();
  }

  List> get _filtered {
    final list = _showActive ? _active : _all;
    if (_search.trim().isEmpty) return list;
    final q = _search.trim().toLowerCase();
    return list.where((m) {
      final name = (m['name'] ?? m['user'] ?? '').toLowerCase();
      final profile = (m['profile'] ?? '').toLowerCase();
      final address = (m['address'] ?? '').toLowerCase();
      return name.contains(q) || profile.contains(q) || address.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFDFF5F2),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A3D3E),
        title: const Text('FAZLAKA - الشبكة', style: TextStyle(color: Colors.white)),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: () => setState(() => ar = !ar),
            child: Text(
              ar ? 'EN' : 'عربي',
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
      body: !_connected ? _buildLogin() : _buildMain(),
    );
  }

  Widget _buildLogin() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'FAZLAKA',
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0A3D3E),
            ),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _hostCtrl,
            decoration: InputDecoration(
              labelText: 'Server IP',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _userCtrl,
            decoration: InputDecoration(
              labelText: ar ? 'اسم المستخدم' : 'Username',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passCtrl,
            obscureText: true,
            decoration: InputDecoration(
              labelText: ar ? 'كلمة السر' : 'Password',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0A3D3E),
              ),
              onPressed: _loading ? null : _login,
              child: Text(
                ar ? 'دخول / CONNECT' : 'Login',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          if (_msg.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                _msg,
                style: const TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMain() {
    return Column(
      children: [
        Container(
          color: const Color(0xFF0A3D3E),
          child: Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => setState(() => _tab = 0),
                  child: Text(
                    ar ? 'إنشاء كروت' : 'Create',
                    style: TextStyle(
                      color: _tab == 0 ? Colors.white : Colors.white70,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: TextButton(
                  onPressed: () {
                    setState(() => _tab = 1);
                    _loadCards();
                  },
                  child: Text(
                    ar ? 'إدارة الكروت' : 'Manage',
                    style: TextStyle(
                      color: _tab == 1 ? Colors.white : Colors.white70,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(child: _tab == 0 ? _buildCreate() : _buildManage()),
      ],
    );
  }

  Widget _buildCreate() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Row(
                  children: ['20', '50']
                      .map(
                        (p) => Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: GestureDetector(
                              onTap: () => setState(() => _profile = p),
                              child: Container(
                                height: 58,
                                decoration: BoxDecoration(
                                  color: _profile == p
                                      ? const Color(0xFF0A3D3E)
                                      : const Color(0xFFEDEDED),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  p,
                                  style: TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                    color: _profile == p
                                        ? Colors.white
                                        : Colors.black,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 8),
                Row(
                  children: ['100', '200']
                      .map(
                        (p) => Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: GestureDetector(
                              onTap: () => setState(() => _profile = p),
                              child: Container(
                                height: 58,
                                decoration: BoxDecoration(
                                  color: _profile == p
                                      ? const Color(0xFF0A3D3E)
                                      : const Color(0xFFEDEDED),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  p,
                                  style: TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                    color: _profile == p
                                        ? Colors.white
                                        : Colors.black,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      ar ? 'عدد الكروت' : 'Count',
                      style: const TextStyle(fontSize: 16),
                    ),
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => setState(() => _count++),
                          icon: const Icon(Icons.add),
                        ),
                        Text(
                          '$_count',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            if (_count > 1) setState(() => _count--);
                          },
                          icon: const Icon(Icons.remove),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0A3D3E),
              ),
              onPressed: _loading ? null : _create,
              child: Text(
                ar ? 'انشاء' : 'Create',
                style: const TextStyle(
                  color: Colors.white,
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
            child: OutlinedButton(
              onPressed: _print,
              child: Text(
                ar ? 'طباعة' : 'Print',
                style: const TextStyle(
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
              onPressed: () async {
                await PrinterService.pickAndConnect();
                if (mounted) setState(() {});
              },
              icon: const Icon(Icons.bluetooth),
              label: Text(
                PrinterService.printerName == 'غير متصلة'
                    ? (ar ? 'توصيل الطابعة' : 'Connect Printer')
                    : PrinterService.printerName,
              ),
            ),
          ),
          if (_msg.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                _msg,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          if (_created.isNotEmpty) ...[
            const SizedBox(height: 12),
            ..._created.map(
              (num) => Card(
                child: ListTile(
                  title: Text(
                    num,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text('Price: $_profile'),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildManage() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                    ),
                    onPressed: _kickAllActive,
                    child: Text(
                      ar ? 'اخراج الكل' : 'Kick All',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                    onPressed: _deleteExpiredUsers,
                    child: Text(
                      ar ? 'حذف المنتهية' : 'Delete Expired',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        _showActive ? const Color(0xFF0A3D3E) : Colors.white,
                  ),
                  onPressed: () => setState(() {
                    _showActive = true;
                    _search = '';
                    _searchCtrl.clear();
                  }),
                  child: Text(
                    ar ? 'المتصلين الآن' : 'Online',
                    style: TextStyle(
                      color:
                          _showActive ? Colors.white : const Color(0xFF0A3D3E),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        !_showActive ? const Color(0xFF0A3D3E) : Colors.white,
                  ),
                  onPressed: () => setState(() {
                    _showActive = false;
                    _search = '';
                    _searchCtrl.clear();
                  }),
                  child: Text(
                    ar ? 'كل الكروت' : 'All Cards',
                    style: TextStyle(
                      color:
                          !_showActive ? Colors.white : const Color(0xFF0A3D3E),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _search = v),
            decoration: InputDecoration(
              hintText: ar ? 'بحث...' : 'Search...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        Text(
          ar
              ? 'النشط: ${_active.length} | الكروت: ${_all.length}'
              : 'Active: ${_active.length} | Cards: ${_all.length}',
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  itemCount: _filtered.length,
                  itemBuilder: (_, i) {
                    final m = _filtered[i];
                    final name = m['name'] ?? m['user'] ?? '';
                    if (_showActive) {
                      return Card(
                        child: ListTile(
                          title: Text(name),
                          subtitle: Text(
                            '${m['address'] ?? ''} - ${m['uptime'] ?? ''}',
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.logout, color: Colors.red),
                            onPressed: () => _kickActive(m),
                          ),
                        ),
                      );
                    }
                    return Card(
                      child: ListTile(
                        title: Text(name),
                        subtitle: Text('باقة: ${m['profile'] ?? '-'}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _deleteSingleUser(m),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
