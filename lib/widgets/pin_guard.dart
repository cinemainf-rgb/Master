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
            backgroundColor: ThemeService.card(context),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                const Icon(Icons.lock, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(LanguageService.tr('تأكيد الرقم السري', 'Verify PIN'), style: const TextStyle(color: AppColors.primary, fontSize: 18)),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(LanguageService.tr('ادخل الرقم السري لتأكيد العملية', 'Enter PIN to confirm'), style: TextStyle(color: ThemeService.textLight(context), fontSize: 13)),
                const SizedBox(height: 12),
                TextField(
                  controller: pinCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  obscureText: true,
                  autofocus: true,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: LanguageService.tr('الرقم السري', 'PIN'),
                    errorText: error ? LanguageService.tr('الرقم غلط', 'Wrong PIN') : null,
                    counterText: '',
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: Text(LanguageService.tr('إلغاء', 'Cancel'), style: const TextStyle(color: Colors.grey))),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                onPressed: () async {
                  final ok = await DbService.verifyPin(pinCtrl.text.trim());
                  if (ok) {
                    if (c.mounted) Navigator.pop(c, true);
                  } else {
                    setSt(() => error = true);
                    HapticFeedback.vibrate();
                  }
                },
                child: Text(LanguageService.tr('تأكيد', 'Confirm'), style: const TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
      ),
    );

    return result ?? false;
  }
}
