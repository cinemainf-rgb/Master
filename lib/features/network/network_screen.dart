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
import '../../core/services/theme_service.dart';
import '../../data/models/net_card.dart';
import '../../widgets/pin_guard.dart';

class NetworkScreen extends StatefulWidget {
  const NetworkScreen({super.key});
  @override
  State<NetworkScreen> createState() => _NetworkScreenState();
}

class _NetworkScreenState extends State<NetworkScreen>
    with SingleTickerProviderStateMixin {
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
  final _customNumberCtrl = TextEditingController();
  final _costCtrl = TextEditingController(text: '0');
  bool _isCustomNumber = false;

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

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this, initialIndex: 2);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _loadSavedCredentials();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _routerTimer?.cancel();
    _player.dispose();
    _hostCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    _customPriceCtrl.dispose();
    _customQuotaCtrl.dispose();
    _customDaysCtrl.dispose();
    _customNumberCtrl.dispose();
    _costCtrl.dispose();
    super.dispose();
  }

  String _t(String ar, String en) => LanguageService.tr(ar, en);

  Future<bool> _onWillPop() async {
    if (_isConnected) {
      await _logout();
      if (mounted) Navigator.pop(context);
      return false;
    }
    return true;
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _playCardSound() async {
    try {
      await _player.play(AssetSource('sounds/success.mp3'));
    } catch (_) {}
  }

  Future<void> _fetchHealth() async {
    if (!_isConnected) return;
    try {
      final res = await MikrotikService().run(
        _hostCtrl.text.trim(),
        _userCtrl.text.trim(),
        _passCtrl.text,
        '/system/resource/print',
      );
      final cpu = res.isNotEmpty ? '${res.first['cpu-load'] ?? '--'}%' : '--';
      if (mounted) setState(() => _healthText = 'CPU: $cpu');
    } catch (_) {}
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
    return daysForProfile('${u['profile'] ?? ''}');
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
        await MikrotikService().run(
          _hostCtrl.text.trim(),
          _userCtrl.text.trim(),
          _passCtrl.text,
          '/system/resource/print',
        );
        _wasDisconnected = false;
        await _fetchData(silent: true);
      } catch (_) {
        if (!_wasDisconnected && mounted) {
          _wasDisconnected = true;
          _snack(_t('الراوتر فصل!', 'Router disconnected!'), isError: true);
        }
      }
    });
  }

  Map<String, dynamic> _cardRemaining(Map<String, dynamic> u) {
    final limitBytes =
        double.tryParse('${u['limit-bytes-total'] ?? 0}') ?? 0;
    final bytesOut = double.tryParse('${u['bytes-out'] ?? 0}') ?? 0;
    final bytesIn = double.tryParse('${u['bytes-in'] ?? 0}') ?? 0;
    final used = bytesIn + bytesOut;
    final remainingGB =
        limitBytes > 0 ? (limitBytes - used) / 1073741824 : 0.0;
    return {
      'remainingGB': remainingGB < 0 ? 0.0 : remainingGB,
      'usedGB': used / 1073741824,
    };
  }

  Future<void> _shareCardWhatsApp({
    required String number,
    required String price,
    required String quota,
    required String validity,
  }) async {
    final msg = 'FAZLAKA WIFI\n'
        '${_t('رقم الكارت', 'Card Number')}: $number\n'
        '${_t('السعر', 'Price')}: $price\n'
        '${_t('الباقة', 'Quota')}: $quota\n'
        '${_t('الصلاحية', 'Validity')}: $validity\n'
        '${_t('للتفعيل: افتح الواي فاي واكتب رقم الكارت فقط.', 'To activate: connect to WiFi and enter the card number.')}';
    try {
      await Share.share(msg);
    } catch (_) {
      final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(msg)}');
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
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

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: ThemeService.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.card_membership_rounded,
                  color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${_t('كارت', 'Card')} $name',
                style: TextStyle(
                  color: ThemeService.text(context),
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _detailRow(
              context,
              icon: Icons.calendar_today_rounded,
              label: used
                  ? _t('باقي', 'Remaining')
                  : _t('الصلاحية', 'Validity'),
              value: '$remDays ${_t('يوم', 'days')}',
              color: AppColors.info,
            ),
            const SizedBox(height: 8),
            _detailRow(
              context,
              icon: Icons.data_usage_rounded,
              label: _t('باقي', 'Remaining'),
              value: '${(r['remainingGB'] as double).toStringAsFixed(2)} GB',
              color: AppColors.success,
            ),
            const SizedBox(height: 8),
            _detailRow(
              context,
              icon: Icons.trending_up_rounded,
              label: _t('استهلك', 'Used'),
              value: '${(r['usedGB'] as double).toStringAsFixed(2)} GB',
              color: AppColors.warning,
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.pop(context);
              _shareCardWhatsApp(
                number: name,
                price: price,
                quota: '${quota}GB',
                validity: '$days ${_t('يوم', 'days')}',
              );
            },
            icon: const Icon(Icons.share_rounded, size: 18),
            label: Text(_t('واتساب', 'WhatsApp')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: Text(_t('تمام', 'OK')),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(BuildContext context,
      {required IconData icon,
      required String label,
      required String value,
      required Color color}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: ThemeService.text(context),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showRenewDialog(Map<String, dynamic> u) async {
    final cardName = '${u['name'] ?? ''}';
    String selectedProfile = '20';
    bool isCustom = false;
    final customPriceCtrl = TextEditingController();
    final customQuotaCtrl = TextEditingController();
    final customDaysCtrl = TextEditingController();
    final costCtrl = TextEditingController(text: '0');
    String payMethod = _t('كاش', 'Cash');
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
            backgroundColor: ThemeService.surface(context),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _t('تجديد كارت', 'Renew Card'),
                  style: TextStyle(
                    color: ThemeService.text(context),
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                Text(
                  cardName,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _t('اختر الفئة الجديدة', 'Choose new category'),
                    style: TextStyle(
                      color: ThemeService.textMuted(context),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: ['20', '50', '100', '200'].map((p) {
                      final selected = !isCustom && selectedProfile == p;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: GestureDetector(
                            onTap: () => setSt(() {
                              selectedProfile = p;
                              isCustom = false;
                            }),
                            child: Container(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 12),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.primary
                                    : ThemeService.surface(context),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color: AppColors.primary.withOpacity(0.4)),
                              ),
                              child: Text(
                                p,
                                style: TextStyle(
                                  color: selected
                                      ? Colors.white
                                      : ThemeService.text(context),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () => setSt(() => isCustom = !isCustom),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: isCustom
                            ? AppColors.primary
                            : ThemeService.surface(context),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.primary),
                      ),
                      child: Text(
                        _t('باقة مخصوص', 'Custom Package'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: isCustom
                              ? Colors.white
                              : ThemeService.text(context),
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (isCustom) ...[
                    _customField(customPriceCtrl, _t('السعر', 'Price')),
                    const SizedBox(height: 8),
                    _customField(
                        customQuotaCtrl, _t('الجيجا', 'Quota (GB)')),
                    const SizedBox(height: 8),
                    _customField(customDaysCtrl, _t('الأيام', 'Days')),
                    const SizedBox(height: 8),
                  ] else
                    Text(
                      '${quotaFor(selectedProfile)} ${_t('جيجا', 'GB')} - ${daysForProfile(selectedProfile)} ${_t('يوم', 'days')}',
                      style: TextStyle(
                        color: ThemeService.textMuted(context),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  const SizedBox(height: 10),
                  _customField(
                      costCtrl, _t('تكلفة الكارت من المزود', 'Card cost from ISP')),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: payMethod,
                    decoration: InputDecoration(
                        labelText: _t('طريقة الدفع', 'Payment Method')),
                    items: [
                      DropdownMenuItem(
                          value: _t('كاش', 'Cash'),
                          child: Text(_t('كاش', 'Cash'))),
                      DropdownMenuItem(
                          value: _t('محفظة', 'Wallet'),
                          child: Text(_t('محفظة', 'Wallet'))),
                      DropdownMenuItem(
                          value: _t('أجل', 'Credit'),
                          child: Text(_t('أجل', 'Credit'))),
                    ],
                    onChanged: (v) => setSt(() => payMethod = v!),
                  ),
                  if (payMethod == _t('محفظة', 'Wallet')) ...[
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: selectedWalletId,
                      decoration: InputDecoration(
                          labelText: _t('اختر المحفظة', 'Select Wallet')),
                      items: wallets
                          .map((w) => DropdownMenuItem(
                              value: w.id, child: Text(w.name)))
                          .toList(),
                      onChanged: (v) => setSt(() => selectedWalletId = v),
                    ),
                  ],
                  if (payMethod == _t('أجل', 'Credit')) ...[
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: selectedCustomerId,
                      decoration: InputDecoration(
                          labelText: _t('اختر العميل', 'Select Customer')),
                      items: customers
                          .map((cu) => DropdownMenuItem(
                              value: cu.id, child: Text(cu.name)))
                          .toList(),
                      onChanged: (v) => setSt(() => selectedCustomerId = v),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(c),
                child: Text(_t('إلغاء', 'Cancel')),
              ),
              ElevatedButton(
                onPressed: busy
                    ? null
                    : () async {
                        if (isCustom &&
                            (customPriceCtrl.text.trim().isEmpty ||
                                customQuotaCtrl.text.trim().isEmpty ||
                                customDaysCtrl.text.trim().isEmpty)) {
                          _snack(
                              _t('اكتب السعر والجيجا والأيام',
                                  'Enter price, quota, and days'),
                              isError: true);
                          return;
                        }
                        if (payMethod == _t('محفظة', 'Wallet') &&
                            selectedWalletId == null) {
                          _snack(_t('اختر المحفظة!', 'Select wallet!'),
                              isError: true);
                          return;
                        }
                        if (payMethod == _t('أجل', 'Credit') &&
                            selectedCustomerId == null) {
                          _snack(_t('اختر العميل!', 'Select customer!'),
                              isError: true);
                          return;
                        }
                        final effProfile = isCustom ? 'custom' : selectedProfile;
                        final effPrice = isCustom
                            ? customPriceCtrl.text.trim()
                            : selectedProfile;
                        final effQuota = isCustom
                            ? customQuotaCtrl.text.trim()
                            : quotaFor(selectedProfile);
                        final effDays = isCustom
                            ? (int.tryParse(customDaysCtrl.text.trim()) ?? 30)
                            : daysForProfile(selectedProfile);
                        final effBytes = isCustom
                            ? (double.parse(effQuota) * 1024 * 1024 * 1024)
                                .toInt()
                                .toString()
                            : bytesFor(selectedProfile);
                        final effCost = double.tryParse(costCtrl.text.trim()) ?? 0;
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
                          cost: effCost,
                        );
                        setSt(() => busy = false);
                        if (ok && c.mounted) Navigator.pop(c);
                      },
                child: busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : Text(_t('تجديد', 'Renew')),
              ),
            ],
          );
        },
      ),
    );
    customPriceCtrl.dispose();
    customQuotaCtrl.dispose();
    customDaysCtrl.dispose();
    costCtrl.dispose();
  }

  Widget _customField(TextEditingController ctrl, String label) {
    return TextField(
      controller: ctrl,
      keyboardType: TextInputType.number,
      style: TextStyle(color: ThemeService.text(context), fontSize: 13),
      decoration: InputDecoration(labelText: label),
    );
  }

  Future<bool> _performRenewal({
    required String cardName,
    required String newProfile,
    required double newPrice,
    required int newDays,
    required String newBytes,
    required String paymentMethod,
    String? walletId,
    String? customerId,
    double cost = 0,
  }) async {
    try {
      final allRes = await MikrotikService().run(
        _hostCtrl.text.trim(),
        _userCtrl.text.trim(),
        _passCtrl.text,
        '/ip/hotspot/user/print',
      );
      final found =
          allRes.where((m) => '${m['name'] ?? ''}' == cardName).toList();
      if (found.isEmpty) {
        throw Exception(
            _t('الكارت مش موجود على الراوتر', 'Card not found on router'));
      }
      final oldId = found.first['.id']?.toString() ?? '';
      String profileToUse = newProfile;
      try {
        final profilesRes = await MikrotikService().run(
          _hostCtrl.text.trim(),
          _userCtrl.text.trim(),
          _passCtrl.text,
          '/ip/hotspot/user/profile/print',
        );
        final availableNames = profilesRes
            .map((p) => '${p['name'] ?? ''}')
            .where((n) => n.isNotEmpty)
            .toSet();
        if (availableNames.isNotEmpty &&
            !availableNames.contains(newProfile)) {
          profileToUse = availableNames.first;
        }
      } catch (_) {}
      if (oldId.isNotEmpty) {
        await MikrotikService().run(
          _hostCtrl.text.trim(),
          _userCtrl.text.trim(),
          _passCtrl.text,
          '/ip/hotspot/user/remove',
          ['=numbers=$oldId'],
        );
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
        throw Exception(
            _t('فشل إنشاء الكارت الجديد', 'Failed to create new card'));
      }
      final err = await DbService.renewNetCard(
        cardName: cardName,
        price: newPrice,
        paymentMethod: paymentMethod,
        walletId: walletId,
        customerId: customerId,
        cost: cost,
      );
      if (err != null) {
        _snack(
            '${_t('تم التجديد لكن فشل تسجيل الدفع', 'Renewed but failed to record payment')}: $err',
            isError: true);
        _fetchData();
        return true;
      }
      _fetchData();
      _snack(_t('تم التجديد بنجاح', 'Renewed successfully'));
      return true;
    } catch (e) {
      _snack('${_t('فشل التجديد', 'Renewal failed')}: $e', isError: true);
      return false;
    }
  }

  Future<void> _disconnectAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: ThemeService.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          _t('فصل الكل؟', 'Disconnect all?'),
          style: const TextStyle(
              color: AppColors.error, fontWeight: FontWeight.w800),
        ),
        content: Text(_t('هتفصل كل المتصلين دلوقتي',
            'All active users will be disconnected')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(_t('لا', 'No')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(context, true),
            child: Text(_t('اه افصل', 'Yes')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    for (final u in List.of(_activeUsers)) {
      final id = u['.id']?.toString() ?? '';
      if (id.isNotEmpty) {
        try {
          await MikrotikService().kickUser(
            _hostCtrl.text.trim(),
            _userCtrl.text.trim(),
            _passCtrl.text,
            id,
          );
        } catch (_) {}
      }
    }
    _fetchData();
    _snack(_t('تم فصل الكل', 'All disconnected'));
  }

  Future<void> _rebootRouter() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: ThemeService.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          _t('إعادة تشغيل الراوتر؟', 'Reboot router?'),
          style: const TextStyle(
              color: AppColors.warning, fontWeight: FontWeight.w800),
        ),
        content: Text(_t('الراوتر هيفصل دقيقتين ويرجع',
            'Router will be back in 2 minutes')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(_t('لا', 'No')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.warning),
            onPressed: () => Navigator.pop(context, true),
            child: Text(_t('اه', 'Yes')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await MikrotikService().run(
        _hostCtrl.text.trim(),
        _userCtrl.text.trim(),
        _passCtrl.text,
        '/system/reboot',
      );
      _snack(_t('جارى إعادة التشغيل...', 'Rebooting...'));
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
    _snack(_t('تم حفظ البيانات', 'Saved'));
  }

  Future<void> _doLogin() async {
    setState(() {
      _isLoading = true;
      _connectionMsg = _t('جاري الاتصال بالراوتر...', 'Connecting...');
    });
    try {
      await MikrotikService().run(
        _hostCtrl.text.trim(),
        _userCtrl.text.trim(),
        _passCtrl.text,
        '/ip/hotspot/user/print',
      );
      setState(() {
        _isConnected = true;
        _isLoading = false;
        _connectionMsg = '';
      });
      _fetchData();
      _fetchHealth();
      _startRouterWatch();
      PrinterService.autoConnect().then((_) => setState(() {}));
    } catch (e) {
      setState(() {
        _isLoading = false;
        _connectionMsg =
            _t('تعذر الاتصال، تأكد من الـ IP والباسورد', 'Connection failed');
      });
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
      final all = await MikrotikService().getAllUsers(
        _hostCtrl.text.trim(),
        _userCtrl.text.trim(),
        _passCtrl.text,
      );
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
            await MikrotikService().run(
              _hostCtrl.text.trim(),
              _userCtrl.text.trim(),
              _passCtrl.text,
              '/ip/hotspot/user/set',
              ['=numbers=$id', '=comment=$newComment'],
            );
            u['comment'] = newComment;
          } catch (_) {}
        }
      }

      var active = await MikrotikService().getActiveUsers(
        _hostCtrl.text.trim(),
        _userCtrl.text.trim(),
        _passCtrl.text,
      );

      final kickedNames = <String>{};
      for (final u in all) {
        if (!_isExpiredReal(u)) continue;
        if ((u['disabled'] ?? 'false') == 'true') continue;
        final id = u['.id']?.toString() ?? '';
        if (id.isNotEmpty) {
          try {
            await MikrotikService().run(
              _hostCtrl.text.trim(),
              _userCtrl.text.trim(),
              _passCtrl.text,
              '/ip/hotspot/user/set',
              ['=numbers=$id', '=disabled=yes'],
            );
            u['disabled'] = 'true';
          } catch (_) {}
        }
        final name = '${u['name'] ?? ''}';
        for (final a in active) {
          if ('${a['user'] ?? ''}' == name) {
            final aid = a['.id']?.toString() ?? '';
            if (aid.isNotEmpty) {
              try {
                await MikrotikService().run(
                  _hostCtrl.text.trim(),
                  _userCtrl.text.trim(),
                  _passCtrl.text,
                  '/ip/hotspot/active/remove',
                  ['=numbers=$aid'],
                );
                kickedNames.add(name);
              } catch (_) {}
            }
          }
        }
      }
      active = active
          .where((a) => !kickedNames.contains('${a['user'] ?? ''}'))
          .toList();

      List<Map<String, dynamic>> hosts = [];
      try {
        hosts = await MikrotikService().run(
          _hostCtrl.text.trim(),
          _userCtrl.text.trim(),
          _passCtrl.text,
          '/ip/hotspot/host/print',
        );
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
        backgroundColor: ThemeService.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          _t('حذف الكروت المنتهية؟', 'Delete expired cards?'),
          style: const TextStyle(
              color: AppColors.error, fontWeight: FontWeight.w800),
        ),
        content: Text(_t('هيتم حذف كل الكروت المعطلة نهائياً',
            'All disabled cards will be permanently deleted')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(_t('لا', 'No')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(c, true),
            child: Text(_t('نعم احذف', 'Yes, Delete')),
          ),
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
          await MikrotikService().removeUser(
            _hostCtrl.text.trim(),
            _userCtrl.text.trim(),
            _passCtrl.text,
            id,
          );
          deleted++;
        } catch (_) {}
      }
    }
    await _fetchData();
    _snack('${_t('تم حذف', 'Deleted')} $deleted ${_t('كارت', 'cards')}');
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: ThemeService.bg(context),
        appBar: AppBar(
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.info.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.wifi_rounded,
                    color: AppColors.info, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                _t('شبكة المايكروتيك', 'MikroTik Network'),
                style: TextStyle(
                  color: ThemeService.text(context),
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
            ],
          ),
          actions: [
            if (_isConnected) ...[
              IconButton(
                icon: const Icon(Icons.logout_rounded,
                    color: AppColors.error),
                onPressed: _logout,
              ),
              IconButton(
                icon: const Icon(Icons.refresh_rounded,
                    color: AppColors.primary),
                onPressed: _fetchData,
              ),
            ],
          ],
        ),
        body: _isConnected ? _buildMainView() : _buildLoginView(),
      ),
    );
  }

  Widget _buildLoginView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppColors.info.withOpacity(0.14),
              shape: BoxShape.circle,
              border: Border.all(
                  color: AppColors.info.withOpacity(0.4), width: 2),
              boxShadow: [
                BoxShadow(
                  color: AppColors.info.withOpacity(0.3),
                  blurRadius: 30,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: const Icon(Icons.router_rounded,
                size: 64, color: AppColors.info),
          ),
          const SizedBox(height: 24),
          Text(
            _t('الاتصال بالراوتر', 'Connect to Router'),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: ThemeService.text(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _t('ادخل بيانات الراوتر للبدء',
                'Enter router credentials to start'),
            style: TextStyle(
              fontSize: 13,
              color: ThemeService.textMuted(context),
            ),
          ),
          const SizedBox(height: 28),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: ThemeService.surface(context),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: ThemeService.border(context)),
            ),
            child: Column(
              children: [
                TextField(
                  controller: _hostCtrl,
                  style: TextStyle(
                      color: ThemeService.text(context), fontSize: 14),
                  decoration: InputDecoration(
                    labelText: _t('عنوان السيرفر', 'Server IP'),
                    prefixIcon: const Icon(Icons.language_rounded,
                        color: AppColors.info),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _userCtrl,
                  style: TextStyle(
                      color: ThemeService.text(context), fontSize: 14),
                  decoration: InputDecoration(
                    labelText: _t('اسم المستخدم', 'Username'),
                    prefixIcon: const Icon(Icons.person_rounded,
                        color: AppColors.info),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _passCtrl,
                  obscureText: true,
                  style: TextStyle(
                      color: ThemeService.text(context), fontSize: 14),
                  decoration: InputDecoration(
                    labelText: _t('كلمة السر', 'Password'),
                    prefixIcon: const Icon(Icons.lock_rounded,
                        color: AppColors.info),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.info,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _isLoading ? null : _doLogin,
              child: _isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.login_rounded,
                            color: Colors.white, size: 22),
                        const SizedBox(width: 8),
                        Text(
                          _t('دخول', 'CONNECT'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.info),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _saveCredentials,
              icon: const Icon(Icons.save_rounded, color: AppColors.info),
              label: Text(
                _t('حفظ البيانات', 'Save Credentials'),
                style: const TextStyle(
                  color: AppColors.info,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          if (_connectionMsg.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 20),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.error.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.error.withOpacity(0.4)),
                ),
                child: Text(
                  _connectionMsg,
                  style: const TextStyle(
                    color: AppColors.error,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMainView() {
    return Column(
      children: [
        _buildHealthBar(),
        _buildTabs(),
        Expanded(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.info))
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

  Widget _buildHealthBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ThemeService.surface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ThemeService.border(context)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.thermostat_rounded,
                    size: 14, color: AppColors.success),
              ),
              const SizedBox(width: 6),
              Text(
                _healthText,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: ThemeService.text(context),
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${_t('متصل', 'Active')}: ${_activeUsers.length}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _miniBtn(Icons.refresh_rounded, _t('تحديث', 'Refresh'),
                  AppColors.primary, () => _fetchData()),
              _miniBtn(Icons.power_off_rounded, _t('فصل الكل', 'Disconnect'),
                  AppColors.error, _disconnectAll),
              _miniBtn(Icons.restart_alt_rounded, _t('ريستارت', 'Reboot'),
                  AppColors.warning, _rebootRouter),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniBtn(
      IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabs() {
    final tabs = [
      {'label': _t('المتصلين', 'Active'), 'icon': Icons.wifi_rounded},
      {'label': _t('الكروت', 'Cards'), 'icon': Icons.card_membership_rounded},
      {'label': _t('إنشاء', 'Create'), 'icon': Icons.add_circle_rounded},
      {'label': _t('الهوست', 'Hosts'), 'icon': Icons.devices_rounded},
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: List.generate(tabs.length, (i) {
          final selected = _tabController.index == i;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: GestureDetector(
                onTap: () {
                  _tabController.animateTo(i);
                  setState(() {});
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.info
                        : ThemeService.surface(context),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected
                          ? AppColors.info
                          : ThemeService.border(context),
                    ),
                    boxShadow: selected
                        ? [
                            BoxShadow(
                              color: AppColors.info.withOpacity(0.35),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    children: [
                      Icon(
                        tabs[i]['icon'] as IconData,
                        size: 18,
                        color: selected
                            ? Colors.white
                            : ThemeService.textMuted(context),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tabs[i]['label'] as String,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: selected
                              ? Colors.white
                              : ThemeService.text(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            style: TextStyle(
                color: ThemeService.text(context), fontSize: 13),
            decoration: InputDecoration(
              hintText: _t('ابحث بالاسم أو IP...', 'Search by name or IP...'),
              prefixIcon: const Icon(Icons.search_rounded,
                  color: AppColors.info, size: 20),
            ),
            onChanged: (v) => setState(() => _searchActive = v),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? _emptyState(
                  Icons.wifi_off_rounded,
                  _t('لا يوجد متصلين حالياً', 'No active users'))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filtered.length,
                  itemBuilder: (c, i) {
                    final u = filtered[i];
                    final name = '${u['user'] ?? u['name'] ?? 'Unknown'}';
                    final match = _allUsers
                        .where((x) => '${x['name']}' == name)
                        .toList();
                    final rem = match.isNotEmpty
                        ? _cardRemaining(match.first)
                        : {'remainingGB': 0.0, 'usedGB': 0.0};
                    final usedGB = rem['usedGB'] as double;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: ThemeService.surface(context),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: ThemeService.border(context)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppColors.success.withOpacity(0.14),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.wifi_rounded,
                                color: AppColors.success, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: ThemeService.text(context),
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'IP: ${u['address'] ?? '--'}',
                                  style: TextStyle(
                                    color: ThemeService.textMuted(context),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '${_t('استهلك', 'Used')}: ${usedGB.toStringAsFixed(2)}GB  •  ${_t('باقي', 'Left')}: ${(rem['remainingGB'] as double).toStringAsFixed(2)}GB',
                                  style: TextStyle(
                                    color: ThemeService.textMuted(context),
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.logout_rounded,
                                color: AppColors.error, size: 20),
                            onPressed: () async {
                              final id = u['.id']?.toString() ?? '';
                              if (id.isNotEmpty) {
                                await MikrotikService().kickUser(
                                  _hostCtrl.text.trim(),
                                  _userCtrl.text.trim(),
                                  _passCtrl.text,
                                  id,
                                );
                                _fetchData();
                              }
                            },
                          ),
                        ],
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
        final m = RegExp(r'created:(\d{4}-\d{2}-\d{2})')
            .firstMatch('${u['comment'] ?? ''}');
        return m?.group(1) ?? '';
      }

      return createdOf(b).compareTo(createdOf(a));
    });

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: TextField(
            style: TextStyle(
                color: ThemeService.text(context), fontSize: 13),
            decoration: InputDecoration(
              hintText:
                  _t('ابحث برقم الكارت...', 'Search by card number...'),
              prefixIcon: const Icon(Icons.search_rounded,
                  color: AppColors.info, size: 20),
            ),
            onChanged: (v) => setState(() => _searchCards = v),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _filterChip(_t('الكل', 'All'), 'all'),
                const SizedBox(width: 6),
                _filterChip(_t('شغال', 'Active'), 'active'),
                const SizedBox(width: 6),
                _filterChip(
                    _t('قرب يخلص', 'About to expire'), 'about_expire'),
                const SizedBox(width: 6),
                _filterChip(_t('منتهي', 'Expired'), 'expired'),
                const SizedBox(width: 6),
                TextButton.icon(
                  onPressed: _deleteExpired,
                  icon: const Icon(Icons.delete_sweep_rounded,
                      size: 16, color: AppColors.error),
                  label: Text(
                    _t('حذف المنتهي', 'Delete Expired'),
                    style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.error,
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? _emptyState(
                  Icons.card_membership_rounded,
                  _t('لا يوجد كروت', 'No cards'))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filtered.length,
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
                      statusText = _t('منتهي', 'Expired');
                      statusColor = AppColors.error;
                    } else if (!used) {
                      statusText = _t('لم يستخدم', 'Not used');
                      statusColor = AppColors.primary;
                    } else if (left <= 1) {
                      statusText = _t('قرب يخلص', 'About to expire');
                      statusColor = AppColors.warning;
                    } else {
                      statusText = _t('شغال', 'Active');
                      statusColor = AppColors.success;
                    }
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: ThemeService.surface(context),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDis
                              ? AppColors.error.withOpacity(0.3)
                              : ThemeService.border(context),
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: (isDis
                                          ? AppColors.error
                                          : AppColors.primary)
                                      .withOpacity(0.14),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.card_membership_rounded,
                                  color: isDis
                                      ? AppColors.error
                                      : AppColors.primary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      name,
                                      style: TextStyle(
                                        color:
                                            ThemeService.text(context),
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Row(
                                      children: [
                                        Container(
                                          padding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 2),
                                          decoration: BoxDecoration(
                                            color: statusColor
                                                .withOpacity(0.14),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            statusText,
                                            style: TextStyle(
                                              color: statusColor,
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          '${used ? _t('باقي', 'Left') : _t('الصلاحية', 'Validity')}: $left ${_t('يوم', 'd')}',
                                          style: TextStyle(
                                            color: ThemeService.textMuted(
                                                context),
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: ThemeService.bg(context),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${_t('باقي', 'Left')}: ${(r['remainingGB'] as double).toStringAsFixed(2)}GB',
                                  style: TextStyle(
                                    color: ThemeService.textMuted(context),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${_t('استهلك', 'Used')}: ${(r['usedGB'] as double).toStringAsFixed(2)}GB',
                                  style: TextStyle(
                                    color: ThemeService.textMuted(context),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(
                                        color: AppColors.primary
                                            .withOpacity(0.5)),
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 8),
                                  ),
                                  onPressed: () => _showCardDetails(u),
                                  icon: const Icon(Icons.info_outline_rounded,
                                      size: 14, color: AppColors.primary),
                                  label: Text(
                                    _t('تفاصيل', 'Details'),
                                    style: const TextStyle(
                                        color: AppColors.primary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(
                                        color: AppColors.info
                                            .withOpacity(0.5)),
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 8),
                                  ),
                                  onPressed: () => _printSingleCard(u),
                                  icon: const Icon(Icons.print_rounded,
                                      size: 14, color: AppColors.info),
                                  label: Text(
                                    _t('طباعة', 'Print'),
                                    style: const TextStyle(
                                        color: AppColors.info,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(
                                        color: AppColors.warning
                                            .withOpacity(0.5)),
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 8),
                                  ),
                                  onPressed: () => _shareCardWhatsApp(
                                    number: name,
                                    price: _priceForCard(u),
                                    quota: '${_quotaForCard(u)}GB',
                                    validity:
                                        '${_daysForCard(u)} ${_t('يوم', 'days')}',
                                  ),
                                  icon: const Icon(Icons.share_rounded,
                                      size: 14, color: AppColors.warning),
                                  label: Text(
                                    _t('مشاركة', 'Share'),
                                    style: const TextStyle(
                                        color: AppColors.warning,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 8),
                                  ),
                                  onPressed: () => _showRenewDialog(u),
                                  icon: const Icon(Icons.autorenew_rounded,
                                      size: 14, color: Colors.white),
                                  label: Text(
                                    _t('تجديد', 'Renew'),
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? AppColors.info : ThemeService.surface(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? AppColors.info : ThemeService.border(context),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: active ? Colors.white : ThemeService.text(context),
          ),
        ),
      ),
    );
  }

  Widget _buildCreateTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: ThemeService.surface(context),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: ThemeService.border(context)),
            ),
            child: Column(
              children: [
                Text(
                  _t('اختر فئة الكارت', 'Choose Card Category'),
                  style: TextStyle(
                    color: ThemeService.text(context),
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: ['20', '50', '100', '200'].map((p) {
                    final selected = !_isCustom && _profile == p;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: GestureDetector(
                          onTap: () => setState(() {
                            _profile = p;
                            _isCustom = false;
                          }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.primary
                                  : ThemeService.bg(context),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: AppColors.primary.withOpacity(0.4)),
                            ),
                            child: Text(
                              p,
                              style: TextStyle(
                                color: selected
                                    ? Colors.white
                                    : ThemeService.text(context),
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: () => setState(() => _isCustom = !_isCustom),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _isCustom
                          ? AppColors.primary
                          : ThemeService.bg(context),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.primary),
                    ),
                    child: Text(
                      _t('باقة مخصوص', 'Custom Package'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _isCustom
                            ? Colors.white
                            : ThemeService.text(context),
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                if (_isCustom) ...[
                  _customField(_customPriceCtrl, _t('السعر', 'Price')),
                  const SizedBox(height: 8),
                  _customField(_customQuotaCtrl, _t('الجيجا', 'Quota (GB)')),
                  const SizedBox(height: 8),
                  _customField(_customDaysCtrl, _t('الأيام', 'Days')),
                  const SizedBox(height: 8),
                ] else
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.data_usage_rounded,
                            color: AppColors.primary, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          '${quotaFor(_profile)} ${_t('جيجا', 'GB')} - ${daysForProfile(_profile)} ${_t('يوم', 'days')}',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                // ═══════ Cost field ═══════
                const SizedBox(height: 12),
                _customField(_costCtrl,
                    _t('تكلفة الكارت (من المزود)', 'Card Cost (from ISP)')),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    _t(
                      'الربح الصافي = السعر − التكلفة',
                      'Net profit = price − cost',
                    ),
                    style: TextStyle(
                      fontSize: 10.5,
                      color: ThemeService.textMuted(context),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                // ═══════ Number Mode ═══════
                const SizedBox(height: 14),
                Container(
                  decoration: BoxDecoration(
                    color: ThemeService.bg(context),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.all(4),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () =>
                              setState(() => _isCustomNumber = false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: !_isCustomNumber
                                  ? AppColors.primary
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.casino_rounded,
                                  size: 16,
                                  color: !_isCustomNumber
                                      ? Colors.white
                                      : ThemeService.textMuted(context),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _t('عشوائي', 'Random'),
                                  style: TextStyle(
                                    color: !_isCustomNumber
                                        ? Colors.white
                                        : ThemeService.text(context),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () =>
                              setState(() => _isCustomNumber = true),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: _isCustomNumber
                                  ? AppColors.primary
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.edit_rounded,
                                  size: 16,
                                  color: _isCustomNumber
                                      ? Colors.white
                                      : ThemeService.textMuted(context),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _t('باختياري', 'Custom'),
                                  style: TextStyle(
                                    color: _isCustomNumber
                                        ? Colors.white
                                        : ThemeService.text(context),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_isCustomNumber) ...[
                  const SizedBox(height: 10),
                  _customField(
                    _customNumberCtrl,
                    _t('رقم الكارت (7 أرقام)', 'Card Number (7 digits)'),
                  ),
                  if (_count > 1 &&
                      _customNumberCtrl.text.length == 7 &&
                      int.tryParse(_customNumberCtrl.text) != null) ...[
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        _t('الأرقام: ', 'Numbers: ') +
                            List.generate(_count, (i) {
                              final base = int.parse(_customNumberCtrl.text);
                              return '${base + i}';
                            }).join('، '),
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
                // ═══════ Count ═══════
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${_t('عدد الكروت', 'Count')}:',
                      style: TextStyle(
                        color: ThemeService.text(context),
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 14),
                    IconButton(
                      icon: const Icon(Icons.add_circle_rounded,
                          color: AppColors.primary),
                      onPressed: () => setState(() => _count++),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$_count',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.remove_circle_rounded,
                          color: AppColors.error),
                      onPressed: () {
                        if (_count > 1) setState(() => _count--);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _busy ? null : _create,
                    icon: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.add_rounded, color: Colors.white),
                    label: Text(
                      _busy
                          ? _t('جاري الإنشاء...', 'Creating...')
                          : _t('إنشاء', 'Create'),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.info),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _print,
                  icon: const Icon(Icons.print_rounded,
                      color: AppColors.info, size: 18),
                  label: Text(
                    _t('طباعة', 'Print'),
                    style: const TextStyle(
                        color: AppColors.info,
                        fontSize: 13,
                        fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primary),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _pickPrinter,
                  icon: const Icon(Icons.bluetooth_rounded,
                      color: AppColors.primary, size: 18),
                  label: Text(
                    PrinterService.printerName == 'غير متصلة'
                        ? _t('الطابعة', 'Printer')
                        : PrinterService.printerName,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary),
                  ),
                ),
              ),
            ],
          ),
          if (_msg.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppColors.primary.withOpacity(0.4)),
                ),
                child: Text(
                  _msg,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ),
          if (_created.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: ThemeService.surface(context),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: ThemeService.border(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.check_circle_rounded,
                          color: AppColors.success, size: 18),
                      const SizedBox(width: 6),
                      Text(
                        _t('الكروت الجاهزة', 'Generated Cards'),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: ThemeService.text(context),
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ..._created.map((c) => Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.06),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: AppColors.primary.withOpacity(0.3)),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'FAZLAKA',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 2,
                                color: ThemeService.text(context),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              c,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: AppColors.primary,
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${_t('السعر', 'Price')}: $_lastPrice  •  ${_t('الباقة', 'Quota')}: ${_lastQuota}GB  •  ${_t('الصلاحية', 'Validity')}: $_lastDays ${_t('يوم', 'days')}',
                              style: TextStyle(
                                color: ThemeService.textMuted(context),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                TextButton.icon(
                                  onPressed: () => _shareCardWhatsApp(
                                    number: c,
                                    price: _lastPrice,
                                    quota: '${_lastQuota}GB',
                                    validity:
                                        '$_lastDays ${_t('يوم', 'days')}',
                                  ),
                                  icon: const Icon(Icons.share_rounded,
                                      size: 14, color: AppColors.info),
                                  label: Text(
                                    _t('واتساب', 'WhatsApp'),
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.info,
                                        fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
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
      int ipVal(String ip) => ip
          .split('.')
          .fold(0, (v, p) => v * 256 + (int.tryParse(p) ?? 0));
      return ipVal('${a['address'] ?? ''}')
          .compareTo(ipVal('${b['address'] ?? ''}'));
    });

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.info,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: _uploadHotspotPage,
                  icon: const Icon(Icons.upload_file_rounded, size: 18),
                  label: Text(
                    _t('رفع صفحة', 'Upload Page'),
                    style: const TextStyle(
                        fontSize: 12.5, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: _uploadHotspotFolder,
                  icon: const Icon(Icons.folder_open_rounded, size: 18),
                  label: Text(
                    _t('رفع فولدر', 'Upload Folder'),
                    style: const TextStyle(
                        fontSize: 12.5, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: hosts.isEmpty
              ? _emptyState(
                  Icons.devices_other_rounded,
                  _t('لا يوجد أجهزة', 'No hosts'))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: hosts.length,
                  itemBuilder: (c, i) {
                    final h = hosts[i];
                    final authorized =
                        '${h['authorized'] ?? 'no'}' == 'yes';
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: ThemeService.surface(context),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: authorized
                              ? AppColors.primary.withOpacity(0.3)
                              : AppColors.warning.withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: (authorized
                                      ? AppColors.primary
                                      : AppColors.warning)
                                  .withOpacity(0.14),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.phone_android_rounded,
                              color: authorized
                                  ? AppColors.primary
                                  : AppColors.warning,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${h['address'] ?? '--'}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: ThemeService.text(context),
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${h['mac-address'] ?? '--'}',
                                  style: TextStyle(
                                    color: ThemeService.textMuted(context),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: (authorized
                                      ? AppColors.primary
                                      : AppColors.warning)
                                  .withOpacity(0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              authorized
                                  ? _t('دخل بالكارت', 'Authorized')
                                  : _t('لسه مدخلش', 'Not auth'),
                              style: TextStyle(
                                color: authorized
                                    ? AppColors.primary
                                    : AppColors.warning,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _emptyState(IconData icon, String message) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 64,
            color: ThemeService.textMuted(context).withOpacity(0.5),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            style: TextStyle(
              color: ThemeService.textMuted(context),
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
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
    final files =
        Directory(dirPath).listSync(recursive: true).whereType<File>().toList();
    if (files.isEmpty) return;
    await _ftpUpload(files, dirPath);
  }

  Future<void> _ftpUpload(List<File> files, String baseDir) async {
    setState(() => _isLoading = true);
    final ftp = _FtpClient();
    try {
      await ftp.connect(
          _hostCtrl.text.trim(), _userCtrl.text.trim(), _passCtrl.text);
      await ftp.cwdHotspot();
      for (final f in files) {
        var rel = baseDir.isEmpty
            ? f.uri.pathSegments.last
            : f.path.substring(baseDir.length + 1);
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
      _snack(
          '${_t('تم رفع', 'Uploaded')} ${files.length} ${_t('ملف', 'files')}');
    } catch (e) {
      _snack('${_t('فشل الرفع', 'Upload failed')}: $e', isError: true);
    } finally {
      await ftp.close();
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickPrinter() async {
    bool ok = await PrinterService.pickAndConnect();
    if (ok) {
      setState(() {});
      _snack(_t('تم الاتصال بالطابعة', 'Printer connected'));
    } else {
      _snack(_t('تعذر الاتصال', 'Connection failed'), isError: true);
    }
  }

  Future<void> _create() async {
    String effProfile;
    String effPrice;
    String effQuota;
    int effDays;
    String effBytes;
    if (_isCustom) {
      if (_customPriceCtrl.text.trim().isEmpty ||
          _customQuotaCtrl.text.trim().isEmpty ||
          _customDaysCtrl.text.trim().isEmpty) {
        setState(() => _msg =
            _t('اكتب السعر والجيجا والأيام', 'Enter price, quota, and days'));
        return;
      }
      effProfile = 'custom';
      effPrice = _customPriceCtrl.text.trim();
      effQuota = _customQuotaCtrl.text.trim();
      effDays = int.tryParse(_customDaysCtrl.text.trim()) ?? 30;
      effBytes = (double.parse(effQuota) * 1024 * 1024 * 1024)
          .toInt()
          .toString();
    } else {
      effProfile = _profile;
      effPrice = _profile;
      effQuota = quotaFor(_profile);
      effDays = daysForProfile(_profile);
      effBytes = bytesFor(_profile);
    }

    final costPerCard = double.tryParse(_costCtrl.text.trim()) ?? 0;

    // ═══════ Generate names ═══════
    final names = <String>[];
    final usedNames = _allUsers.map((u) => '${u['name'] ?? ''}').toSet();

    if (_isCustomNumber) {
      final base = _customNumberCtrl.text.trim();
      if (base.isEmpty || base.length != 7 || int.tryParse(base) == null) {
        setState(() => _msg =
            _t('الرقم لازم يكون 7 أرقام', 'Number must be 7 digits'));
        return;
      }
      final baseInt = int.parse(base);
      if (baseInt + _count - 1 > 9999999) {
        setState(() => _msg =
            _t('الأرقام تجاوزت الحد (9999999)', 'Numbers exceed max (9999999)'));
        return;
      }
      for (int i = 0; i < _count; i++) {
        final num = baseInt + i;
        final name = '$num';
        if (usedNames.contains(name)) {
          setState(() => _msg =
              _t('الرقم $name موجود بالفعل', 'Number $name already exists'));
          return;
        }
        names.add(name);
      }
    } else {
      final rnd = Random();
      for (int i = 0; i < _count; i++) {
        String name;
        int attempts = 0;
        do {
          name = '${1000000 + rnd.nextInt(9000000)}';
          attempts++;
        } while (usedNames.contains(name) && attempts < 100);
        names.add(name);
        usedNames.add(name);
      }
    }

    setState(() {
      _busy = true;
      _msg = '';
      _created = [];
    });
    try {
      String profileToUse = effProfile;
      try {
        final profilesRes = await MikrotikService().run(
          _hostCtrl.text.trim(),
          _userCtrl.text.trim(),
          _passCtrl.text,
          '/ip/hotspot/user/profile/print',
        );
        final availableNames = profilesRes
            .map((p) => '${p['name'] ?? ''}')
            .where((n) => n.isNotEmpty)
            .toSet();
        if (availableNames.isNotEmpty &&
            !availableNames.contains(effProfile)) {
          profileToUse = availableNames.first;
        }
      } catch (_) {}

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

      final totalRevenue = double.parse(effPrice) * _count;
      final totalCost = costPerCard * _count;
      final sellErr = await DbService.sellNetCard(
        totalRevenue,
        cost: totalCost,
      );
      if (sellErr != null) throw Exception(sellErr);

      setState(() {
        _created = names;
        _msg =
            '${_t('تم إنشاء', 'Created')} $_count ${_t('كارت بنجاح', 'cards')}';
        _lastPrice = effPrice;
        _lastQuota = effQuota;
        _lastDays = effDays.toString();
      });
      _playCardSound();
      _fetchData();
    } catch (_) {
      setState(() => _msg =
          _t('تعذر إنشاء الكارت، تأكد من اتصال الراوتر', 'Failed to create card'));
    }
    setState(() => _busy = false);
  }

  Future<void> _print() async {
    if (_created.isEmpty) {
      setState(() => _msg = _t('أنشئ كارت أولاً', 'Create a card first'));
      return;
    }
    for (final num in _created) {
      await PrinterService.printNetCard(
          num, _lastPrice, _lastQuota, '$_lastDays ${_t('يوم', 'days')}');
    }
    setState(() => _msg = _t('تمت الطباعة', 'Printed'));
  }

  Future<void> _printSingleCard(Map<String, dynamic> u) async {
    await PrinterService.printNetCard(
      '${u['name'] ?? ''}',
      _priceForCard(u),
      _quotaForCard(u),
      '${_daysForCard(u)} ${_t('يوم', 'days')}',
    );
    _snack(_t('تمت الطباعة', 'Printed'));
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
        if (line.length >= 4 &&
            int.tryParse(line.substring(0, 3)) != null &&
            line[3] == ' ') {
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
    _sock = await Socket.connect(host, 21,
        timeout: const Duration(seconds: 5));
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
    final m =
        RegExp(r'\((\d+),(\d+),(\d+),(\d+),(\d+),(\d+)\)').firstMatch(pasv);
    if (m == null) throw Exception('PASV failed');
    final ip = '${m.group(1)}.${m.group(2)}.${m.group(3)}.${m.group(4)}';
    final port = int.parse(m.group(5)!) * 256 + int.parse(m.group(6)!);
    final data =
        await Socket.connect(ip, port, timeout: const Duration(seconds: 5));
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
