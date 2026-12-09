import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/google_drive_service.dart';
import '../../core/services/language_service.dart';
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
  
  // 🌟 متغيرات استعادة الرقم السري
  bool _isResettingPin = false;
  bool _isConfirmingPin = false;
  String _newPin = "";
  bool _isLoadingGoogle = false;

  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;
  late Timer _timer;
  String _time = "";

  @override
  void initState() {
    super.initState();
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

  // 🌟 دالة استعادة الرقم السري
  void _forgotPin() async {
    setState(() => _isLoadingGoogle = true);
    
    bool verified = await GoogleDriveService.verifyGoogleAccount();
    
    if (!mounted) return;
    setState(() => _isLoadingGoogle = false);

    if (verified) {
      setState(() {
        _isResettingPin = true;
        _isConfirmingPin = false;
        _newPin = "";
        _pin = "";
        _isError = false;
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر التحقق من حساب جوجل ❌'), backgroundColor: AppColors.error));
    }
  }

  Future<void> _authenticateBiometrics() async {
    try {
      final bool canAuthenticate = await _auth.canCheckBiometrics || await _auth.isDeviceSupported();
      if (!canAuthenticate) return;
      final bool didAuthenticate = await _auth.authenticate(
        localizedReason: LanguageService.isEnglish.value ? 'Unlock with fingerprint' : 'افتح التطبيق باستخدام البصمة',
        options: const AuthenticationOptions(stickyAuth: true, biometricOnly: true),
      );
      if (didAuthenticate) _goHome();
    } catch (e) { debugPrint("Auth Error: $e"); }
  }

  void _onKeyPress(String val) {
    if (_isLoadingGoogle) return;

    // لو إحنا في وضع استعادة الرقم
    if (_isResettingPin) {
      if (_pin.length < 4) {
        HapticFeedback.lightImpact();
        setState(() { _pin += val; _isError = false; });
      }
      
      if (_pin.length == 4) {
        if (!_isConfirmingPin) {
          setState(() {
            _newPin = _pin;
            _pin = "";
            _isConfirmingPin = true;
          });
        } else {
          if (_pin == _newPin) {
            DbService.setAppPin(_pin).then((_) {
              HapticFeedback.heavyImpact();
              setState(() {
                _isResettingPin = false;
                _isConfirmingPin = false;
                _pin = "";
                _newPin = "";
              });
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تغيير الرقم السري بنجاح ✅'), backgroundColor: AppColors.success));
            });
          } else {
            HapticFeedback.vibrate();
            _shakeController.forward(from: 0);
            setState(() { _pin = ""; _isError = true; });
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الأرقام مش زي بعض، حاول تاني ❌'), backgroundColor: AppColors.error));
          }
        }
      }
      return;
    }

    // الوضع العادي
    if (_pin.length < 4) {
      HapticFeedback.lightImpact();
      setState(() { _pin += val; _isError = false; });
    }
    if (_pin.length == 4) {
      if (_pin == DbService.getAppPin()) {
        HapticFeedback.heavyImpact();
        _goHome();
      } else {
        HapticFeedback.vibrate();
        _shakeController.forward(from: 0); 
        setState(() { _pin = ""; _isError = true; });
      }
    }
  }

  void _goHome() async {
    await DbService.setAppLocked(false);
    if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainNavScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: LanguageService.isEnglish,
      builder: (context, isEnglish, child) {
        String message = '';
        if (_isLoadingGoogle) {
          message = isEnglish ? 'Verifying Google Account...' : 'جاري التحقق من جوجل...';
        } else if (_isResettingPin) {
          message = _isConfirmingPin 
              ? (isEnglish ? 'Re-enter new PIN to confirm' : 'أعد إدخال الرقم السري الجديد للتأكيد')
              : (isEnglish ? 'Enter new PIN' : 'أدخل الرقم السري الجديد');
        } else if (_isError) {
          message = isEnglish ? 'Incorrect PIN' : 'الرقم السري غير صحيح';
        } else {
          message = isEnglish ? 'Enter PIN' : 'أدخل الرقم السري';
        }

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // زرار اللغة
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: Align(
                    alignment: Alignment.topRight,
                    child: TextButton(
                      onPressed: () => LanguageService.toggleLanguage(),
                      child: Text(isEnglish ? 'عربي' : 'EN', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                ),

                const Spacer(),
                
                Text(_time, style: const TextStyle(color: AppColors.primary, fontSize: 72, fontWeight: FontWeight.w200, letterSpacing: -2)),
                const SizedBox(height: 40),

                Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 20, spreadRadius: 2, offset: const Offset(0, 5))],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(100),
                    child: Image.asset('assets/images/logo.png', width: 90, height: 90, fit: BoxFit.cover),
                  ),
                ),

                Text(
                  message,
                  style: TextStyle(
                    color: _isError ? AppColors.error : (_isResettingPin ? AppColors.primary : AppColors.textLight), 
                    fontSize: 15, 
                    fontWeight: _isResettingPin ? FontWeight.bold : FontWeight.w500
                  )
                ),
                const SizedBox(height: 30),
                
                AnimatedBuilder(
                  animation: _shakeAnimation,
                  builder: (context, child) => Transform.translate(offset: Offset(_isError ? _shakeAnimation.value : 0, 0), child: child),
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
                                  } else { _onKeyPress(btn); }
                                },
                                borderRadius: BorderRadius.circular(50),
                                child: Container(
                                  width: 75, height: 75,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle, color: Colors.white,
                                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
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
                
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Column(
                    children: [
                      if (!_isResettingPin && !_isLoadingGoogle)
                        IconButton(icon: const Icon(Icons.fingerprint, size: 65, color: AppColors.primary), onPressed: _authenticateBiometrics),
                      
                      if (_isLoadingGoogle)
                        const CircularProgressIndicator(color: AppColors.primary),
                        
                      TextButton(
                        onPressed: _isResettingPin || _isLoadingGoogle ? null : _forgotPin,
                        child: Text(
                          _isResettingPin ? '' : (isEnglish ? 'Forgot PIN?' : 'نسيت الرقم السري؟'),
                          style: const TextStyle(color: AppColors.textLight, fontSize: 14, decoration: TextDecoration.underline),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
