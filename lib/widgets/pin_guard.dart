import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/constants/app_colors.dart';
import '../core/services/db_service.dart';

class PinGuard {
  /// يطلب الـ PIN ويتأكد منه. يرجع true لو صح، false لو ألغى أو غلط.
  static Future<bool> verify(BuildContext context) async {
    final pinCtrl = TextEditingController();
    bool error = false;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (c) => StatefulBuilder(
        builder: (context, setSt) {
          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Row(
              children: [
                Icon(Icons.lock, color: AppColors.primary),
                SizedBox(width: 8),
                Text('تأكيد الرقم السري', style: TextStyle(color: AppColors.primary, fontSize: 18)),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('ادخل الرقم السري لتأكيد العملية', style: TextStyle(color: AppColors.textLight, fontSize: 13)),
                const SizedBox(height: 12),
                TextField(
                  controller: pinCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  obscureText: true,
                  autofocus: true,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: 'الرقم السري',
                    errorText: error ? 'الرقم غلط' : null,
                    counterText: '',
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('إلغاء', style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                onPressed: () {
                  if (pinCtrl.text.trim() == DbService.getAppPin()) {
                    Navigator.pop(c, true);
                  } else {
                    setSt(() => error = true);
                    HapticFeedback.vibrate();
                  }
                },
                child: const Text('تأكيد', style: TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
      ),
    );

    return result ?? false;
  }
}
