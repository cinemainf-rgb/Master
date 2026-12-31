import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/constants/app_colors.dart';
import '../core/services/db_service.dart';
import '../core/services/language_service.dart';
import '../core/services/theme_service.dart';

class PinGuard {
  static Future<bool> verify(BuildContext context) async {
    final pinCtrl = TextEditingController();
    bool error = false;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (c) => StatefulBuilder(
        builder: (context, setSt) {
          return AlertDialog(
            backgroundColor: ThemeService.surface(context),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.14),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.lock_rounded,
                      color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    LanguageService.tr('تأكيد الرقم السري', 'Verify PIN'),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  LanguageService.tr(
                    'ادخل الرقم السري لتأكيد العملية',
                    'Enter PIN to confirm',
                  ),
                  style: TextStyle(
                    color: ThemeService.textMuted(context),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: pinCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  obscureText: true,
                  autofocus: true,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 24,
                    letterSpacing: 12,
                    fontWeight: FontWeight.w900,
                  ),
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: LanguageService.tr('الرقم السري', 'PIN'),
                    errorText:
                        error ? LanguageService.tr('الرقم غلط', 'Wrong PIN') : null,
                    counterText: '',
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(LanguageService.tr('إلغاء', 'Cancel')),
              ),
              ElevatedButton(
                onPressed: () async {
                  final ok = await DbService.verifyPin(pinCtrl.text.trim());
                  if (ok) {
                    if (c.mounted) Navigator.pop(c, true);
                  } else {
                    setSt(() => error = true);
                    HapticFeedback.vibrate();
                  }
                },
                child: Text(LanguageService.tr('تأكيد', 'Confirm')),
              ),
            ],
          );
        },
      ),
    );

    return result ?? false;
  }
}
