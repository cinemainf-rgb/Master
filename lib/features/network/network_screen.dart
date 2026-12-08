import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/mikrotik_service.dart';
import '../../services/printer_service.dart';
import '../../services/db_service.dart';
import '../../data/models/net_card.dart';

// متوافق مع MikroTik 5.18 - مفيش limit-bytes-total في 5.18
int _daysForProfile(String p) {
  if (p == '20') return 1;
  if (p == '50') return 3;
  if (p == '100') return 7;
  if (p == '200') return 15;
  return 1;
}

String _quotaFor(String p) {
  if (p == '20') return '2';
  if (p == '50') return '5';
  if (p == '100') return '12';
  if (p == '200') return '30';
  return '2';
}

// في 5.18 بنقسم الكوتا نصين in / out
int _bytesInFor(String p) {
  final totalGB = int.tryParse(_quotaFor(p)) ?? 2;
  return (totalGB * 1024 * 1024 * 1024) ~/ 2;
}

int _bytesOutFor(String p) {
  final totalGB = int.tryParse(_quotaFor(p)) ?? 2;
  return (totalGB * 1024 * 1024 * 1024) ~/ 2;
}

int _parseTime(String s) {
  s = s.trim();
  if (s.isEmpty) return 0;
  int total = 0;
  final reg = RegExp(r'(\d+)([dhms])');
  for (final m in reg.allMatches(s)) {
    final v = int.tryParse(m.group(1) ?? '0') ?? 0;
    final unit = m.group(2);
    if (unit == 'd') total += v * 86400;
    if (unit == 'h') total += v * 3600;
    if (unit == 'm') total += v * 60;
    if (unit == 's') total += v;
  }
  if (total == 0) total = int.tryParse(s) ?? 0;
  return total;
}

bool isExpiredReal(Map<String, String> u) {
  final profile = u['profile'] ?? '';
  final days = _daysForProfile(profile);
  final comment = u['comment'] ?? '';
  if (comment.contains('created:')) {
    try {
      final dateStr = comment.split('created:')[1].split(' ')[0].split('|')[0].trim();
      final created = DateTime.parse(dateStr);
      if (DateTime.now().difference(created).inDays >= days) return true;
      return false;
    } catch (_) {}
  }
  final limitTime = u['limit-uptime'] ?? '';
  final up = u['uptime'] ?? '';
  if (limitTime.isNotEmpty) {
    if (_parseTime(limitTime) > 0 && _parseTime(up) >= _parseTime(limitTime)) return true;
  }
  // 5.18 : in / out منفصلين، مفيش total
  final limitIn = int.tryParse(u['limit-bytes-in'] ?? '0') ?? 0;
  final limitOut = int.tryParse(u['limit-bytes-out'] ?? '0') ?? 0;
  final inBytes = int.tryParse(u['bytes-in'] ?? '0') ?? 0;
  final outBytes = int.tryParse(u['bytes-out'] ?? '0') ?? 0;
  if (limitIn > 0 && inBytes >= limitIn) return true;
  if (limitOut > 0 && outBytes >= limitOut) return true;
  return false;
}

class NetworkScreen extends StatefulWidget {
  const NetworkScreen({super.key});
  @override
  State<NetworkScreen> createState() => _NetworkScreenState();
}

class _NetworkScreenState extends State<NetworkScreen> {
  bool ar = true;
  int _tab = 0;

  final _hostCtrl = TextEditingController(text: '10.10.10.1');
  final _userCtrl = TextEditingController(text: 'admin');
  final _passCtrl = TextEditingController();

  bool _connected = false;
  bool _loadingLogin = false;
  bool _loadingCards = false;
  String _msg = '';

  String _profile = '20';
  int _count = 1;
  List<NetCard> _created = [];

  List<Map<String, String>> _active = [];
  List<Map<String, String>> _all = [];
  bool _showActive = true;
  String _search = '';
  final _searchCtrl = TextEditingController();

  final _mikrotik = MikrotikService();

  String get _host => _hostCtrl.text.trim();
  String get _user => _userCtrl.text.trim();
  String get _pass => _passCtrl.text;
  bool get _printerConnected => PrinterService.isConnected;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final sp = await SharedPreferences.getInstance();
    _hostCtrl.text = sp.getString('router_host') ?? '10.10.10.1';
    _userCtrl.text = sp.getString('router_user') ?? 'admin';
    _passCtrl.text = sp.getString('router_pass') ?? '';
    if (!mounted) return;
    setState(() {});
    if (_passCtrl.text.isNotEmpty) _login();
  }

  Future<void> _login() async {
    setState(() { _loadingLogin = true; _msg = ''; });
    bool ok = false;
    try {
      await _mikrotik.run(_host, _user, _pass, '/ip/hotspot/user/print');
      ok = true;
    } catch (_) { ok = false; }
    if (ok) {
      final sp = await SharedPreferences.getInstance();
      await sp.setString('router_host', _host);
      await sp.setString('router_user', _user);
      await sp.setString('router_pass', _pass);
      await PrinterService.autoConnect();
      await _loadCards();
    }
    if (!mounted) return;
    setState(() { _connected = ok; _loadingLogin = false; _msg = ok ? '' : (ar ? 'تعذر الاتصال' : 'Cannot connect'); });
  }

  Future<void> _loadCards() async {
    setState(() => _loadingCards = true);
    try {
      final users = await _mikrotik.run(_host, _user, _pass, '/ip/hotspot/user/print');
      for (final u in users) {
        if (!isExpiredReal(u)) continue;
        if ((u['disabled'] ?? 'false') == 'true') continue;
        final id = u['.id'] ?? '';
        if (id.isNotEmpty) {
          try { await _mikrotik.run(_host, _user, _pass, '/ip/hotspot/user/set', ['=numbers=$id', '=disabled=yes']); } catch (_) {}
        }
      }
      _active = await _mikrotik.run(_host, _user, _pass, '/ip/hotspot/active/print');
      _all = await _mikrotik.run(_host, _user, _pass, '/ip/hotspot/user/print');
    } catch (_) {}
    if (!mounted) return;
    setState(() => _loadingCards = false);
  }

  Future<void> _create() async {
    setState(() { _msg = ''; });
    try {
      final now = DateTime.now();
      final todayStr = now.toIso8601String().substring(0, 10);
      final List<NetCard> made = [];
      for (int i = 0; i < _count; i++) {
        final name = (1000000 + (DateTime.now().millisecondsSinceEpoch % 9000000 + i * 137) % 9000000).toString();
        await _mikrotik.run(_host, _user, _pass, '/ip/hotspot/user/add', ['=name=$name', '=password=', '=profile=$_profile', '=server=all', '=comment=created:$todayStr']);
        final check = await _mikrotik.run(_host, _user, _pass, '/ip/hotspot/user/print');
        final found = check.where((m) => m['name'] == name).toList();
        if (found.isEmpty) continue;
        final id = found.first['.id'] ?? '';
        if (id.isNotEmpty) {
          final d = _daysForProfile(_profile);
          final bin = _bytesInFor(_profile);
          final bout = _bytesOutFor(_profile);
          // 5.18 : بنبعت in و out منفصلين
          await _mikrotik.run(_host, _user, _pass, '/ip/hotspot/user/set', ['=numbers=$id', '=limit-uptime=${d}d', '=limit-bytes-in=$bin', '=limit-bytes-out=$bout']);
        }
        final card = NetCard(id: id.isNotEmpty ? id : name, username: name, password: '', profile: _profile, date: todayStr);
        await DbService.saveNetCard(card);
        await DbService.sellNetCard(double.tryParse(_profile) ?? 0);
        made.add(card);
      }
      setState(() { _created = made; _msg = made.isNotEmpty ? (ar ? 'تم إنشاء ${made.length} كارت' : 'Created ${made.length} cards') : (ar ? 'تعذر إنشاء الكارت' : 'Cannot create card'); });
    } catch (_) {
      setState(() => _msg = ar ? 'تعذر إنشاء الكارت' : 'Cannot create card');
    }
  }

  Future<void> _print() async {
    if (_created.isEmpty) {
      setState(() => _msg = ar ? 'أنشئ كارت أولاً' : 'Create a card first');
      return;
    }
    if (!_printerConnected) {
      await PrinterService.autoConnect();
      if (!PrinterService.isConnected) {
        setState(() => _msg = ar ? 'اختر الطابعة أولاً' : 'Choose printer first');
        return;
      }
    }
    for (final c in _created) {
      final q = _quotaFor(c.profile);
      await PrinterService.printNetCard(c.username, c.profile, q);
    }
    setState(() => _msg = ar ? 'تمت الطباعة' : 'Printed');
  }

  Future<bool> _confirm(String title, String content) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(ar ? 'لا' : 'No')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(ar ? 'نعم' : 'Yes', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold))),
        ],
      ),
    );
    return r == true;
  }

  Future<void> _kickAllWithConfirm() async {
    final ok = await _confirm(ar ? 'اخراج الكل؟' : 'Kick All?', ar ? 'هتخرج كل المتصلين دلوقتي، متأكد؟' : 'Kick all active users?');
    if (!ok) return;
    for (final m in _active) {
      final id = m['.id'] ?? '';
      if (id.isNotEmpty) { try { await _mikrotik.run(_host, _user, _pass, '/ip/hotspot/active/remove', ['=numbers=$id']); } catch (_) {} }
    }
    await _loadCards();
    setState(() => _msg = ar ? 'تم اخراج الكل' : 'Kicked all');
  }

  Future<void> _deleteExpiredWithConfirm() async {
    final ok = await _confirm(ar ? 'حذف المنتهية؟' : 'Delete Expired?', ar ? 'هيمسح كل الكروت المنتهية المعطلة، متأكد؟' : 'Delete all expired disabled cards?');
    if (!ok) return;
    int deleted = 0;
    try {
      final users = await _mikrotik.run(_host, _user, _pass, '/ip/hotspot/user/print');
      for (final u in users) {
        if ((u['disabled'] ?? 'false') != 'true') continue;
        final id = u['.id'] ?? '';
        if (id.isNotEmpty) { try { await _mikrotik.run(_host, _user, _pass, '/ip/hotspot/user/remove', ['=numbers=$id']); deleted++; } catch (_) {} }
      }
    } catch (_) {}
    await _loadCards();
    setState(() => _msg = ar ? 'تم حذف $deleted' : 'Deleted $deleted');
  }

  List<Map<String, String>> get _filtered {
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
        actions: [TextButton(onPressed: () => setState(() => ar = !ar), child: Text(ar ? 'EN' : 'عربي', style: const TextStyle(color: Colors.white)))],
      ),
      body: !_connected ? _buildLogin() : _buildMain(),
    );
  }

  Widget _buildLogin() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        const SizedBox(height: 20),
        const Text('FAZLAKA', style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Color(0xFF0A3D3E))),
        const SizedBox(height: 24),
        TextField(controller: _hostCtrl, decoration: InputDecoration(labelText: 'Server IP', filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)))),
        const SizedBox(height: 12),
        TextField(controller: _userCtrl, decoration: InputDecoration(labelText: ar ? 'اسم المستخدم' : 'Username', filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)))),
        const SizedBox(height: 12),
        TextField(controller: _passCtrl, obscureText: true, decoration: InputDecoration(labelText: ar ? 'كلمة السر' : 'Password', filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)))),
        const SizedBox(height: 24),
        SizedBox(width: double.infinity, height: 52, child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0A3D3E)), onPressed: _loadingLogin ? null : _login, child: Text(ar ? 'دخول / CONNECT' : 'Login', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)))),
        if (_msg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_msg, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold))),
      ]),
    );
  }

  Widget _buildMain() {
    return Column(children: [
      Container(
        color: const Color(0xFF0A3D3E),
        child: Row(children: [
          Expanded(child: TextButton(onPressed: () => setState(() => _tab = 0), child: Text(ar ? 'إنشاء كروت' : 'Create', style: TextStyle(color: _tab == 0 ? Colors.white : Colors.white70, fontWeight: FontWeight.bold)))),
          Expanded(child: TextButton(onPressed: () { setState(() => _tab = 1); _loadCards(); }, child: Text(ar ? 'إدارة الكروت' : 'Manage', style: TextStyle(color: _tab == 1 ? Colors.white : Colors.white70, fontWeight: FontWeight.bold)))),
        ]),
      ),
      Expanded(child: _tab == 0 ? _buildCreate() : _buildManage()),
    ]);
  }

  Widget _buildCreate() {
    final qTop = _quotaFor(_profile);
    final dTop = _daysForProfile(_profile);
    final topInfo = ar ? '$qTop جيجا - $dTop يوم' : '$qTop GB - $dTop days';
    final printerText = ar ? 'الطابعة: ' : 'Printer: ';
    final printerState = _printerConnected ? (ar ? 'متصل' : 'Connected') : (ar ? 'غير متصل' : 'Not connected');
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)), child: Column(children: [
          Row(children: ['20', '50'].map((p) => Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: GestureDetector(onTap: () => setState(() => _profile = p), child: Container(height: 58, decoration: BoxDecoration(color: _profile == p ? const Color(0xFF0A3D3E) : const Color(0xFFEDEDED), borderRadius: BorderRadius.circular(14)), alignment: Alignment.center, child: Text(p, style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: _profile == p ? Colors.white : Colors.black))))))).toList()),
          const SizedBox(height: 8),
          Row(children: ['100', '200'].map((p) => Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: GestureDetector(onTap: () => setState(() => _profile = p), child: Container(height: 58, decoration: BoxDecoration(color: _profile == p ? const Color(0xFF0A3D3E) : const Color(0xFFEDEDED), borderRadius: BorderRadius.circular(14)), alignment: Alignment.center, child: Text(p, style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: _profile == p ? Colors.white : Colors.black))))))).toList()),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: const Color(0xFFDFF5F2), borderRadius: BorderRadius.circular(12)),
            child: Text(topInfo, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0A3D3E), fontSize: 16)),
          ),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(ar ? 'عدد الكروت' : 'Count', style: const TextStyle(fontSize: 16)),
            Row(children: [IconButton(onPressed: () => setState(() => _count++), icon: const Icon(Icons.add)), Text('$_count', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), IconButton(onPressed: () { if (_count > 1) setState(() => _count--); }, icon: const Icon(Icons.remove))]),
          ]),
        ])),
        const SizedBox(height: 16),
        SizedBox(width: double.infinity, height: 52, child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0A3D3E)), onPressed: _create, child: Text(ar ? 'انشاء' : 'Create', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)))),
        const SizedBox(height: 12),
        SizedBox(width: double.infinity, height: 52, child: OutlinedButton(onPressed: _print, child: Text(ar ? 'طباعة' : 'Print', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)))),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF0A3D3E))),
          child: Row(children: [
            Icon(_printerConnected ? Icons.bluetooth_connected : Icons.bluetooth_disabled, color: _printerConnected ? Colors.green : Colors.grey),
            const SizedBox(width: 8),
            Expanded(child: Text(printerText + printerState, style: const TextStyle(fontWeight: FontWeight.bold))),
            TextButton(
              onPressed: () async {
                final ok = await PrinterService.pickAndConnect();
                if (!mounted) return;
                setState(() {});
                if (!ok) setState(() => _msg = ar ? 'تعذر توصيل الطابعة' : 'Cannot connect printer');
              },
              child: Text(ar ? 'توصيل' : 'Connect'),
            ),
          ]),
        ),
        if (_msg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_msg, style: const TextStyle(fontWeight: FontWeight.bold))),
        if (_created.isNotEmpty) ...[
          const SizedBox(height: 12),
          ..._created.map((c) {
            final q = _quotaFor(c.profile);
            final d = _daysForProfile(c.profile);
            final unit = ar ? 'يوم' : 'days';
            final sub = 'Price: ' + c.profile + ' - ' + q + 'GB - ' + d.toString() + ' ' + unit;
            return Card(
              child: ListTile(
                title: Text(c.username, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                subtitle: Text(sub),
              ),
            );
          }).toList(),
        ],
      ]),
    );
  }

  Widget _buildManage() {
    final countText = ar ? 'النشط: ' + _active.length.toString() + ' | الكروت: ' + _all.length.toString() : 'Active: ' + _active.length.toString() + ' | Cards: ' + _all.length.toString();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Expanded(child: SizedBox(height: 48, child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.orange), onPressed: _kickAllWithConfirm, child: Text(ar ? 'اخراج الكل' : 'Kick All', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))))),
          const SizedBox(width: 8),
          Expanded(child: SizedBox(height: 48, child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.red), onPressed: _deleteExpiredWithConfirm, child: Text(ar ? 'حذف المنتهية' : 'Delete Expired', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))))),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [
          Expanded(child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: _showActive ? const Color(0xFF0A3D3E) : Colors.white), onPressed: () => setState(() { _showActive = true; _search = ''; _searchCtrl.clear(); }), child: Text(ar ? 'المتصلين الآن' : 'Online', style: TextStyle(color: _showActive ? Colors.white : const Color(0xFF0A3D3E))))),
          const SizedBox(width: 8),
          Expanded(child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: !_showActive ? const Color(0xFF0A3D3E) : Colors.white), onPressed: () => setState(() { _showActive = false; _search = ''; _searchCtrl.clear(); }), child: Text(ar ? 'كل الكروت' : 'All Cards', style: TextStyle(color: !_showActive ? Colors.white : const Color(0xFF0A3D3E))))),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(controller: _searchCtrl, onChanged: (v) => setState(() => _search = v), decoration: InputDecoration(hintText: ar ? 'بحث...' : 'Search...', prefixIcon: const Icon(Icons.search), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none))),
      ),
      Text(countText),
      if (_msg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_msg, style: const TextStyle(fontWeight: FontWeight.bold))),
      Expanded(
        child: _loadingCards
            ? const Center(child: CircularProgressIndicator())
            : ListView.builder(
                itemCount: _filtered.length,
                itemBuilder: (_, i) {
                  final m = _filtered[i];
                  final name = m['name'] ?? m['user'] ?? '';
                  final id = m['.id'] ?? '';
                  final isDisabled = (m['disabled'] ?? 'false') == 'true';
                  if (_showActive) {
                    final addr = m['address'] ?? '';
                    final up = m['uptime'] ?? '';
                    final subActive = addr + ' - ' + up;
                    return Card(child: ListTile(title: Text(name), subtitle: Text(subActive), trailing: IconButton(icon: const Icon(Icons.logout, color: Colors.red), onPressed: () async { try { await _mikrotik.run(_host, _user, _pass, '/ip/hotspot/active/remove', ['=numbers=$id']); } catch (_) {} await _loadCards(); })));
                  }
                  final prof = m['profile'] ?? '';
                  String stateTxt = '';
                  if (isDisabled) { stateTxt = ar ? 'معطل' : 'Disabled'; } else { stateTxt = ar ? 'شغال' : 'Active'; }
                  final subAll = prof + ' - ' + stateTxt;
                  return Card(child: ListTile(title: Text(name), subtitle: Text(subAll), trailing: isDisabled ? IconButton(icon: const Icon(Icons.check_circle, color: Colors.green), onPressed: () async { try { await _mikrotik.run(_host, _user, _pass, '/ip/hotspot/user/set', ['=numbers=$id', '=disabled=no']); } catch (_) {} await _loadCards(); }) : null));
                },
              ),
      ),
    ]);
  }

  @override
  void dispose() {
    _hostCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }
}
