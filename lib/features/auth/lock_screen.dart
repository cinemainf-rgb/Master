import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
// import '../dashboard/dashboard_screen.dart'; // هنفعله في الخطوة الجاية

class LockScreen extends StatefulWidget {
  const LockScreen({super.key});
  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String _pin = "";
  bool _isError = false;
  final LocalAuthentication _auth = LocalAuthentication();

  Future<void> _authenticateBiometrics() async {
    try {
      final bool canAuthenticate = await _auth.canCheckBiometrics || await _auth.isDeviceSupported();
      if (!canAuthenticate) return;

      final bool didAuthenticate = await _auth.authenticate(
        localizedReason: 'افتح التطبيق باستخدام البصمة',
        options: const AuthenticationOptions(stickyAuth: true, biometricOnly: true),
      );

      if (didAuthenticate) _goHome();
    } catch (e) {
      debugPrint("Auth Error: $e");
    }
  }

  void _onKeyPress(String val) {
    if (_pin.length < 4) {
      setState(() {
        _pin += val;
        _isError = false;
      });
    }
    
    if (_pin.length == 4) {
      // الباسورد الافتراضي 1234 (هنعمله شاشة تغيير بعدين)
      if (_pin == "1234") {
        HapticFeedback.heavyImpact();
        _goHome();
      } else {
        HapticFeedback.vibrate();
        setState(() {
          _pin = "";
          _isError = true;
        });
      }
    }
  }

  void _goHome() async {
    await DbService.setAppLocked(false);
    if (mounted) {
      // Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const DashboardScreen()));
      // مؤقتاً لحد ما نعمل الداشبورد:
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم فتح القفل بنجاح! جاهزين للداشبورد.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(),
            const Icon(Icons.lock_person, size: 80, color: AppColors.primary),
            const SizedBox(height: 20),
            const Text('FAZLAKA', style: TextStyle(color: AppColors.primary, fontSize: 32, fontWeight: FontWeight.bold, letterSpacing: 4)),
            const SizedBox(height: 10),
            Text(_isError ? 'الرقم السري غير صحيح' : 'أدخل الرقم السري', style: TextStyle(color: _isError ? AppColors.error : AppColors.textLight, fontSize: 16)),
            const SizedBox(height: 40),
            
            // دوائر الباسورد
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (index) {
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  width: 20, height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: index < _pin.length ? AppColors.primary : Colors.transparent,
                    border: Border.all(color: _isError ? AppColors.error : AppColors.primary, width: 2),
                  ),
                );
              }),
            ),
            const Spacer(),
            
            // الكيبورد
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Column(
                children: [
                  for (var row in [['1', '2', '3'], ['4', '5', '6'], ['7', '8', '9'], ['C', '0', '<']])
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: row.map((btn) {
                        return Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: InkWell(
                            onTap: () {
                              if (btn == 'C') setState(() => _pin = "");
                              else if (btn == '<') {
                                if (_pin.isNotEmpty) setState(() => _pin = _pin.substring(0, _pin.length - 1));
                              } else {
                                _onKeyPress(btn);
                              }
                            },
                            borderRadius: BorderRadius.circular(50),
                            child: Container(
                              width: 70, height: 70,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, spreadRadius: 1)],
                              ),
                              child: Center(
                                child: btn == '<' 
                                    ? const Icon(Icons.backspace_outlined, color: AppColors.primary)
                                    : Text(btn, style: const TextStyle(color: AppColors.primary, fontSize: 24, fontWeight: FontWeight.bold)),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
            
            IconButton(
              icon: const Icon(Icons.fingerprint, size: 60, color: AppColors.gold),
              onPressed: _authenticateBiometrics,
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
