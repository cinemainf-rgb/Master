import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/theme_service.dart';
import '../../data/models/audit_log.dart';

class AuditLogScreen extends StatefulWidget {
  const AuditLogScreen({super.key});
  @override
  State<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends State<AuditLogScreen> {
  List<AuditLog> _logs = [];

  @override
  void initState() {
    super.initState();
    _logs = DbService.getAuditLogs();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeService.bg(context),
      appBar: AppBar(title: Text(LanguageService.tr('سجل التعديلات', 'Audit Log'), style: TextStyle(color: ThemeService.text(context)))),
      body: _logs.isEmpty
          ? Center(child: Text(LanguageService.tr('لا يوجد تعديلات مسجلة', 'No changes recorded'), style: TextStyle(color: ThemeService.textLight(context))))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _logs.length,
              itemBuilder: (c, i) {
                final log = _logs[i];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: ThemeService.card(context), borderRadius: BorderRadius.circular(12), border: Border.all(color: ThemeService.border(context))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(log.action, style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(log.details, style: TextStyle(color: ThemeService.text(context))),
                      const SizedBox(height: 8),
                      Text(log.date, style: TextStyle(color: ThemeService.textLight(context), fontSize: 12)),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
