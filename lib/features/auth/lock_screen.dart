import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:local_auth/local_auth.dart';
import '../../core/services/db_service.dart';
import '../dashboard/dashboard_screen.dart';

class LockScreen extends StatefulWidget {
  const LockScreen({super.key});
  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String _pin = "";
  bool _isError = false;
  final LocalAuthentication _auth = LocalAuthentication();

  // ألوان حروف FAZLAKA زي الصورة بالظبط
  final List<Color> _fazlakaColors = const [
    Color(0xFFF6A19B), // F
    Color(0xFFFBD26B), // A
    Color(0xFF7FC8C0), // Z
    Color(0xFF8B8ED6), // L
    Color(0xFFF5A07C), // A
    Color(0xFF7FB8E6), // K
    Color(0xFFF5A0B8), // A
  ];

  Future<void> _authenticateBiometrics() async {
    try {
      final bool can = await _auth.canCheckBiometrics || await _auth.isDeviceSupported();
      if (!can) return;
      final bool ok = await _auth.authenticate(
        localizedReason: DbService.tr('افتح بالبصمة', 'Unlock with fingerprint'),
        options: const AuthenticationOptions(stickyAuth: true, biometricOnly: true),
      );
      if (ok) _goHome();
    } catch (_) {}
  }

  void _onKeyPress(String val) {
    if (_pin.length < 4) setState(() { _pin += val; _isError = false; });
    if (_pin.length == 4) {
      if (_pin == DbService.getAppPin()) {
        HapticFeedback.heavyImpact();
        _goHome();
      } else {
        HapticFeedback.vibrate();
        setState(() { _pin = ""; _isError = true; });
      }
    }
  }

  void _goHome() async {
    await DbService.setAppLocked(false);
    if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const DashboardScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final time = DateFormat('HH:mm').format(now);
    final date = DateFormat('EEEE, MMMM d').format(now);

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8EC),
      body: SafeArea(
        child: Column(
          children: [
            // زرار اللغة صغير فوق
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Align(
                alignment: Alignment.topRight,
                child: TextButton.icon(
                  onPressed: () async => await DbService.setLang(DbService.isArabic ? 'en' : 'ar'),
                  icon: const Icon(Icons.language, size: 16, color: Color(0xFF8B8ED6)),
                  label: Text(DbService.isArabic ? 'English' : 'عربي', style: const TextStyle(color: Color(0xFF8B8ED6), fontWeight: FontWeight.bold)),
                ),
              ),
            ),
            // FAZLAKA ملون
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(7, (i) {
                return Text(
                  'FAZLAKA'[i],
                  style: TextStyle(fontSize: 58, fontWeight: FontWeight.w900, color: _fazlakaColors[i], height: 1),
                );
              }),
            ),
            const SizedBox(height: 8),
            // الساعة
            Text(time, style: const TextStyle(fontSize: 84, fontWeight: FontWeight.w900, color: Color(0xFF2B2B2B), height: 1)),
            const SizedBox(height: 6),
            Text(date, style: const TextStyle(fontSize: 18, color: Color(0xFF8A7F7F), fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            Text(_isError ? DbService.tr('الرقم السري غير صحيح', 'Wrong PIN') : DbService.tr('أدخل الرقم السري للفتح', 'Enter your PIN to unlock'),
              style: TextStyle(fontSize: 15, color: _isError ? Colors.red : const Color(0xFF7A5C4A))),
            const SizedBox(height: 16),
            // نقط الـ PIN
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (i) => Container(
                margin: const EdgeInsets.symmetric(horizontal: 10),
                width: 16, height: 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < _pin.length ? const Color(0xFFF6A19B) : Colors.transparent,
                  border: Border.all(color: const Color(0xFF8A7F7F)),
                ),
              )),
            ),
            const SizedBox(height: 20),
            // الكيبورد الملون
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  _buildRow(['1', '2', '3'], [const Color(0xFFFACBC3), const Color(0xFFFAD9C0), const Color(0xFFFAD9C0)]),
                  const SizedBox(height: 12),
                  _buildRow(['4', '5', '6'], [const Color(0xFFBFE8E2), const Color(0xFFBFE8E2), const Color(0xFFBFE8E2)]),
                  const SizedBox(height: 12),
                  _buildRow(['7', '8', '9'], [const Color(0xFFC5C3F0), const Color(0xFFC5C3F0), const Color(0xFFC5C3F0)]),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _buildSpecialBtn(const Color(0xFFFBE3A8), const Icon(Icons.fingerprint, size: 38, color: Color(0xFF2B2B2B)), _authenticateBiometrics)),
                      const SizedBox(width: 12),
                      Expanded(child: _buildNumBtn('0', const Color(0xFFFAD9C0))),
                      const SizedBox(width: 12),
                      Expanded(child: _buildSpecialBtn(const Color(0xFFF6A19B), const Icon(Icons.delete_outline, size: 36, color: Color(0xFF2B2B2B)), () {
                        if (_pin.isNotEmpty) setState(() => _pin = _pin.substring(0, _pin.length - 1));
                      })),
                    ],
                  ),
                ],
              ),
            ),
            const Spacer(),
            // Swipe to unlock
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: GestureDetector(
                onHorizontalDragEnd: (_) {
                  if (_pin.length == 4) _onKeyPress(''); // لو الـ PIN كامل يفتح
                  else _authenticateBiometrics();
                },
                child: Container(
                  height: 58,
                  decoration: BoxDecoration(color: const Color(0xFFF6A19B).withOpacity(0.4), borderRadius: BorderRadius.circular(30), border: Border.all(color: const Color(0xFFF6A19B).withOpacity(0.6))),
                  child: Row(
                    children: [
                      Container(
                        width: 48, height: 48,
                        margin: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                        child: const Icon(Icons.arrow_forward, color: Color(0xFF2B2B2B)),
                      ),
                      const Expanded(child: Center(child: Text('swipe to unlock', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Color(0xFF2B2B2B))))),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(List<String> nums, List<Color> colors) {
    return Row(
      children: [
        Expanded(child: _buildNumBtn(nums[0], colors[0])),
        const SizedBox(width: 12),
        Expanded(child: _buildNumBtn(nums[1], colors[1])),
        const SizedBox(width: 12),
        Expanded(child: _buildNumBtn(nums[2], colors[2])),
      ],
    );
  }

  Widget _buildNumBtn(String num, Color bg) {
    return InkWell(
      onTap: () => _onKeyPress(num),
      borderRadius: BorderRadius.circular(24),
      child: Container(
        height: 72,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(24), border: Border.all(color: bg.withOpacity(0.8), width: 1.5)),
        child: Center(child: Text(num, style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w900, color: Color(0xFF2B2B2B)))),
      ),
    );
  }

  Widget _buildSpecialBtn(Color bg, Widget child, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        height: 72,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(24), border: Border.all(color: bg.withOpacity(0.8), width: 1.5)),
        child: Center(child: child),
      ),
    );
  }
}
