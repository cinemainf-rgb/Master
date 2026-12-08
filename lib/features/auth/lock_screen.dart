import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'dart:async';
import 'dart:math'; // عشان نستخدمها في الاهتزاز

// تأكد إن الـ Imports دي موجودة عندك في المسار الصح
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../main_nav/main_nav_screen.dart';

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
  late AnimationController _pulseController; // أنيميشن البصمة
  late Timer _timer;
  String _time = "";

  @override
  void initState() {
    super.initState();
    // أنيميشن الاهتزاز
    _shakeController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    
    // أنيميشن نبض البصمة
    _pulseController = AnimationController(
        vsync: this, duration: const Duration(seconds: 1))
      ..repeat(reverse: true);

    // تحديث الساعة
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
    _pulseController.dispose(); // التخلص من الأنيميشن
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
        _shakeController.forward(from: 0); // تشغيل الاهتزاز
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
    // تحديد حجم الأزرار بناءً على عرض الشاشة عشان مفيش Overflow
    final double screenWidth = MediaQuery.of(context).size.width;
    final double btnSize = screenWidth * 0.18; // حجم ديناميكي

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0F3D3A), Color(0xFF0A2A27)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 2),
              
              // الساعة
              Text(
                _time, 
                style: const TextStyle(
                  color: Colors.white, 
                  fontSize: 64, 
                  fontWeight: FontWeight.w200, 
                  letterSpacing: 2
                )
              ),
              const SizedBox(height: 20),

              // اللوجو الفخم (معدل عشان ميقصش اللوجو المربع)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(30), // حواف دائرية بدل الدايرة
                  border: Border.all(color: Colors.white.withOpacity(0.1), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.gold.withOpacity(0.15), 
                      blurRadius: 30, 
                      spreadRadius: 10
                    )
                  ],
                ),
                child: Image.asset(
                  'assets/images/logo.png',
                  width: 80, // تصغير اللوجو شوية عشان يتناسب مع المربع
                  height: 80,
                  fit: BoxFit.contain,
                ),
              ),

              const SizedBox(height: 40),

              Text(
                _isError ? 'الرقم السري غير صحيح' : 'أدخل الرقم السري', 
                style: TextStyle(
                  color: _isError ? Colors.redAccent : Colors.white70, 
                  fontSize: 16,
                  fontWeight: _isError ? FontWeight.bold : FontWeight.normal
                )
              ),
              const SizedBox(height: 30),
              
              // دوائر الباسورد مع اهتزاز (استخدمت sin عشان اهتزاز أنعم)
              AnimatedBuilder(
                animation: _shakeController,
                builder: (context, child) {
                  final offset = sin(_shakeController.value * pi * 6) * 10;
                  return Transform.translate(
                    offset: Offset(_isError ? offset : 0, 0), 
                    child: child
                  );
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (index) {
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                      width: index < _pin.length ? 18 : 14, 
                      height: index < _pin.length ? 18 : 14,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isError ? Colors.redAccent : (index < _pin.length ? AppColors.gold : Colors.transparent),
                        border: Border.all(
                          color: _isError ? Colors.redAccent : (index < _pin.length ? AppColors.gold : Colors.white38), 
                          width: 2
                        ),
                      ),
                    );
                  }),
                ),
              ),
              
              const Spacer(flex: 3),
              
              // الكيبورد (تم تعديل الأزرار عشان تبان شيك)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    for (var row in [['1', '2', '3'], ['4', '5', '6'], ['7', '8', '9'], ['C', '0', '<']])
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: row.map((btn) {
                          
                          // تمييز أزرار المسح والحذف
                          final isAction = btn == 'C' || btn == '<';

                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            child: InkWell(
                              onTap: () {
                                HapticFeedback.lightImpact(); // لمسة خفيفة مع كل ضغطة
                                if (btn == 'C') {
                                  setState(() => _pin = "");
                                } else if (btn == '<') {
                                  if (_pin.isNotEmpty) setState(() => _pin = _pin.substring(0, _pin.length - 1));
                                } else {
                                  _onKeyPress(btn);
                                }
                              },
                              borderRadius: BorderRadius.circular(btnSize),
                              child: Container(
                                width: btnSize, 
                                height: btnSize,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  // أزرار الأرقام ليها خلفية، أزرار المسح شفافة
                                  color: isAction ? Colors.transparent : Colors.white.withOpacity(0.08),
                                  border: isAction ? null : Border.all(color: Colors.white.withOpacity(0.1)),
                                ),
                                child: Center(
                                  child: btn == '<' 
                                      ? const Icon(Icons.backspace_outlined, color: Colors.redAccent, size: 26)
                                      : btn == 'C'
                                        ? const Text('C', style: TextStyle(color: Colors.redAccent, fontSize: 26, fontWeight: FontWeight.bold))
                                        : Text(btn, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w400)),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                  ],
                ),
              ),
              
              const Spacer(),
              
              // زرار البصمة مع أنيميشن النبض
              ScaleTransition(
                scale: Tween(begin: 0.9, end: 1.1).animate(
                  CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
                ),
                child: IconButton(
                  icon: const Icon(Icons.fingerprint, size: 65, color: AppColors.goldLight),
                  onPressed: _authenticateBiometrics,
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
