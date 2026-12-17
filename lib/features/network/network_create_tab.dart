import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:math';
import '../../core/constants/app_colors.dart';
import '../../core/services/mikrotik_service.dart';
import '../../core/services/printer_service.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../data/models/net_card.dart';

class NetworkCreateTab extends StatefulWidget {
  final String host, user, pass;
  final void Function(List<String> cards, String price, String quota, int days) onCreated;

  const NetworkCreateTab({super.key, required this.host, required this.user, required this.pass, required this.onCreated});

  @override
  State<NetworkCreateTab> createState() => _NetworkCreateTabState();
}

class _NetworkCreateTabState extends State<NetworkCreateTab> {
  String _profile = '20';
  int _count = 1;
  bool _isCustom = false;
  bool _busy = false;
  final _customPriceCtrl = TextEditingController();
  final _customQuotaCtrl = TextEditingController();
  final _customDaysCtrl = TextEditingController();
  List<String> _created = [];
  String _msg = '';
  String _lastPrice = '20';
  String _lastQuota = '2';
  String _lastDays = '3';

  @override
  void dispose() {
    _customPriceCtrl.dispose();
    _customQuotaCtrl.dispose();
    _customDaysCtrl.dispose();
    super.dispose();
  }

  InputDecoration _field(String label) => InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: AppColors.petrolSoft, fontWeight: FontWeight.bold),
    filled: true,
    fillColor: Colors.white.withOpacity(0.65),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.primary.withOpacity(0.35))),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.primary.withOpacity(0.35))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primaryDark, width: 1.6)),
  );

  Future<void> _shareCard(String number) async {
    final msg = 'FAZLAKA WIFI\n'
        '${LanguageService.tr('رقم الكارت', 'Card Number')}: $number\n'
        '${LanguageService.tr('السعر', 'Price')}: $_lastPrice\n'
        '${LanguageService.tr('الباقة', 'Quota')}: ${_lastQuota}GB\n'
        '${LanguageService.tr('الصلاحية', 'Validity')}: $_lastDays ${LanguageService.tr('يوم', 'days')}\n'
        '${LanguageService.tr('للتفعيل: افتح الواي فاي واكتب رقم الكارت فقط.', 'To activate: connect to WiFi and enter card number.')}';
    try {
      await Share.share(msg);
    } catch (_) {
      final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(msg)}');
      if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _pickPrinter() async {
    bool ok = await PrinterService.pickAndConnect();
    if (ok) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('تم الاتصال بالطابعة', 'Printer connected'))));
    } else {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('تعذر الاتصال', 'Connection failed'))));
    }
    setState(() {});
  }

  Future<void> _create() async {
    String effProfile, effPrice, effQuota, effBytes;
    int effDays;

    if (_isCustom) {
      if (_customPriceCtrl.text.trim().isEmpty || _customQuotaCtrl.text.trim().isEmpty || _customDaysCtrl.text.trim().isEmpty) {
        setState(() => _msg = LanguageService.tr('اكتب السعر والجيجا والأيام', 'Enter price, quota, and days'));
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
      for (int i = 0; i < _count; i++) names.add('${1000000 + rnd.nextInt(9000000)}');
      final todayStr = DateTime.now().toIso8601String().substring(0, 10);

      for (final name in names) {
        final res = await MikrotikService().run(widget.host, widget.user, widget.pass, '/ip/hotspot/user/add', ['=name=$name', '=password=', '=profile=$effProfile', '=server=all', '=comment=created:$todayStr']);
        if (res.any((m) => m['__type__'] == '!trap')) throw Exception('create failed');

        final check = await MikrotikService().run(widget.host, widget.user, widget.pass, '/ip/hotspot/user/print');
        final found = check.where((m) => m['name'] == name).toList();
        if (found.isEmpty) throw Exception('not found');

        final id = found.first['.id']?.toString() ?? '';
        if (id.isNotEmpty) {
          await MikrotikService().run(widget.host, widget.user, widget.pass, '/ip/hotspot/user/set', ['=numbers=$id', '=limit-uptime=${effDays}d', '=limit-bytes-total=$effBytes']);
        }

        await DbService.saveNetCard(NetCard(id: DateTime.now().millisecondsSinceEpoch.toString() + name, username: name, password: '', profile: effProfile, date: todayStr));
      }

      final sellErr = await DbService.sellNetCard(double.parse(effPrice) * _count);
      if (sellErr != null) throw Exception(sellErr);

      setState(() {
        _created = names;
        _msg = '${LanguageService.tr('تم إنشاء', 'Created')} $_count ${LanguageService.tr('كارت بنجاح', 'cards successfully')}';
        _lastPrice = effPrice;
        _lastQuota = effQuota;
        _lastDays = effDays.toString();
      });
      widget.onCreated(names, effPrice, effQuota, effDays);
    } catch (_) {
      setState(() => _msg = LanguageService.tr('تعذر إنشاء الكارت، تأكد من اتصال الراوتر', 'Failed to create card, check router'));
    }
    setState(() => _busy = false);
  }

  Future<void> _print() async {
    if (_created.isEmpty) {
      setState(() => _msg = LanguageService.tr('أنشئ كارت أولاً', 'Create a card first'));
      return;
    }
    for (final num in _created) {
      await PrinterService.printNetCard(num, _lastPrice, _lastQuota, '$_lastDays ${LanguageService.tr('يوم', 'days')}');
    }
    setState(() => _msg = LanguageService.tr('تمت الطباعة', 'Printed'));
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.cardMint2, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.primary.withOpacity(0.25))),
            child: Column(
              children: [
                Text(LanguageService.tr('اختر فئة الكارت', 'Choose Card Category'), style: const TextStyle(color: AppColors.textDark, fontSize: 15, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: ['20', '50', '100', '200'].map((p) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: GestureDetector(
                        onTap: () => setState(() { _profile = p; _isCustom = false; }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: !_isCustom && _profile == p ? AppColors.primary : Colors.white.withOpacity(0.6),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.primary.withOpacity(0.4)),
                          ),
                          child: Text(p, style: TextStyle(color: !_isCustom && _profile == p ? Colors.white : AppColors.textDark, fontWeight: FontWeight.bold, fontSize: 15)),
                        ),
                      ),
                    ),
                  )).toList(),
                ),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: () => setState(() => _isCustom = !_isCustom),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: _isCustom ? AppColors.primary : Colors.white.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.primaryDark),
                    ),
                    child: Text(LanguageService.tr('باقة مخصوص', 'Custom Package'), textAlign: TextAlign.center, style: TextStyle(color: _isCustom ? Colors.white : AppColors.textDark, fontWeight: FontWeight.bold, fontSize: 14)),
                  ),
                ),
                const SizedBox(height: 12),
                if (_isCustom) ...[
                  TextField(controller: _customPriceCtrl, keyboardType: TextInputType.number, decoration: _field(LanguageService.tr('السعر', 'Price'))),
                  const SizedBox(height: 8),
                  TextField(controller: _customQuotaCtrl, keyboardType: TextInputType.number, decoration: _field(LanguageService.tr('الجيجا', 'Quota (GB)'))),
                  const SizedBox(height: 8),
                  TextField(controller: _customDaysCtrl, keyboardType: TextInputType.number, decoration: _field(LanguageService.tr('الأيام', 'Days'))),
                  const SizedBox(height: 8),
                ] else ...[
                  Text('${quotaFor(_profile)} ${LanguageService.tr('جيجا', 'GB')} - ${daysForProfile(_profile)} ${LanguageService.tr('يوم', 'days')}', style: const TextStyle(color: AppColors.petrolSoft, fontSize: 12, fontWeight: FontWeight.bold)),
                ],
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('${LanguageService.tr('عدد الكروت', 'Count')}:', style: const TextStyle(color: AppColors.textDark, fontSize: 13, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 12),
                    IconButton(icon: const Icon(Icons.add_circle, color: AppColors.primaryDark), onPressed: () => setState(() => _count++)),
                    Text('$_count', style: const TextStyle(color: AppColors.textDark, fontSize: 18, fontWeight: FontWeight.bold)),
                    IconButton(icon: const Icon(Icons.remove_circle, color: Colors.red), onPressed: () { if (_count > 1) setState(() => _count--); }),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity, height: 46,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    onPressed: _busy ? null : _create,
                    child: Text(_busy ? '...' : LanguageService.tr('إنشاء', 'Create'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.primaryDark), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(vertical: 12)),
                  onPressed: _print,
                  icon: const Icon(Icons.print, color: AppColors.textDark, size: 18),
                  label: Text(LanguageService.tr('طباعة', 'Print'), style: const TextStyle(color: AppColors.textDark, fontSize: 14, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.cardMint, foregroundColor: AppColors.textDark, side: const BorderSide(color: AppColors.primaryDark), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(vertical: 12)),
                  onPressed: _pickPrinter,
                  icon: const Icon(Icons.bluetooth, color: AppColors.primaryDark, size: 18),
                  label: Text(
                    PrinterService.printerName == 'غير متصلة' ? LanguageService.tr('الطابعة', 'Printer') : PrinterService.printerName,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_msg.isNotEmpty) Text(_msg, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark)),
          if (_created.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.cardMint2, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.primary.withOpacity(0.25))),
              child: Column(
                children: [
                  Align(alignment: Alignment.centerRight, child: Text(LanguageService.tr('الكروت الجاهزة', 'Generated Cards'), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark))),
                  const SizedBox(height: 6),
                  ..._created.map((c) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      children: [
                        const Text('FAZLAKA', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 2, color: AppColors.textDark)),
                        Text(c, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textDark)),
                        Text('${LanguageService.tr('السعر', 'Price')}: $_lastPrice  |  ${LanguageService.tr('الباقة', 'Quota')}: ${_lastQuota}GB  |  ${LanguageService.tr('الصلاحية', 'Validity')}: $_lastDays ${LanguageService.tr('يوم', 'days')}', style: const TextStyle(color: AppColors.petrolSoft, fontSize: 11)),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            TextButton.icon(
                              onPressed: () => _shareCard(c),
                              icon: const Icon(Icons.share, size: 16, color: AppColors.primaryDark),
                              label: Text(LanguageService.tr('واتساب', 'WhatsApp'), style: const TextStyle(fontSize: 12, color: AppColors.primaryDark)),
                            ),
                          ],
                        ),
                        const Divider(),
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
