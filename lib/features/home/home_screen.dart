import 'package:flutter/material.dart';
import 'dart:math';
import '../../core/theme/app_theme.dart';
import '../../core/services/mikrotik_service.dart';
import '../../core/services/printer_service.dart';
import '../../core/services/storage_service.dart';
import 'package:flutter_bluetooth_serial_plus/flutter_bluetooth_serial_plus.dart';
import 'package:permission_handler/permission_handler.dart';

class HomeScreen extends StatefulWidget {
  final String host, user, pass;
  const HomeScreen({super.key, required this.host, required this.user, required this.pass});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _profile = '20';
  int _count = 1;
  List<String> _created = [];
  String _msg = '';
  bool _busy = false;
  
  final PrinterService _printerService = PrinterService();
  bool _autoTried = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 500), _autoConnectPrinter);
  }

  Future<void> _autoConnectPrinter() async {
    if (_autoTried) return;
    _autoTried = true;
    bool ok = await _printerService.autoConnectPrinter();
    if (ok) setState(() {});
  }

  Future<void> _pickPrinter() async {
    final bonded = await _printerService.getBondedDevices();
    if (!mounted) return;
    if (bonded.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لا توجد طابعة مقترنة')));
      return;
    }
    showModalBottomSheet(context: context, backgroundColor: AppColors.card, builder: (_) => ListView(
      children: bonded.map((d) => ListTile(
        title: Text(d.name ?? 'Printer', style: const TextStyle(color: Colors.white)),
        subtitle: Text(d.address, style: const TextStyle(color: Colors.white54)),
        onTap: () async {
          Navigator.pop(context);
          bool ok = await _printerService.connectToDevice(d.address, d.name ?? 'Printer');
          if (ok) setState(() {});
        },
      )).toList(),
    ));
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
        final res = await MikrotikService().run(widget.host, widget.user, widget.pass, '/ip/hotspot/user/add', ['=name=$name', '=password=', '=profile=$_profile', '=server=all', '=comment=created:$todayStr']);
        if (res.any((m) => m['__type__'] == '!trap')) throw Exception('create failed');
        final check = await MikrotikService().run(widget.host, widget.user, widget.pass, '/ip/hotspot/user/print');
        final found = check.where((m) => m['name'] == name).toList();
        if (found.isEmpty) throw Exception('not found');
        final id = found.first['.id'] ?? '';
        if (id.isNotEmpty) {
          await MikrotikService().run(widget.host, widget.user, widget.pass, '/ip/hotspot/user/set', ['=numbers=$id', '=limit-uptime=${daysForProfile(_profile)}d', '=limit-bytes-total=${bytesFor(_profile)}']);
        }
      }
      await StorageService.saveMonthlySale(_profile, names.length);
      setState(() { _created = names; _msg = 'تم إنشاء $_count كارت بنجاح'; });
    } catch (_) {
      setState(() => _msg = 'تعذر إنشاء الكارت');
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

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(20)),
            child: Column(
              children: [
                const Text('إنشاء كروت', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.gold)),
                const SizedBox(height: 16),
                Row(children: ['20', '50'].map((p) => Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: GestureDetector(onTap: () => setState(() => _profile = p), child: Container(height: 58, decoration: BoxDecoration(color: _profile == p ? AppColors.gold : AppColors.primary, borderRadius: BorderRadius.circular(14)), alignment: Alignment.center, child: Text(p, style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: _profile == p ? AppColors.background : Colors.white))))))).toList()),
                const SizedBox(height: 8),
                Row(children: ['100', '200'].map((p) => Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: GestureDetector(onTap: () => setState(() => _profile = p), child: Container(height: 58, decoration: BoxDecoration(color: _profile == p ? AppColors.gold : AppColors.primary, borderRadius: BorderRadius.circular(14)), alignment: Alignment.center, child: Text(p, style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: _profile == p ? AppColors.background : Colors.white))))))).toList()),
                const SizedBox(height: 16),
                Text('${quotaFor(_profile)} جيجا - ${daysForProfile(_profile)} يوم', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.gold)),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('عدد الكروت', style: TextStyle(fontSize: 16, color: Colors.white)),
                    Row(
                      children: [
                        IconButton(onPressed: () => setState(() => _count++), icon: const Icon(Icons.add_circle, color: AppColors.success)),
                        Text('$_count', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                        IconButton(onPressed: () { if (_count > 1) setState(() => _count--); }, icon: const Icon(Icons.remove_circle, color: AppColors.error)),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(width: double.infinity, height: 52, child: ElevatedButton(onPressed: _busy ? null : _create, child: Text(_busy ? '...' : 'إنشاء'))),
          const SizedBox(height: 12),
          SizedBox(width: double.infinity, height: 52, child: OutlinedButton(style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.gold), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), onPressed: _print, child: const Text('طباعة', style: TextStyle(color: AppColors.gold, fontSize: 18, fontWeight: FontWeight.bold)))),
          const SizedBox(height: 12),
          SizedBox(width: double.infinity, height: 52, child: ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: AppColors.gold), onPressed: _pickPrinter, icon: const Icon(Icons.bluetooth), label: Text(_printerService.printerStatus == 'غير متصلة' ? 'توصيل الطابعة' : 'الطابعة: ${_printerService.printerStatus}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)))),
          const SizedBox(height: 12),
          if (_msg.isNotEmpty) Text(_msg, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.goldLight)),
          if (_created.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(20)),
              child: Column(
                children: [
                  const Align(alignment: Alignment.centerRight, child: Text('الكروت الجاهزة', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white))),
                  const SizedBox(height: 8),
                  ..._created.map((c) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      children: [
                        const Text('FAZLAKA', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, letterSpacing: 3, color: AppColors.gold)),
                        const Text('01016620065 - 01141418040', style: TextStyle(color: Colors.white54)),
                        const Text('------------------------------', style: TextStyle(color: Colors.white54)),
                        Text(c, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
                        Text('Price: $_profile | Quota: ${quotaFor(_profile)}GB', style: const TextStyle(color: Colors.white54)),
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
}
