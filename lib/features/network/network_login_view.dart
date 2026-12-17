import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/language_service.dart';

class NetworkLoginView extends StatelessWidget {
  final TextEditingController hostCtrl;
  final TextEditingController userCtrl;
  final TextEditingController passCtrl;
  final bool isLoading;
  final String connectionMsg;
  final VoidCallback onLogin;
  final VoidCallback onSave;

  const NetworkLoginView({
    super.key,
    required this.hostCtrl,
    required this.userCtrl,
    required this.passCtrl,
    required this.isLoading,
    required this.connectionMsg,
    required this.onLogin,
    required this.onSave,
  });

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

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.18), shape: BoxShape.circle, border: Border.all(color: AppColors.primary.withOpacity(0.4))),
            child: const Icon(Icons.router, size: 64, color: AppColors.primaryDark),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: AppColors.cardMint2, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.primary.withOpacity(0.25))),
            child: Column(children: [
              TextField(controller: hostCtrl, decoration: _field('Server IP', icon: Icons.language)),
              const SizedBox(height: 16),
              TextField(controller: userCtrl, decoration: _field(LanguageService.tr('اسم المستخدم', 'Username'), icon: Icons.person)),
              const SizedBox(height: 16),
              TextField(controller: passCtrl, obscureText: true, decoration: _field(LanguageService.tr('كلمة السر', 'Password'), icon: Icons.lock)),
            ]),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity, height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              onPressed: isLoading ? null : onLogin,
              child: isLoading ? const CircularProgressIndicator(color: Colors.white) : Text(LanguageService.tr('دخول / CONNECT', 'CONNECT'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity, height: 48,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.primaryDark), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              onPressed: onSave,
              icon: const Icon(Icons.save, color: AppColors.primaryDark),
              label: Text(LanguageService.tr('حفظ البيانات', 'Save Credentials'), style: const TextStyle(color: AppColors.textDark, fontSize: 15, fontWeight: FontWeight.bold)),
            ),
          ),
          if (connectionMsg.isNotEmpty) Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(connectionMsg, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
