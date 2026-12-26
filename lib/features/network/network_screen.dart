import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/mikrotik_service.dart';
import '../../core/services/printer_service.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/secure_storage_service.dart';
import '../../data/models/net_card.dart';
import '../../widgets/pin_guard.dart';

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

  String _profile = '20';
  int _count = 1;
  List<String> _created = [];
  String _msg = '';
  bool _busy = false;

  bool _isCustom = false;
  final _customPriceCtrl = TextEditingController();
  final _customQuotaCtrl = TextEditingController();
  final _customDaysCtrl = TextEditingController();
  String _lastPrice = '20';
  String _lastQuota = '2';
  String _lastDays = '3';

  List<Map<String, dynamic>> _activeUsers = [];
  List<Map<String, dynamic>> _allUsers = [];
  List<Map<String, dynamic>> _hosts = [];

  String _searchActive = '';
  String _searchCards = '';
  String _cardsFilter = 'all';
  String _healthText = 'CPU: --';
  Timer? _routerTimer;
  bool _wasDisconnected = false;
  final _player = AudioPlayer();

  late TabController _tabController;
  late AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat(reverse: true);
    _tabController = TabController(length: 4, vsync: this, initialIndex: 2);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _loadSavedCredentials();
  }

  @override
  void dispose() {
    _anim.dispose();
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

  BoxDecoration _glass({Color? color}) => BoxDecoration(
    color: color ?? AppColors.cardMint2,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: AppColors.primary.withOpacity(0.25)),
  );

  InputDecoration _field(String label, {IconData? icon}) => InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: AppColors.petrolSoft, fontWeight: FontWeight.bold),
    prefixIcon: icon != null ? Icon(icon, color: AppColors.primaryDark) : null,
    filled: true,
    fillColor: Colors.white.withOpacity(0.65),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.primary.withOpacity(0.35))),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.primary.withOpacity(0.35))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primaryDark, width: 1.6)),
  );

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

  int _parseTime(String s) {
    if (s.isEmpty) return 0;
    if (s.contains(':')) {
      int days = 0;
      String rest = s;
      if (s.contains('d')) {
        final parts = s.split('d');
        days = int.tryParse(parts[0]) ?? 0;
        rest = parts.length > 1 ? parts[1] : '0:0:0';
      }
      final p = rest.split(':');
      int h = 0, m = 0, sec = 0;
      if (p.length == 3) { h = int.tryParse(p[0]) ?? 0; m = int.tryParse(p[1]) ?? 0; sec = int.tryParse(p[2]) ?? 0; }
      else if (p.length == 2) { m = int.tryParse(p[0]) ?? 0; sec = int.tryParse(p[1]) ?? 0; }
      return days * 86400 + h * 3600 + m * 60 + sec;
    }
    int total = 0;
    final reg = RegExp(r'(\d+)([dhms])');
    for (final m in reg.allMatches(s)) {
      final v = int.tryParse(m.group(1) ?? '0') ?? 0;
      final u = m.group(2);
      if (u == 'd') total += v * 86400;
      if (u == 'h') total += v * 3600;
      if (u == 'm') total += v * 60;
      if (u == 's') total += v;
    }
    if (total == 0) total = int.tryParse(s) ?? 0;
    return total;
  }

  int _daysForProfile(String p) {
    if (p == '20') return 3;
    if (p == '50') return 15;
    if (p == '100') return 30;
    if (p == '200') return 30;
    return 30;
  }

  bool _hasBeenUsed(Map<String, dynamic> u) {
    final bi = int.tryParse('${u['bytes-in'] ?? '0'}') ?? 0;
    final bo = int.tryParse('${u['bytes-out'] ?? '0'}') ?? 0;
    return (bi + bo) > 0;
  }

  int _cardTotalDays(Map<String, dynamic> u) {
    final comment = '${u['comment'] ?? ''}';
    final m = RegExp(r'days:(\d+)').firstMatch(comment);
    if (m != null) return int.tryParse(m.group(1) ?? '30') ?? 30;
    return _daysForProfile('${u['profile'] ?? ''}');
  }

  int _remainingDays(Map<String, dynamic> u) {
    final days = _cardTotalDays(u);
    final comment = '${u['comment'] ?? ''}';
    final usedMatch = RegExp(r'used:(\d{4}-\d{2}-\d{2})').firstMatch(comment);
    if (usedMatch == null) return days;
    try {
      final usedDate = DateTime.parse(usedMatch.group(1)!);
      final diff = DateTime.now().difference(usedDate).inDays;
      final left = days - diff;
      return left < 0 ? 0 : left;
    } catch (_) {
      return days;
    }
  }

  bool _isExpiredReal(Map<String, dynamic> u) {
    if ((u['disabled'] ?? 'false') == 'true') return true;
    final comment = '${u['comment'] ?? ''}';
    final daysMatch = RegExp(r'days:(\d+)').firstMatch(comment);
    final usedMatch = RegExp(r'used:(\d{4}-\d{2}-\d{2})').firstMatch(comment);
    if (daysMatch != null && usedMatch != null) {
      try {
        final days = int.tryParse(daysMatch.group(1) ?? '30') ?? 30;
        final usedDate = DateTime.parse(usedMatch.group(1)!);
        if (DateTime.now().difference(usedDate).inDays >= days) return true;
      } catch (_) {}
    }
    final limitBytesStr = '${u['limit-bytes-total'] ?? ''}';
    if (limitBytesStr.isNotEmpty) {
      final limitBytes = int.tryParse(limitBytesStr) ?? 0;
      final inBytes = int.tryParse('${u['bytes-in'] ?? '0'}') ?? 0;
      final outBytes = int.tryParse('${u['bytes-out'] ?? '0'}') ?? 0;
      if (limitBytes > 0 && (inBytes + outBytes) >= limitBytes) return true;
    }
    return false;
  }

  void _startRouterWatch() {
    _routerTimer?.cancel();
    _routerTimer = Timer.periodic(const Duration(seconds: 60), (_) async {
      if (!_isConnected || !mounted) return;
      try {
        await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/system/resource/print');
        _wasDisconnected = false;
        await _fetchData(silent: true);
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

  Map<String, dynamic> _cardRemaining(Map<String, dynamic> u) {
    final limitBytes = double.tryParse('${u['limit-bytes-total'] ?? 0}') ?? 0;
    final bytesOut = double.tryParse('${u['bytes-out'] ?? 0}') ?? 0;
    final bytesIn = double.tryParse('${u['bytes-in'] ?? 0}') ?? 0;
    final used = bytesIn + bytesOut;
    final remainingGB = limitBytes > 0 ? (limitBytes - used) / 1073741824 : 0.0;
    return {
      'remainingGB': remainingGB < 0 ? 0.0 : remainingGB,
      'usedGB': used / 1073741824,
    };
  }

  Future<void> _shareCardWhatsApp({required String number, required String price, required String quota, required String validity}) async {
    final msg = 'FAZLAKA WIFI\n'
        '${LanguageService.tr('رقم الكارت', 'Card Number')}: $number\n'
        '${LanguageService.tr('السعر', 'Price')}: $price\n'
        '${LanguageService.tr('الباقة', 'Quota')}: $quota\n'
        '${LanguageService.tr('الصلاحية', 'Validity')}: $validity\n'
        '${LanguageService.tr('للتفعيل: افتح الواي فاي واكتب رقم الكارت فقط.', 'To activate: connect to WiFi and enter the card number.')}';
    try {
      await Share.share(msg);
    } catch (_) {
      final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(msg)}');
      if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  String _priceForCard(Map<String, dynamic> u) {
    final p = '${u['profile'] ?? ''}';
    if (p == '20' || p == '50' || p == '100' || p == '200') return p;
    return '';
  }

  String _quotaForCard(Map<String, dynamic> u) {
    final limit = double.tryParse('${u['limit-bytes-total'] ?? 0}') ?? 0;
    if (limit > 0) return (limit / 1073741824).toStringAsFixed(0);
    return '';
  }

  int _daysForCard(Map<String, dynamic> u) => _cardTotalDays(u);

  void _showCardDetails(Map<String, dynamic> u) {
    final name = '${u['name'] ?? ''}';
    final r = _cardRemaining(u);
    final price = _priceForCard(u);
    final quota = _quotaForCard(u);
    final days = _daysForCard(u);
    final remDays = _remainingDays(u);
    final used = _hasBeenUsed(u);
    showDialog(context: context, builder: (_) => AlertDialog(
      backgroundColor: AppColors.cardMint2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text('${LanguageService.tr('كارت', 'Card')} $name', style: const TextStyle(color: AppColors.textDark)),
      content: Text(
        '${used ? LanguageService.tr('باقي', 'Remaining') : LanguageService.tr('الصلاحية', 'Validity')}: $remDays ${LanguageService.tr('يوم', 'days')}\n'
        '${LanguageService.tr('باقي', 'Remaining')}: ${(r['remainingGB'] as double).toStringAsFixed(2)} GB\n'
        '${LanguageService.tr('استهلك', 'Used')}: ${(r['usedGB'] as double).toStringAsFixed(2)} GB',
        style: const TextStyle(color: AppColors.petrolSoft),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
            _shareCardWhatsApp(number: name, price: price, quota: '${quota}GB', validity: '$days ${LanguageService.tr('يوم', 'days')}');
          },
          child: Text(LanguageService.tr('واتساب', 'WhatsApp'), style: const TextStyle(color: AppColors.primaryDark)),
        ),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(LanguageService.tr('تمام', 'OK'), style: const TextStyle(color: AppColors.textDark))),
      ],
    ));
  }

  // ===== حوار تجديد الكارت =====
  Future<void> _showRenewDialog(Map<String, dynamic> u) async {
    final cardName = '${u['name'] ?? ''}';
    String selectedProfile = '20';
    bool isCustom = false;
    final customPriceCtrl = TextEditingController();
    final customQuotaCtrl = TextEditingController();
    final customDaysCtrl = TextEditingController();
    String payMethod = LanguageService.tr('كاش', 'Cash');
    String? selectedWalletId;
    String? selectedCustomerId;
    bool busy = false;
    final wallets = DbService.getWallets();
    final customers = DbService.getCustomers();

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => StatefulBuilder(
        builder: (context, setSt) {
          return AlertDialog(
            backgroundColor: AppColors.cardMint2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(LanguageService.tr('تجديد كارت', 'Renew Card'), style: const TextStyle(color: AppColors.textDark, fontSize: 18)),
                Text(cardName, style: const TextStyle(color: AppColors.primary, fontSize: 20, fontWeight: FontWeight.bold)),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(LanguageService.tr('اختر الفئة الجديدة', 'Choose new category'), style: const TextStyle(color: AppColors.textDark, fontSize: 14, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Row(
                    children: ['20', '50', '100', '200'].map((p) => Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: GestureDetector(
                          onTap: () => setSt(() { selectedProfile = p; isCustom = false; }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: !isCustom && selectedProfile == p ? AppColors.primary : Colors.white.withOpacity(0.6),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.primary.withOpacity(0.4)),
                            ),
                            child: Text(p, style: TextStyle(color: !isCustom && selectedProfile == p ? Colors.white : AppColors.textDark, fontWeight: FontWeight.bold, fontSize: 14)),
                          ),
                        ),
                      ),
                    )).toList(),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () => setSt(() => isCustom = !isCustom),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: isCustom ? AppColors.primary : Colors.white.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.primaryDark),
                      ),
                      child: Text(LanguageService.tr('باقة مخصوص', 'Custom Package'), textAlign: TextAlign.center, style: TextStyle(color: isCustom ? Colors.white : AppColors.textDark, fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (isCustom) ...[
                    TextField(controller: customPriceCtrl, keyboardType: TextInputType.number, decoration: _field(LanguageService.tr('السعر', 'Price'))),
                    const SizedBox(height: 6),
                    TextField(controller: customQuotaCtrl, keyboardType: TextInputType.number, decoration: _field(LanguageService.tr('الجيجا', 'Quota (GB)'))),
                    const SizedBox(height: 6),
                    TextField(controller: customDaysCtrl, keyboardType: TextInputType.number, decoration: _field(LanguageService.tr('الأيام', 'Days'))),
                    const SizedBox(height: 6),
                  ] else ...[
                    Text('${quotaFor(selectedProfile)} ${LanguageService.tr('جيجا', 'GB')} - ${daysForProfile(selectedProfile)} ${LanguageService.tr('يوم', 'days')}',
                      style: const TextStyle(color: AppColors.petrolSoft, fontSize: 12, fontWeight: FontWeight.bold)),
                  ],
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: payMethod,
                    decoration: InputDecoration(labelText: LanguageService.tr('طريقة الدفع', 'Payment Method')),
                    items: [
                      DropdownMenuItem(value: LanguageService.tr('كاش', 'Cash'), child: Text(LanguageService.tr('كاش', 'Cash'))),
                      DropdownMenuItem(value: LanguageService.tr('محفظة', 'Wallet'), child: Text(LanguageService.tr('محفظة', 'Wallet'))),
                      DropdownMenuItem(value: LanguageService.tr('أجل', 'Credit'), child: Text(LanguageService.tr('أجل', 'Credit'))),
                    ],
                    onChanged: (v) => setSt(() => payMethod = v!),
                  ),
                  if (payMethod == LanguageService.tr('محفظة', 'Wallet')) ...[
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: selectedWalletId,
                      decoration: InputDecoration(labelText: LanguageService.tr('اختر المحفظة', 'Select Wallet')),
                      items: wallets.map((w) => DropdownMenuItem(value: w.id, child: Text(w.name))).toList(),
                      onChanged: (v) => setSt(() => selectedWalletId = v),
                    ),
                  ],
                  if (payMethod == LanguageService.tr('أجل', 'Credit')) ...[
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: selectedCustomerId,
                      decoration: InputDecoration(labelText: LanguageService.tr('اختر العميل', 'Select Customer')),
                      items: customers.map((cu) => DropdownMenuItem(value: cu.id, child: Text(cu.name))).toList(),
                      onChanged: (v) => setSt(() => selectedCustomerId = v),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: busy ? null : () => Navigator.pop(c), child: Text(LanguageService.tr('إلغاء', 'Cancel'))),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                onPressed: busy ? null : () async {
                  if (isCustom && (customPriceCtrl.text.trim().isEmpty || customQuotaCtrl.text.trim().isEmpty || customDaysCtrl.text.trim().isEmpty)) {
                    if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(LanguageService.tr('اكتب السعر والجيجا والأيام', 'Enter price, quota, and days')), backgroundColor: AppColors.error));
                    return;
                  }
                  if (payMethod == LanguageService.tr('محفظة', 'Wallet') && selectedWalletId == null) {
                    if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(LanguageService.tr('اختر المحفظة!', 'Select wallet!')), backgroundColor: AppColors.error));
                    return;
                  }
                  if (payMethod == LanguageService.tr('أجل', 'Credit') && selectedCustomerId == null) {
                    if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(LanguageService.tr('اختر العميل!', 'Select customer!')), backgroundColor: AppColors.error));
                    return;
                  }
                  final effProfile = isCustom ? 'custom' : selectedProfile;
                  final effPrice = isCustom ? customPriceCtrl.text.trim() : selectedProfile;
                  final effQuota = isCustom ? customQuotaCtrl.text.trim() : quotaFor(selectedProfile);
                  final effDays = isCustom ? (int.tryParse(customDaysCtrl.text.trim()) ?? 30) : daysForProfile(selectedProfile);
                  final effBytes = isCustom
                      ? (double.parse(effQuota) * 1024 * 1024 * 1024).toInt().toString()
                      : bytesFor(selectedProfile);
                  setSt(() => busy = true);
                  final ok = await _performRenewal(
                    cardName: cardName,
                    newProfile: effProfile,
                    newPrice: double.tryParse(effPrice) ?? 0,
                    newDays: effDays,
                    newBytes: effBytes,
                    paymentMethod: payMethod,
                    walletId: selectedWalletId,
                    customerId: selectedCustomerId,
                  );
                  setSt(() => busy = false);
                  if (ok && c.mounted) Navigator.pop(c);
                },
                child: busy
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(LanguageService.tr('تجديد', 'Renew')),
              ),
            ],
          );
        },
      ),
    );
    customPriceCtrl.dispose();
    customQuotaCtrl.dispose();
    customDaysCtrl.dispose();
  }

  // ===== تنفيذ التجديد: حذف القديم + إنشاء الجديد على الراوتر + تسجيل الدفع =====
  Future<bool> _performRenewal({
    required String cardName,
    required String newProfile,
    required double newPrice,
    required int newDays,
    required String newBytes,
    required String paymentMethod,
    String? walletId,
    String? customerId,
  }) async {
    try {
      final allRes = await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/ip/hotspot/user/print');
      final found = allRes.where((m) => '${m['name'] ?? ''}' == cardName).toList();
      if (found.isEmpty) {
        throw Exception(LanguageService.tr('الكارت مش موجود على الراوتر', 'Card not found on router'));
      }
      final oldId = found.first['.id']?.toString() ?? '';
      String profileToUse = newProfile;
      try {
        final profilesRes = await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/ip/hotspot/user/profile/print');
        final availableNames = profilesRes.map((p) => '${p['name'] ?? ''}').where((n) => n.isNotEmpty).toSet();
        if (availableNames.isNotEmpty && !availableNames.contains(newProfile)) {
          profileToUse = availableNames.first;
        }
      } catch (_) {}
      if (oldId.isNotEmpty) {
        await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/ip/hotspot/user/remove', ['=numbers=$oldId']);
      }
      final todayStr = DateTime.now().toIso8601String().substring(0, 10);
      final addRes = await MikrotikService().run(
        _hostCtrl.text.trim(),
        _userCtrl.text.trim(),
        _passCtrl.text,
        '/ip/hotspot/user/add',
        [
          '=name=$cardName',
          '=password=',
          '=profile=$profileToUse',
          '=server=all',
          '=comment=created:$todayStr|days:$newDays',
          '=limit-bytes-total=$newBytes',
        ],
      );
      if (addRes.any((m) => m['__type__'] == '!trap')) {
        throw Exception(LanguageService.tr('فشل إنشاء الكارت الجديد', 'Failed to create new card'));
      }
      final err = await DbService.renewNetCard(
        cardName: cardName,
        price: newPrice,
        paymentMethod: paymentMethod,
        walletId: walletId,
        customerId: customerId,
      );
      if (err != null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('${LanguageService.tr('تم التجديد لكن فشل تسجيل الدفع', 'Renewed but failed to record payment')}: $err'),
            backgroundColor: AppColors.warning,
          ));
        }
        _fetchData();
        return true;
      }
      _fetchData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(LanguageService.tr('تم التجديد ✅', 'Renewed ✅')),
          backgroundColor: AppColors.success,
        ));
      }
      return true;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('${LanguageService.tr('فشل التجديد', 'Renewal failed')}: $e'),
          backgroundColor: AppColors.error,
        ));
      }
      return false;
    }
  }

  Future<void> _disconnectAll() async {
    final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
      backgroundColor: AppColors.cardMint2,
      title: Text(LanguageService.tr('فصل الكل؟', 'Disconnect all?'), style: const TextStyle(color: AppColors.textDark)),
      content: Text(LanguageService.tr('هتفصل كل المتصلين دلوقتي', 'All active users will be disconnected'), style: const TextStyle(color: AppColors.petrolSoft)),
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
      backgroundColor: AppColors.cardMint2,
      title: Text(LanguageService.tr('إعادة تشغيل الراوتر؟', 'Reboot router?'), style: const TextStyle(color: AppColors.textDark)),
      content: Text(LanguageService.tr('الراوتر هيفصل دقيقتين ويرجع', 'Router will be back in 2 minutes'), style: const TextStyle(color: AppColors.petrolSoft)),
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
    setState(() {
      _isConnected = false;
      _activeUsers.clear();
      _allUsers.clear();
      _hosts.clear();
    });
  }

  Future<void> _fetchData({bool silent = false}) async {
    if (!mounted) return;
    if (!silent) setState(() => _isLoading = true);
    try {
      final all = await MikrotikService().getAllUsers(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text);
      for (final u in all) {
        final comment = '${u['comment'] ?? ''}';
        if (comment.contains('|used:')) continue;
        if (!_hasBeenUsed(u)) continue;
        if ((u['disabled'] ?? 'false') == 'true') continue;
        final today = DateTime.now().toIso8601String().substring(0, 10);
        final newComment = '$comment|used:$today';
        final id = u['.id']?.toString() ?? '';
        if (id.isNotEmpty) {
          try {
            await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/ip/hotspot/user/set', ['=numbers=$id', '=comment=$newComment']);
            u['comment'] = newComment;
          } catch (_) {}
        }
      }
      var active = await MikrotikService().getActiveUsers(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text);
      final kickedNames = <String>{};
      for (final u in all) {
        if (!_isExpiredReal(u)) continue;
        if ((u['disabled'] ?? 'false') == 'true') continue;
        final id = u['.id']?.toString() ?? '';
        if (id.isNotEmpty) {
          try {
            await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/ip/hotspot/user/set', ['=numbers=$id', '=disabled=yes']);
            u['disabled'] = 'true';
          } catch (_) {}
        }
        final name = '${u['name'] ?? ''}';
        for (final a in active) {
          if ('${a['user'] ?? ''}' == name) {
            final aid = a['.id']?.toString() ?? '';
            if (aid.isNotEmpty) {
              try {
                await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/ip/hotspot/active/remove', ['=numbers=$aid']);
                kickedNames.add(name);
              } catch (_) {}
            }
          }
        }
      }
      active = active.where((a) => !kickedNames.contains('${a['user'] ?? ''}')).toList();
      List<Map<String, dynamic>> hosts = [];
      try {
        hosts = await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/ip/hotspot/host/print');
      } catch (_) {}
      setState(() {
        _activeUsers = active;
        _allUsers = all;
        _hosts = hosts;
      });
      _fetchHealth();
    } catch (e) {
      debugPrint('Fetch error: $e');
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _deleteExpired() async {
    if (!await PinGuard.verify(context)) return;
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.cardMint2,
        title: Text(LanguageService.tr('حذف الكروت المنتهية؟', 'Delete expired cards?'), style: const TextStyle(color: AppColors.textDark)),
        content: Text(LanguageService.tr('هيتم حذف كل الكروت المعطلة نهائياً', 'All disabled cards will be permanently deleted')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(LanguageService.tr('لا', 'No'))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(LanguageService.tr('نعم احذف', 'Yes, Delete'), style: const TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (ok != true) return;
    if (!mounted) return;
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
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${LanguageService.tr('تم حذف', 'Deleted')} $deleted ${LanguageService.tr('كارت منتهي ✅', 'expired cards ✅')}'), backgroundColor: AppColors.success));
  }

  Widget _buildLoginView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.18), shape: BoxShape.circle, border: Border.all(color: AppColors.primary.withOpacity(0.4))),
            child: const Icon(Icons.router, size: 64, color: AppColors.primaryDark),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: _glass(),
            child: Column(children: [
              TextField(controller: _hostCtrl, decoration: _field('Server IP', icon: Icons.language)),
              const SizedBox(height: 16),
              TextField(controller: _userCtrl, decoration: _field(LanguageService.tr('اسم المستخدم', 'Username'), icon: Icons.person)),
              const SizedBox(height: 16),
              TextField(controller: _passCtrl, obscureText: true, decoration: _field(LanguageService.tr('كلمة السر', 'Password'), icon: Icons.lock)),
            ]),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity, height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              onPressed: _isLoading ? null : _doLogin,
              child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : Text(LanguageService.tr('دخول / CONNECT', 'CONNECT'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity, height: 48,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.primaryDark), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              onPressed: _saveCredentials,
              icon: const Icon(Icons.save, color: AppColors.primaryDark),
              label: Text(LanguageService.tr('حفظ البيانات', 'Save Credentials'), style: const TextStyle(color: AppColors.textDark, fontSize: 15, fontWeight: FontWeight.bold)),
            ),
          ),
          if (_connectionMsg.isNotEmpty) Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(_connectionMsg, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildMainView() {
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: _glass(),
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
                  _miniBtn(Icons.refresh, LanguageService.tr('تحديث', 'Refresh'), AppColors.primaryDark, () => _fetchData()),
                  _miniBtn(Icons.power_off, LanguageService.tr('فصل الكل', 'Disconnect'), Colors.red, _disconnectAll),
                  _miniBtn(Icons.restart_alt, LanguageService.tr('ريستارت', 'Reboot'), Colors.orange, _rebootRouter),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            children: [
              _buildTabButton(0, LanguageService.tr('المتصلين', 'Active'), Icons.wifi),
              const SizedBox(width: 8),
              _buildTabButton(1, LanguageService.tr('الكروت', 'Cards'), Icons.card_membership),
              const SizedBox(width: 8),
              _buildTabButton(2, LanguageService.tr('إنشاء', 'Create'), Icons.add_circle_outline),
              const SizedBox(width: 8),
              _buildTabButton(3, LanguageService.tr('الهوست', 'Hosts'), Icons.devices),
            ],
          ),
        ),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: AppColors.primaryDark))
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildActiveTab(),
                    _buildAllCardsTab(),
                    _buildCreateTab(),
                    _buildHostsTab(),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildTabButton(int index, String label, IconData icon) {
    final isSelected = _tabController.index == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          _tabController.animateTo(index);
          setState(() {});
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.white.withOpacity(0.7),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.primary.withOpacity(isSelected ? 1 : 0.25)),
            boxShadow: isSelected ? [BoxShadow(color: AppColors.primary.withOpacity(0.25), blurRadius: 8, offset: const Offset(0, 3))] : null,
          ),
          child: Column(
            children: [
              Icon(icon, size: 18, color: isSelected ? Colors.white : AppColors.petrolSoft),
              const SizedBox(height: 4),
              Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isSelected ? Colors.white : AppColors.textDark)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniBtn(IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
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

  Widget _buildActiveTab() {
    final filtered = _searchActive.isEmpty
        ? List.of(_activeUsers)
        : _activeUsers.where((u) {
            final name = '${u['user'] ?? u['name'] ?? ''}'.toLowerCase();
            final ip = '${u['address'] ?? ''}'.toLowerCase();
            final q = _searchActive.toLowerCase();
            return name.contains(q) || ip.contains(q);
          }).toList();
    filtered.sort((a, b) {
      final na = int.tryParse('${a['user'] ?? a['name'] ?? ''}') ?? 0;
      final nb = int.tryParse('${b['user'] ?? b['name'] ?? ''}') ?? 0;
      return na.compareTo(nb);
    });
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: TextField(
            decoration: _field(LanguageService.tr('ابحث بالاسم أو IP...', 'Search by name or IP...'), icon: Icons.search),
            onChanged: (v) => setState(() => _searchActive = v),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(child: Text(LanguageService.tr('لا يوجد متصلين حالياً', 'No active users'), style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold)))
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const Divider(height: 1, color: Colors.black12),
                  itemBuilder: (c, i) {
                    final u = filtered[i];
                    final name = '${u['user'] ?? u['name'] ?? 'Unknown'}';
                    final match = _allUsers.where((x) => '${x['name']}' == name).toList();
                    final rem = match.isNotEmpty ? _cardRemaining(match.first) : {'remainingGB': 0.0, 'usedGB': 0.0};
                    final usedGB = rem['usedGB'] as double;
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      leading: const CircleAvatar(radius: 18, backgroundColor: Color(0xFFD0F5E9), child: Icon(Icons.wifi, color: AppColors.primaryDark, size: 18)),
                      title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark, fontSize: 14)),
                      subtitle: Text(
                        'IP: ${u['address']}  •  ${LanguageService.tr('استهلك', 'Used')}: ${usedGB.toStringAsFixed(2)}GB  •  ${LanguageService.tr('باقي', 'Left')}: ${(rem['remainingGB'] as double).toStringAsFixed(2)}GB',
                        style: const TextStyle(color: AppColors.petrolSoft, fontSize: 11),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.logout, color: Colors.red, size: 20),
                        onPressed: () async {
                          final id = u['.id']?.toString() ?? '';
                          if (id.isNotEmpty) {
                            await MikrotikService().kickUser(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, id);
                            _fetchData();
                          }
                        },
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildAllCardsTab() {
    final filtered = _allUsers.where((u) {
      final isDis = (u['disabled'] ?? 'false') == 'true';
      if (_cardsFilter == 'active' && isDis) return false;
      if (_cardsFilter == 'expired' && !isDis) return false;
      if (_cardsFilter == 'about_expire') {
        if (isDis) return false;
        if (_isExpiredReal(u)) return false;
        final left = _remainingDays(u);
        if (!_hasBeenUsed(u)) return false;
        if (left > 1) return false;
      }
      if (_searchCards.isNotEmpty) {
        final n = '${u['name'] ?? ''}'.toLowerCase();
        return n.contains(_searchCards.toLowerCase());
      }
      return true;
    }).toList();
    filtered.sort((a, b) {
      String createdOf(Map<String, dynamic> u) {
        final m = RegExp(r'created:(\d{4}-\d{2}-\d{2})').firstMatch('${u['comment'] ?? ''}');
        return m?.group(1) ?? '';
      }
      return createdOf(b).compareTo(createdOf(a));
    });
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: TextField(
            decoration: _field(LanguageService.tr('ابحث برقم الكارت...', 'Search by card number...'), icon: Icons.search),
            onChanged: (v) => setState(() => _searchCards = v),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _filterChip(LanguageService.tr('الكل', 'All'), 'all'),
                const SizedBox(width: 6),
                _filterChip(LanguageService.tr('شغال', 'Active'), 'active'),
                const SizedBox(width: 6),
                _filterChip(LanguageService.tr('قرب يخلص', 'About to expire'), 'about_expire'),
                const SizedBox(width: 6),
                _filterChip(LanguageService.tr('منتهي', 'Expired'), 'expired'),
                const SizedBox(width: 6),
                TextButton.icon(
                  onPressed: _deleteExpired,
                  icon: const Icon(Icons.delete_sweep, size: 16, color: Colors.red),
                  label: Text(LanguageService.tr('حذف المنتهي', 'Delete Expired'), style: const TextStyle(fontSize: 11, color: Colors.red)),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(child: Text(LanguageService.tr('لا يوجد كروت', 'No cards'), style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold)))
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const Divider(height: 1, color: Colors.black12),
                  itemBuilder: (c, i) {
                    final u = filtered[i];
                    final isDis = (u['disabled'] ?? 'false') == 'true';
                    final r = _cardRemaining(u);
                    final name = '${u['name'] ?? ''}';
                    final left = _remainingDays(u);
                    final used = _hasBeenUsed(u);
                    String statusText;
                    Color statusColor;
                    if (isDis) {
                      statusText = LanguageService.tr('منتهي', 'Expired');
                      statusColor = Colors.red;
                    } else if (!used) {
                      statusText = LanguageService.tr('لم يستخدم', 'Not used');
                      statusColor = AppColors.primaryDark;
                    } else if (left <= 1) {
                      statusText = LanguageService.tr('قرب يخلص', 'About to expire');
                      statusColor = AppColors.warning;
                    } else {
                      statusText = LanguageService.tr('شغال', 'Active');
                      statusColor = AppColors.primaryDark;
                    }
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      leading: CircleAvatar(
                        radius: 18,
                        backgroundColor: isDis ? Colors.red.withOpacity(0.15) : AppColors.primary.withOpacity(0.15),
                        child: Icon(Icons.card_membership, color: isDis ? Colors.red : AppColors.primaryDark, size: 18),
                      ),
                      title: Text(name, style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold, fontSize: 14)),
                      subtitle: Text(
                        '$statusText  •  ${used ? LanguageService.tr('باقي', 'Left') : LanguageService.tr('الصلاحية', 'Validity')}: $left ${LanguageService.tr('يوم', 'd')}  •  ${LanguageService.tr('باقي', 'Left')}: ${(r['remainingGB'] as double).toStringAsFixed(2)}GB  •  ${LanguageService.tr('استهلك', 'Used')}: ${(r['usedGB'] as double).toStringAsFixed(2)}GB',
                        style: TextStyle(color: statusColor, fontSize: 11),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.print, color: AppColors.primaryDark, size: 20),
                            tooltip: LanguageService.tr('طباعة', 'Print'),
                            onPressed: () => _printSingleCard(u),
                          ),
                          IconButton(
                            icon: const Icon(Icons.autorenew, color: AppColors.primary, size: 22),
                            tooltip: LanguageService.tr('تجديد', 'Renew'),
                            onPressed: () => _showRenewDialog(u),
                          ),
                          IconButton(
                            icon: const Icon(Icons.share, color: AppColors.primaryDark, size: 20),
                            tooltip: LanguageService.tr('مشاركة واتساب', 'Share WhatsApp'),
                            onPressed: () {
                              _shareCardWhatsApp(
                                number: name,
                                price: _priceForCard(u),
                                quota: '${_quotaForCard(u)}GB',
                                validity: '${_daysForCard(u)} ${LanguageService.tr('يوم', 'days')}',
                              );
                            },
                          ),
                        ],
                      ),
                      onTap: () => _showCardDetails(u),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _filterChip(String label, String value) {
    final active = _cardsFilter == value;
    return GestureDetector(
      onTap: () => setState(() => _cardsFilter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.primary.withOpacity(0.4)),
        ),
        child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: active ? Colors.white : AppColors.textDark)),
      ),
    );
  }

  Widget _buildCreateTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _glass(),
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
              decoration: _glass(),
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
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            TextButton.icon(
                              onPressed: () => _shareCardWhatsApp(number: c, price: _lastPrice, quota: '${_lastQuota}GB', validity: '$_lastDays ${LanguageService.tr('يوم', 'days')}'),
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

  Widget _buildHostsTab() {
    final hosts = List.of(_hosts);
    hosts.sort((a, b) {
      int ipVal(String ip) => ip.split('.').fold(0, (v, p) => v * 256 + (int.tryParse(p) ?? 0));
      return ipVal('${a['address'] ?? ''}').compareTo(ipVal('${b['address'] ?? ''}'));
    });
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(vertical: 12)),
                  onPressed: _uploadHotspotPage,
                  icon: const Icon(Icons.upload_file, size: 18),
                  label: Text(LanguageService.tr('رفع صفحة', 'Upload Page'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(vertical: 12)),
                  onPressed: _uploadHotspotFolder,
                  icon: const Icon(Icons.folder_open, size: 18),
                  label: Text(LanguageService.tr('رفع فولدر', 'Upload Folder'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: hosts.isEmpty
              ? Center(child: Text(LanguageService.tr('لا يوجد أجهزة', 'No hosts'), style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold)))
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  itemCount: hosts.length,
                  separatorBuilder: (_, __) => const Divider(height: 1, color: Colors.black12),
                  itemBuilder: (c, i) {
                    final h = hosts[i];
                    final authorized = '${h['authorized'] ?? 'no'}' == 'yes';
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      leading: CircleAvatar(
                        radius: 18,
                        backgroundColor: authorized ? AppColors.primary.withOpacity(0.15) : Colors.orange.withOpacity(0.15),
                        child: Icon(Icons.phone_android, color: authorized ? AppColors.primaryDark : Colors.orange, size: 18),
                      ),
                      title: Text('${h['address'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark, fontSize: 14)),
                      subtitle: Text(
                        '${h['mac-address'] ?? ''}  •  ${authorized ? LanguageService.tr('دخل بالكارت', 'Authorized') : LanguageService.tr('لسه مدخلش', 'Not authorized')}',
                        style: const TextStyle(color: AppColors.petrolSoft, fontSize: 11),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _uploadHotspotPage() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.any);
    final path = res?.files.single.path;
    if (path == null) return;
    await _ftpUpload([File(path)], '');
  }

  Future<void> _uploadHotspotFolder() async {
    final dirPath = await FilePicker.platform.getDirectoryPath();
    if (dirPath == null) return;
    final files = Directory(dirPath).listSync(recursive: true).whereType<File>().toList();
    if (files.isEmpty) return;
    await _ftpUpload(files, dirPath);
  }

  Future<void> _ftpUpload(List<File> files, String baseDir) async {
    setState(() => _isLoading = true);
    final ftp = _FtpClient();
    try {
      await ftp.connect(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text);
      await ftp.cwdHotspot();
      for (final f in files) {
        var rel = baseDir.isEmpty ? f.uri.pathSegments.last : f.path.substring(baseDir.length + 1);
        rel = rel.replaceAll('\\', '/');
        final parts = rel.split('/');
        for (int i = 0; i < parts.length - 1; i++) {
          await ftp.mkdir(parts[i]);
          await ftp.cwd(parts[i]);
        }
        await ftp.upload(f, parts.last);
        for (int i = 0; i < parts.length - 1; i++) {
          await ftp.cwd('..');
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('${LanguageService.tr('تم رفع', 'Uploaded')} ${files.length} ${LanguageService.tr('ملف ✅', 'files ✅')}'),
          backgroundColor: AppColors.success,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('${LanguageService.tr('فشل الرفع', 'Upload failed')}: $e'),
          backgroundColor: AppColors.error,
        ));
      }
    } finally {
      await ftp.close();
      if (mounted) setState(() => _isLoading = false);
    }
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
        body: _isConnected ? _buildMainView() : _buildLoginView(),
      ),
    );
  }

  Future<void> _pickPrinter() async {
    bool ok = await PrinterService.pickAndConnect();
    if (ok) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('تم الاتصال بالطابعة', 'Printer connected'))));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('تعذر الاتصال', 'Connection failed'))));
    }
  }

  Future<void> _create() async {
    String effProfile;
    String effPrice;
    String effQuota;
    int effDays;
    String effBytes;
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
      String profileToUse = effProfile;
      try {
        final profilesRes = await MikrotikService().run(_hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text, '/ip/hotspot/user/profile/print');
        final availableNames = profilesRes.map((p) => '${p['name'] ?? ''}').where((n) => n.isNotEmpty).toSet();
        if (availableNames.isNotEmpty && !availableNames.contains(effProfile)) {
          profileToUse = availableNames.first;
        }
      } catch (_) {}
      final rnd = Random();
      final names = <String>[];
      for (int i = 0; i < _count; i++) names.add('${1000000 + rnd.nextInt(9000000)}');
      final todayStr = DateTime.now().toIso8601String().substring(0, 10);
      for (final name in names) {
        final res = await MikrotikService().run(
          _hostCtrl.text.trim(),
          _userCtrl.text.trim(),
          _passCtrl.text,
          '/ip/hotspot/user/add',
          [
            '=name=$name',
            '=password=',
            '=profile=$profileToUse',
            '=server=all',
            '=comment=created:$todayStr|days:$effDays',
            '=limit-bytes-total=$effBytes',
          ],
        );
        if (res.any((m) => m['__type__'] == '!trap')) {
          throw Exception('create failed');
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
      final sellErr = await DbService.sellNetCard(double.parse(effPrice) * _count);
      if (sellErr != null) throw Exception(sellErr);
      setState(() {
        _created = names;
        _msg = '${LanguageService.tr('تم إنشاء', 'Created')} $_count ${LanguageService.tr('كارت بنجاح', 'cards successfully')}';
        _lastPrice = effPrice;
        _lastQuota = effQuota;
        _lastDays = effDays.toString();
      });
      _playCardSound();
      _fetchData();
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

  Future<void> _printSingleCard(Map<String, dynamic> u) async {
    await PrinterService.printNetCard(
      '${u['name'] ?? ''}',
      _priceForCard(u),
      _quotaForCard(u),
      '${_daysForCard(u)} ${LanguageService.tr('يوم', 'days')}',
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(LanguageService.tr('تمت الطباعة', 'Printed'))),
      );
    }
  }
}

class _FtpClient {
  Socket? _sock;
  String _buf = '';

  Future<String> _readReply() async {
    final deadline = DateTime.now().add(const Duration(seconds: 10));
    while (DateTime.now().isBefore(deadline)) {
      final lines = _buf.split('\r\n');
      for (final line in lines) {
        if (line.length >= 4 && int.tryParse(line.substring(0, 3)) != null && line[3] == ' ') {
          _buf = '';
          return line;
        }
      }
      await Future.delayed(const Duration(milliseconds: 30));
    }
    throw Exception('FTP timeout');
  }

  Future<String> _cmd(String c) async {
    _sock!.write('$c\r\n');
    await _sock!.flush();
    return _readReply();
  }

  Future<void> connect(String host, String user, String pass) async {
    _sock = await Socket.connect(host, 21, timeout: const Duration(seconds: 5));
    _sock!.listen((d) => _buf += String.fromCharCodes(d));
    await _readReply();
    await _cmd('USER $user');
    final r = await _cmd('PASS $pass');
    if (!r.startsWith('230')) throw Exception('FTP login failed');
    await _cmd('TYPE I');
  }

  Future<void> cwd(String dir) async {
    await _cmd('CWD $dir');
  }

  Future<void> mkdir(String dir) async {
    await _cmd('MKD $dir');
  }

  Future<void> cwdHotspot() async {
    final r = await _cmd('CWD hotspot');
    if (!r.startsWith('250')) throw Exception('hotspot folder not found');
  }

  Future<void> upload(File file, String name) async {
    final pasv = await _cmd('PASV');
    final m = RegExp(r'\((\d+),(\d+),(\d+),(\d+),(\d+),(\d+)\)').firstMatch(pasv);
    if (m == null) throw Exception('PASV failed');
    final ip = '${m.group(1)}.${m.group(2)}.${m.group(3)}.${m.group(4)}';
    final port = int.parse(m.group(5)!) * 256 + int.parse(m.group(6)!);
    final data = await Socket.connect(ip, port, timeout: const Duration(seconds: 5));
    final r = await _cmd('STOR $name');
    if (!r.startsWith('150') && !r.startsWith('125')) {
      await data.close();
      throw Exception('STOR failed: $r');
    }
    data.add(await file.readAsBytes());
    await data.flush();
    await data.close();
    final done = await _readReply();
    if (!done.startsWith('226')) throw Exception('upload incomplete');
  }

  Future<void> close() async {
    try {
      await _cmd('QUIT');
    } catch (_) {}
    await _sock?.close();
  }
}
