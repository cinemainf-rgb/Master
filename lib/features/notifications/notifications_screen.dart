import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/theme_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  Widget build(BuildContext context) {
    final alerts = DbService.getAlerts();

    return Scaffold(
      backgroundColor: ThemeService.bg(context),
      appBar: AppBar(
        title: Text(
          LanguageService.tr('التنبيهات', 'Notifications'),
          style: TextStyle(color: ThemeService.text(context)),
        ),
      ),
      body: alerts.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle_outline, size: 64, color: AppColors.success.withOpacity(0.7)),
                  const SizedBox(height: 12),
                  Text(
                    LanguageService.tr('لا يوجد تنبيهات حالياً ✅', 'No notifications currently ✅'),
                    style: TextStyle(color: ThemeService.textLight(context), fontSize: 16),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: alerts.length,
              itemBuilder: (context, index) {
                final alert = alerts[index];
                bool isWarning = alert['type'] == 'product' || alert['type'] == 'machine';
                Color color = isWarning ? AppColors.error : AppColors.warning;
                final title = LanguageService.tr(alert['title'] ?? '', alert['titleEn'] ?? alert['title'] ?? '');
                final message = LanguageService.tr(alert['message'] ?? '', alert['messageEn'] ?? alert['message'] ?? '');

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: ThemeService.card(context),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: color.withOpacity(0.3)),
                    boxShadow: [BoxShadow(color: color.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: color.withOpacity(0.1),
                        child: Icon(isWarning ? Icons.warning_rounded : Icons.info_outline, color: color),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16)),
                            const SizedBox(height: 4),
                            Text(message, style: TextStyle(color: ThemeService.text(context), fontSize: 14)),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
