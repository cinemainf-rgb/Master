import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../data/models/audit_log.dart';

class AuditLogScreen extends StatefulWidget {
  const AuditLogScreen({super.key});
  @override
  State<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends State<AuditLogScreen> {
  List<AuditLog> _logs = [];

  @override
  void initState() { super.initState(); _logs = DbService.getAuditLogs(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(LanguageService.tr('سجل التعديلات', 'Audit Log'))),
      body: _logs.isEmpty
          ? Center(child: Text(LanguageService.tr('لا يوجد تعديلات مسجلة', 'No changes recorded'), style: const TextStyle(color: AppColors.textLight)))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _logs.length,
              itemBuilder: (c, i) {
                final log = _logs[i];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.black12)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(log.action, style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(log.details, style: const TextStyle(color: AppColors.primary)),
                    const SizedBox(height: 8),
                    Text(log.date, style: const TextStyle(color: AppColors.textLight, fontSize: 12)),
                  ]),
                );
              },
            ),
    );
  }
}
