import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/mikrotik_service.dart';
import '../../core/services/language_service.dart';

class NetworkCardsTab extends StatefulWidget {
  final List<Map<String, dynamic>> allUsers;
  final Future<void> Function() onRefresh;
  final String host, user, pass;

  const NetworkCardsTab({super.key, required this.allUsers, required this.onRefresh, required this.host, required this.user, required this.pass});

  @override
  State<NetworkCardsTab> createState() => _NetworkCardsTabState();
}

class _NetworkCardsTabState extends State<NetworkCardsTab> {
  String _search = '';
  String _filter = 'all';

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

  int _parseUptime(String s) {
    if (s.isEmpty) return 0;
    int total = 0;
    for (final m in RegExp(r'(\d+)([dhms])').allMatches(s)) {
      final v = int.parse(m.group(1)!);
      if (m.group(2) == 'd') total += v * 86400;
      if (m.group(2) == 'h') total += v * 3600;
      if (m.group(2) == 'm') total += v * 60;
      if (m.group(2) == 's') total += v;
    }
    return total;
  }

  Map<String, dynamic> _cardRemaining(Map<String, dynamic> u) {
    final limitBytes = double.tryParse('${u['limit-bytes-total'] ?? 0}') ?? 0;
    final bytesOut = double.tryParse('${u['bytes-out'] ?? 0}') ?? 0;
    final bytesIn = double.tryParse('${u['bytes-in'] ?? 0}') ?? 0;
    final used = bytesIn + bytesOut;
    final remainingGB = limitBytes > 0 ? (limitBytes - used) / 1073741824 : 0.0;
    final limitUptime = _parseUptime('${u['limit-uptime'] ?? ''}');
    final uptime = _parseUptime('${u['uptime'] ?? ''}');
    final remainingDays = limitUptime > 0 ? ((limitUptime - uptime) / 86400).ceil() : 0;
    return {'remainingGB': remainingGB < 0 ? 0.0 : remainingGB, 'usedGB': used / 1073741824, 'remainingDays': remainingDays < 0 ? 0 : remainingDays};
  }

  String _priceForCard(Map<String, dynamic> u) {
    final p = '${u['profile'] ?? ''}';
    return (p == '20' || p == '50' || p == '100' || p == '200') ? p : '';
  }

  String _quotaForCard(Map<String, dynamic> u) {
    final limit = double.tryParse('${u['limit-bytes-total'] ?? 0}') ?? 0;
    return limit > 0 ? (limit / 1073741824).toStringAsFixed(0) : '';
  }

  int _daysForCard(Map<String, dynamic> u) {
    final up = _parseUptime('${u['limit-uptime'] ?? ''}');
    return up > 0 ? (up / 86400).ceil() : 0;
  }

  Future<void> _shareWhatsApp(Map<String, dynamic> u) async {
    final name = '${u['name'] ?? ''}';
    final price = _priceForCard(u);
    final quota = _quotaForCard(u);
    final days = _daysForCard(u);
    final msg = 'FAZLAKA WIFI\n'
        '${LanguageService.tr('رقم الكارت', 'Card Number')}: $name\n'
        '${LanguageService.tr('السعر', 'Price')}: $price\n'
        '${LanguageService.tr('الباقة', 'Quota')}: ${quota}GB\n'
        '${LanguageService.tr('الصلاحية', 'Validity')}: $days ${LanguageService.tr('يوم', 'days')}\n'
        '${LanguageService.tr('للتفعيل: افتح الواي فاي واكتب رقم الكارت فقط.', 'To activate: connect to WiFi and enter card number.')}';
    try {
      await Share.share(msg);
    } catch (_) {
      final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(msg)}');
      if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _deleteExpired() async {
    int deleted = 0;
    for (final u in widget.allUsers) {
      final isDisabled = (u['disabled'] ?? 'false') == 'true';
      final id = u['.id']?.toString() ?? '';
      if (isDisabled && id.isNotEmpty) {
        try {
          await MikrotikService().removeUser(widget.host, widget.user, widget.pass, id);
          deleted++;
        } catch (_) {}
      }
    }
    await widget.onRefresh();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${LanguageService.tr('تم حذف', 'Deleted')} $deleted ${LanguageService.tr('كارت منتهي ✅', 'expired cards ✅')}'), backgroundColor: AppColors.success));
  }

  void _showDetails(Map<String, dynamic> u) {
    final name = '${u['name'] ?? ''}';
    final r = _cardRemaining(u);
    showDialog(context: context, builder: (_) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text('${LanguageService.tr('كارت', 'Card')} $name', style: const TextStyle(color: AppColors.textDark)),
      content: Text(
        '${LanguageService.tr('فاضل', 'Remaining')}: ${(r['remainingGB'] as double).toStringAsFixed(2)} GB\n'
        '${LanguageService.tr('فاضل', 'Remaining')}: ${r['remainingDays']} ${LanguageService.tr('يوم', 'days')}\n'
        '${LanguageService.tr('استهلك', 'Used')}: ${(r['usedGB'] as double).toStringAsFixed(2)} GB',
        style: const TextStyle(color: AppColors.petrolSoft),
      ),
      actions: [
        TextButton(onPressed: () { Navigator.pop(context); _shareWhatsApp(u); }, child: Text(LanguageService.tr('واتساب', 'WhatsApp'))),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(LanguageService.tr('تمام', 'OK'))),
      ],
    ));
  }

  Widget _chip(String label, String value) {
    final active = _filter == value;
    return GestureDetector(
      onTap: () => setState(() => _filter = value),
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

  @override
  Widget build(BuildContext context) {
    final filtered = widget.allUsers.where((u) {
      final isDis = (u['disabled'] ?? 'false') == 'true';
      if (_filter == 'active' && isDis) return false;
      if (_filter == 'expired' && !isDis) return false;
      if (_search.isNotEmpty) {
        final n = '${u['name'] ?? ''}'.toLowerCase();
        return n.contains(_search.toLowerCase());
      }
      return true;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: TextField(
            decoration: _field(LanguageService.tr('ابحث برقم الكارت...', 'Search by card number...'), icon: Icons.search),
            onChanged: (v) => setState(() => _search = v),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              _chip(LanguageService.tr('الكل', 'All'), 'all'),
              const SizedBox(width: 6),
              _chip(LanguageService.tr('شغال', 'Active'), 'active'),
              const SizedBox(width: 6),
              _chip(LanguageService.tr('منتهي', 'Expired'), 'expired'),
              const Spacer(),
              TextButton.icon(
                onPressed: _deleteExpired,
                icon: const Icon(Icons.delete_sweep, size: 16, color: Colors.red),
                label: Text(LanguageService.tr('حذف المنتهي', 'Delete Expired'), style: const TextStyle(fontSize: 11, color: Colors.red)),
              ),
            ],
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
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      leading: CircleAvatar(
                        radius: 18,
                        backgroundColor: isDis ? Colors.red.withOpacity(0.15) : AppColors.primary.withOpacity(0.15),
                        child: Icon(Icons.card_membership, color: isDis ? Colors.red : AppColors.primaryDark, size: 18),
                      ),
                      title: Text(name, style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold, fontSize: 14)),
                      subtitle: Text(
                        '${isDis ? LanguageService.tr('منتهي', 'Expired') : LanguageService.tr('شغال', 'Active')}  •  ${LanguageService.tr('فاضل', 'Left')}: ${(r['remainingGB'] as double).toStringAsFixed(2)}GB  •  ${r['remainingDays']} ${LanguageService.tr('يوم', 'd')}',
                        style: TextStyle(color: isDis ? Colors.red : AppColors.primaryDark, fontSize: 11),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(icon: const Icon(Icons.share, color: AppColors.primaryDark, size: 20), onPressed: () => _shareWhatsApp(u)),
                          IconButton(icon: const Icon(Icons.info_outline, color: AppColors.primaryDark, size: 20), onPressed: () => _showDetails(u)),
                        ],
                      ),
                      onTap: () => _showDetails(u),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
