import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../main_nav/main_nav_screen.dart';
import 'dart:async';

class LockScreen extends StatefulWidget {
  const LockScreen({super.key});
  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> with TickerProviderStateMixin {
  String _pin = "";
  bool _isError = false;
  final LocalAuthentication _auth = LocalAuthentication();
  
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;
  late Timer _timer;
  String _time = "";

  @override
  void initState() {
    super.initState();
    
    // 🌟 اهتزاز احترافي (3 حركات)
    _shakeController = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _shakeAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 10.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 10.0, end: -10.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -10.0, end: 6.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 6.0, end: 0.0), weight: 1),
    ]).animate(_shakeController);

    _updateTime();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _updateTime());
  }

  void _updateTime() {
    final now = DateTime.now();
    final hour = now.hour > 12 ? now.hour - 12 : (now.hour == 0 ? 12 : now.hour);
    final minute = now.minute.toString().padLeft(2, '0');
    setState(() => _time = "$hour:$minute");
  }

  @override
  void dispose() {
    _shakeController.dispose();
    _timer.cancel();
    super.dispose();
  }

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
      HapticFeedback.lightImpact();
      setState(() {
        _pin += val;
        _isError = false;
      });
    }
    
    if (_pin.length == 4) {
      if (_pin == DbService.getAppPin()) {
        HapticFeedback.heavyImpact();
        _goHome();
      } else {
        HapticFeedback.vibrate();
        _shakeController.forward(from: 0); 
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
      Navigator.pushReplacement(
        context, 
        MaterialPageRoute(builder: (_) => const MainNavScreen())
      );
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
            
            // 🌟 الساعة (خط رفيع وكبير)
            Text(
              _time, 
              style: const TextStyle(
                color: AppColors.primary, 
                fontSize: 72, 
                fontWeight: FontWeight.w200, // خط نحيف جداً للفخامة
                letterSpacing: -2,
              )
            ),
            const SizedBox(height: 40),

            // 🌟 اللوجو (بشكل احترافي)
            Container(
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08), // ظل ناعم جداً
                    blurRadius: 20,
                    spreadRadius: 2,
                    offset: const Offset(0, 5),
                  )
                ],
              ),
              // لو الصورة خلفيتها غامقة، الـ Container دي هتديها شكل كارت فخم
              child: ClipRRect(
                borderRadius: BorderRadius.circular(100),
                child: Image.asset(
                  'assets/images/logo.png',
                  width: 90,
                  height: 90,
                  fit: BoxFit.cover,
                ),
              ),
            ),

            Text(
              _isError ? 'الرقم السري غير صحيح' : 'أدخل الرقم السري', 
              style: TextStyle(
                color: _isError ? AppColors.error : AppColors.textLight, 
                fontSize: 15, 
                fontWeight: FontWeight.w500
              )
            ),
            const SizedBox(height: 30),
            
            // دوائر الباسورد مع الاهتزاز
            AnimatedBuilder(
              animation: _shakeAnimation,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(_isError ? _shakeAnimation.value : 0, 0), 
                  child: child
                );
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (index) {
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    width: index < _pin.length ? 16 : 12, 
                    height: index < _pin.length ? 16 : 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _isError ? AppColors.error : (index < _pin.length ? AppColors.primary : Colors.transparent),
                      border: Border.all(color: _isError ? AppColors.error : (index < _pin.length ? AppColors.primary : Colors.grey.shade400), width: 1.5),
                    ),
                  );
                }),
              ),
            ),
            const Spacer(),
            
            // 🌟 الكيبورد (أزرار بيضاء بظل خفيف)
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
                              width: 75, height: 75,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.05), // ظل ناعم
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  )
                                ],
                              ),
                              child: Center(
                                child: btn == '<' 
                                    ? const Icon(Icons.backspace_outlined, color: AppColors.primary)
                                    : Text(btn, style: const TextStyle(color: AppColors.primary, fontSize: 28, fontWeight: FontWeight.w500)),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
            
            // زرار البصمة
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: IconButton(
                icon: const Icon(Icons.fingerprint, size: 65, color: AppColors.primary),
                onPressed: _authenticateBiometrics,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
