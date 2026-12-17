import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/mikrotik_service.dart';
import '../../core/services/language_service.dart';

class NetworkActiveTab extends StatefulWidget {
  final List<Map<String, dynamic>> activeUsers;
  final List<Map<String, dynamic>> allUsers;
  final String host, user, pass;
  final Future<void> Function() onRefresh;

  const NetworkActiveTab({
    super.key,
    required this.activeUsers,
    required this.allUsers,
    required this.host,
    required this.user,
    required this.pass,
    required this.onRefresh,
  });

  @override
  State<NetworkActiveTab> createState() => _NetworkActiveTabState();
}

class _NetworkActiveTabState extends State<NetworkActiveTab> {
  String _search = '';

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

  @override
  Widget build(BuildContext context) {
    final filtered = widget.activeUsers.where((u) {
      if (_search.isEmpty) return true;
      final name = '${u['user'] ?? u['name'] ?? ''}'.toLowerCase();
      final ip = '${u['address'] ?? ''}'.toLowerCase();
      final q = _search.toLowerCase();
      return name.contains(q) || ip.contains(q);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: TextField(
            decoration: _field(LanguageService.tr('ابحث بالاسم أو IP...', 'Search by name or IP...'), icon: Icons.search),
            onChanged: (v) => setState(() => _search = v),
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
                    final match = widget.allUsers.where((x) => '${x['name']}' == name).toList();
                    final rem = match.isNotEmpty ? _cardRemaining(match.first) : {'remainingGB': 0.0, 'usedGB': 0.0};
                    final usedGB = rem['usedGB'] as double;
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      leading: const CircleAvatar(radius: 18, backgroundColor: Color(0xFFD0F5E9), child: Icon(Icons.wifi, color: AppColors.primaryDark, size: 18)),
                      title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark, fontSize: 14)),
                      subtitle: Text('IP: ${u['address']}  •  ${LanguageService.tr('استهلك', 'Used')}: ${usedGB.toStringAsFixed(2)}GB  •  ${LanguageService.tr('فاضل', 'Left')}: ${(rem['remainingGB'] as double).toStringAsFixed(2)}GB', style: const TextStyle(color: AppColors.petrolSoft, fontSize: 11)),
                      trailing: IconButton(
                        icon: const Icon(Icons.logout, color: Colors.red, size: 20),
                        onPressed: () async {
                          final id = u['.id']?.toString() ?? '';
                          if (id.isNotEmpty) {
                            await MikrotikService().kickUser(widget.host, widget.user, widget.pass, id);
                            widget.onRefresh();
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
}
