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
          style: TextStyle(
            color: ThemeService.text(context),
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: alerts.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: AppColors.success.withOpacity(0.14),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle_outline_rounded,
                      size: 52,
                      color: AppColors.success,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    LanguageService.tr(
                        'لا يوجد تنبيهات حالياً', 'No notifications currently'),
                    style: TextStyle(
                      color: ThemeService.textMuted(context),
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: alerts.length,
              itemBuilder: (context, index) {
                final alert = alerts[index];
                final isWarning =
                    alert['type'] == 'product' || alert['type'] == 'machine';
                final color = isWarning ? AppColors.error : AppColors.warning;
                final title = LanguageService.tr(
                  alert['title'] ?? '',
                  alert['titleEn'] ?? alert['title'] ?? '',
                );
                final message = LanguageService.tr(
                  alert['message'] ?? '',
                  alert['messageEn'] ?? alert['message'] ?? '',
                );

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: ThemeService.surface(context),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: color.withOpacity(0.35),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isWarning
                              ? Icons.warning_rounded
                              : Icons.info_outline_rounded,
                          color: color,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              message,
                              style: TextStyle(
                                color: ThemeService.text(context),
                                fontSize: 13,
                                height: 1.35,
                              ),
                            ),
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
