import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/mikrotik_service.dart';

class CardsScreen extends StatefulWidget {
  final String host, user, pass;
  const CardsScreen({super.key, required this.host, required this.user, required this.pass});
  @override
  State<CardsScreen> createState() => _CardsScreenState();
}

class _CardsScreenState extends State<CardsScreen> {
  bool _showActive = true;
  List<Map<String,String>> _active = [], _all = [];
  bool _loading = false;
  String _status = '';
  String _delMsg = '';
  String _search = '';
  final _searchCtrl = TextEditingController();

  Future<void> _load() async {
    setState(() { _loading = true; });
    try {
      await MikrotikService().disableExpiredUsers(widget.host, widget.user, widget.pass);
      final a = await MikrotikService().run(widget.host, widget.user, widget.pass, '/ip/hotspot/active/print');
      final u = await MikrotikService().run(widget.host, widget.user, widget.pass, '/ip/hotspot/user/print');
      setState(() { _active = a; _all = u; _status = 'متصل'; });
    } catch (_) { setState(() => _status = 'غير متصل'); }
    setState(() => _loading = false);
  }

  List<Map<String,String>> get _filteredActive {
    if (_search.trim().isEmpty) return _active;
    final q = _search.trim().toLowerCase();
    return _active.where((m) => (m['user'] ?? '').toLowerCase().contains(q) || (m['address'] ?? '').toLowerCase().contains(q)).toList();
  }

  List<Map<String,String>> get _filteredAll {
    if (_search.trim().isEmpty) return _all;
    final q = _search.trim().toLowerCase();
    return _all.where((m) => (m['name'] ?? '').toLowerCase().contains(q)).toList();
  }

  Future<void> _kickActive(String id, String name) async {
    try {
      await MikrotikService().run(widget.host, widget.user, widget.pass, '/ip/hotspot/active/remove', ['=numbers=$id']);
      setState(() => _delMsg = 'تم اخراج $name');
      _load();
    } catch (_) { setState(() => _delMsg = 'تعذر الاخراج'); }
  }

  Future<void> _kickAll() async {
    for (final m in _active) {
      final id = m['.id'] ?? '';
      if (id.isNotEmpty) { try { await MikrotikService().run(widget.host, widget.user, widget.pass, '/ip/hotspot/active/remove', ['=numbers=$id']); } catch (_) {} }
    }
    setState(() => _delMsg = 'تم اخراج الكل');
    _load();
  }

  Future<void> _manualDelete() async {
    setState(() => _delMsg = 'جارٍ الحذف...');
    final d = await MikrotikService().deleteDisabledUsers(widget.host, widget.user, widget.pass);
    setState(() => _delMsg = 'تم حذف $d يوزر');
    _load();
  }

  @override
  void initState() { super.initState(); _load(); }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(20)), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('حالة الراوتر', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)), Text(_status, style: const TextStyle(color: AppColors.gold))])),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: SizedBox(height: 48, child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: AppColors.warning, foregroundColor: Colors.white), onPressed: _kickAll, child: const Text('اخراج الكل')))),
            const SizedBox(width: 8),
            Expanded(child: SizedBox(height: 48, child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white), onPressed: _manualDelete, child: const Text('حذف المنتهية')))),
          ]),
          if (_delMsg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_delMsg, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.goldLight))),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: _showActive ? AppColors.gold : AppColors.card, foregroundColor: _showActive ? AppColors.background : Colors.white), onPressed: () { setState(() { _showActive = true; _search = ''; _searchCtrl.clear(); }); }, child: const Text('المتصلين الآن'))),
            const SizedBox(width: 8),
            Expanded(child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: !_showActive ? AppColors.gold : AppColors.card, foregroundColor: !_showActive ? AppColors.background : Colors.white), onPressed: () { setState(() { _showActive = false; _search = ''; _searchCtrl.clear(); }); }, child: const Text('كل الكروت'))),
          ]),
          const SizedBox(height: 12),
          TextField(
            controller: _searchCtrl, onChanged: (v) => setState(() => _search = v),
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(hintText: 'بحث...', prefixIcon: const Icon(Icons.search, color: AppColors.gold), filled: true, fillColor: AppColors.card, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
          ),
          const SizedBox(height: 8),
          Text('النشط: ${_active.length} | الكروت: ${_all.length}', style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 12),
          if (_loading) const CircularProgressIndicator(color: AppColors.gold),
          if (!_loading && _showActive) ..._filteredActive.map((m) {
            final name = m['user'] ?? '';
            final id = m['.id'] ?? '';
            return Card(color: AppColors.card, child: ListTile(
              title: Text('$name - نشط', style: const TextStyle(color: Colors.white)),
              subtitle: Text('${m['address'] ?? ''} - ${m['uptime'] ?? ''}', style: const TextStyle(color: Colors.white54)),
              trailing: IconButton(icon: const Icon(Icons.logout, color: AppColors.error), onPressed: () => _kickActive(id, name)),
            ));
          }),
          if (!_loading && !_showActive) ..._filteredAll.map((m) {
            final isDis = (m['disabled'] ?? 'false') == 'true';
            return Card(color: AppColors.card, child: ListTile(
              title: Text(m['name'] ?? '', style: const TextStyle(color: Colors.white)),
              subtitle: Text('${m['profile'] ?? ''} - ${isDis ? 'معطل' : 'شغال'}', style: const TextStyle(color: Colors.white54)),
            ));
          }),
        ],
      ),
    );
  }
}
