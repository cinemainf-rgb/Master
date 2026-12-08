import 'package:flutter/material.dart';
import 'mikrotik_service.dart';
import 'printer_service.dart';
import 'db_service.dart';
import 'net_card.dart';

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
  List<NetCard> _created = [];

  List> _active = [];
  List> _all = [];
  bool _showActive = true;
  String _search = '';
  final _searchCtrl = TextEditingController();

  final _mikrotik = MikrotikService();
  final _printer = PrinterService();
  final _db = DbService();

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
    final host = await _db.getRouterHost() ?? '10.10.10.1';
    final user = await _db.getRouterUser() ?? 'admin';
    final pass = await _db.getRouterPass() ?? '';
    if (!mounted) return;

    _hostCtrl.text = host;
    _userCtrl.text = user;
    _passCtrl.text = pass;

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

    final host = _hostCtrl.text.trim();
    final user = _userCtrl.text.trim();
    final pass = _passCtrl.text;

    final ok = await _mikrotik.connect(
      host: host,
      username: user,
      password: pass,
    );

    if (ok) {
      await _db.saveRouter(host: host, user: user, pass: pass);
      await _printer.autoConnect();
      await _loadCards();
    }

    if (!mounted) return;
    setState(() {
      _connected = ok;
      _loading = false;
      _msg = ok ? '' : (ar ? 'تعذر الاتصال' : 'Cannot connect');
    });
  }

  Future<void> _loadCards() async {
    if (!mounted) return;
    setState(() => _loading = true);

    await _mikrotik.disableExpiredUsers();
    final activeUsers = await _mikrotik.getActiveUsers();
    final allUsers = await _mikrotik.getAllUsers();

    if (!mounted) return;
    setState(() {
      _active = activeUsers;
      _all = allUsers;
      _loading = false;
    });
  }

  Future<void> _create() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _msg = '';
    });

    final cards = await _mikrotik.createCards(profile: _profile, count: _count);
    if (cards.isNotEmpty) {
      await _db.saveMonthlySale(profile: _profile, count: cards.length);
    }

    if (!mounted) return;
    setState(() {
      _loading = false;
      if (cards.isNotEmpty) {
        _created = cards;
        _msg = ar
            ? 'تم إنشاء ${cards.length} كارت'
            : 'Created ${cards.length} cards';
      } else {
        _msg = ar ? 'تعذر إنشاء الكارت' : 'Cannot create card';
      }
    });
  }

  Future<void> _print() async {
    if (_created.isEmpty) {
      if (mounted) {
        setState(() => _msg = ar ? 'أنشئ كارت أولاً' : 'Create a card first');
      }
      return;
    }

    final ok = await _printer.printCards(_created);
    if (!mounted) return;
    setState(() {
      _msg = ok
          ? (ar ? 'تمت الطباعة' : 'Printed')
          : (ar ? 'اختر الطابعة أولاً' : 'Choose printer first');
    });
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
        title: const Text(
          'FAZLAKA - الشبكة',
          style: TextStyle(color: Colors.white),
        ),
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
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _userCtrl,
            decoration: InputDecoration(
              labelText: ar ? 'اسم المستخدم' : 'Username',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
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
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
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
                await _printer.pickPrinter();
                if (mounted) setState(() {});
              },
              icon: const Icon(Icons.bluetooth),
              label: Text(ar ? 'توصيل الطابعة' : 'Connect Printer'),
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
              (c) => Card(
                child: ListTile(
                  title: Text(
                    c.number,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text('Price: ${c.profile}'),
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
                    onPressed: () async {
                      await _mikrotik.kickAll();
                      await _loadCards();
                    },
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
                    onPressed: () async {
                      await _mikrotik.deleteExpiredUsers();
                      await _loadCards();
                    },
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
                    final id = m['.id'] ?? '';
                    final isDisabled = (m['disabled'] ?? 'false') == 'true';

                    if (_showActive) {
                      return Card(
                        child: ListTile(
                          title: Text(name),
                          subtitle: Text(
                            '${m['address'] ?? ''} - ${m['uptime'] ?? ''}',
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.logout, color: Colors.red),
                            onPressed: () async {
                              await _mikrotik.kickUser(id);
                              await _loadCards();
                            },
                          ),
                        ),
                      );
                    }

                    return Card(
                      child: ListTile(
                        title: Text(name),
                        subtitle: Text(
                          '${m['profile'] ?? ''} - ${isDisabled ? (ar ? 'معطل' : 'Disabled') : (ar ? 'شغال' : 'Active')}',
                        ),
                        trailing: isDisabled
                            ? IconButton(
                                icon: const Icon(
                                  Icons.check_circle,
                                  color: Colors.green,
                                ),
                                onPressed: () async {
                                  await _mikrotik.enableUser(id);
                                  await _loadCards();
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
}
