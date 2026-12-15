import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import '../../core/services/db_service.dart';
import '../../core/services/google_drive_service.dart';
import '../../core/services/language_service.dart';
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
  bool _canBiometric = true;
  bool _isAuthenticating = false;

  bool _isResettingPin = false;
  bool _isConfirmingPin = false;
  String _newPin = "";
  bool _isLoadingGoogle = false;

  bool get _isArabic => !LanguageService.isEnglish.value;

  int _failedAttempts = 0;
  DateTime? _lockoutUntil;
  Timer? _lockoutTimer;

  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  late AnimationController _glowController;
  late Animation<double> _glowAnimation;

  late AnimationController _taglineController;
  late Animation<double> _taglineShine;
  late Animation<double> _taglineFade;

  static const Color navy = Color(0xFF0A1A38);
  static const Color gold = Color(0xFFD4AF37);
  static const Color goldLight = Color(0xFFFFF2B0);
  static const Color goldDark = Color(0xFF8A6D1B);

  bool get _isLockedOut => _lockoutUntil != null && DateTime.now().isBefore(_lockoutUntil!);
  int get _remainingLockSeconds => _lockoutUntil == null ? 0 : _lockoutUntil!.difference(DateTime.now()).inSeconds.clamp(0, 30);

  String _t(String ar, String en) => LanguageService.isEnglish.value ? en : ar;

  @override
  void initState() {
    super.initState();
    _initBiometric();
    _shakeController = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _shakeAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 10.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 10.0, end: -10.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -10.0, end: 6.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 6.0, end: 0.0), weight: 1),
    ]).animate(_shakeController);

    _glowController = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000))..repeat(reverse: true);
    _glowAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _glowController, curve: Curves.easeInOut));

    _taglineController = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800))..repeat();
    _taglineShine = Tween<double>(begin: -2.0, end: 2.0).animate(CurvedAnimation(parent: _taglineController, curve: Curves.easeInOut));
    _taglineFade = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _taglineController, curve: const Interval(0.0, 0.25, curve: Curves.easeOut)));
  }

  Future<void> _initBiometric() async {
    try {
      final can = await _auth.canCheckBiometrics || await _auth.isDeviceSupported();
      if (!mounted) return;
      setState(() => _canBiometric = can);
      if (can) {
        await Future.delayed(const Duration(milliseconds: 500));
        if (mounted && !_isLockedOut && !_isResettingPin) {
          _authenticateBiometrics();
        }
      }
    } catch (_) {
      if (mounted) setState(() => _canBiometric = false);
    }
  }

  @override
  void dispose() {
    _lockoutTimer?.cancel();
    _shakeController.dispose();
    _glowController.dispose();
    _taglineController.dispose();
    super.dispose();
  }

  void _startLockoutTimer() {
    _lockoutTimer?.cancel();
    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (!_isLockedOut) {
        _lockoutTimer?.cancel();
        setState(() => _lockoutUntil = null);
      } else {
        setState(() {});
      }
    });
  }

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
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_t('تعذر التحقق من حساب جوجل ❌', 'Google verification failed ❌')), backgroundColor: Colors.red));
    }
  }

  Future<void> _authenticateBiometrics() async {
    if (_isLockedOut || !_canBiometric || _isAuthenticating) return;
    setState(() => _isAuthenticating = true);
    try {
      final bool didAuthenticate = await _auth.authenticate(
        localizedReason: _t('فتح ببصمة الإصبع', 'Unlock with fingerprint'),
        options: const AuthenticationOptions(stickyAuth: true, biometricOnly: true),
      );
      if (didAuthenticate) _goHome();
    } catch (e) {
      debugPrint("Auth Error: $e");
    } finally {
      if (mounted) setState(() => _isAuthenticating = false);
    }
  }

  void _onWrongPin() {
    HapticFeedback.vibrate();
    _shakeController.forward(from: 0);
    _failedAttempts++;
    if (_failedAttempts >= 5) {
      _lockoutUntil = DateTime.now().add(const Duration(seconds: 30));
      _failedAttempts = 0;
      _startLockoutTimer();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_t('محاولات كتير غلط، استنى 30 ثانية', 'Too many attempts, wait 30 seconds')), backgroundColor: Colors.red));
    }
    setState(() { _pin = ""; _isError = true; });
  }

  void _onKeyPress(String val) {
    if (_isLoadingGoogle || _isLockedOut) return;
    if (_isResettingPin) {
      if (_pin.length < 4) {
        HapticFeedback.lightImpact();
        setState(() { _pin += val; _isError = false; });
      }
      if (_pin.length == 4) {
        if (!_isConfirmingPin) {
          setState(() { _newPin = _pin; _pin = ""; _isConfirmingPin = true; });
        } else {
          if (_pin == _newPin) {
            DbService.setAppPin(_pin).then((_) {
              HapticFeedback.heavyImpact();
              setState(() { _isResettingPin = false; _isConfirmingPin = false; _pin = ""; _newPin = ""; });
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_t('تم تغيير الرقم السري بنجاح ✅', 'PIN changed successfully ✅')), backgroundColor: Colors.green));
            });
          } else {
            _onWrongPin();
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_t('الأرقام مش زي بعض، حاول تاني ❌', 'PINs do not match, try again ❌')), backgroundColor: Colors.red));
          }
        }
      }
      return;
    }
    if (_pin.length < 4) {
      HapticFeedback.lightImpact();
      setState(() { _pin += val; _isError = false; });
    }
    if (_pin.length == 4) {
      if (_pin == DbService.getAppPin()) {
        HapticFeedback.heavyImpact();
        _failedAttempts = 0;
        if (!DbService.isDefaultPinChanged() && _pin == '1234') {
          setState(() {
            _isResettingPin = true;
            _isConfirmingPin = false;
            _newPin = "";
            _pin = "";
            _isError = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_t('لازم تغيّر الرقم السري الافتراضي أول مرة', 'Please change the default PIN first')),
              backgroundColor: Colors.orange,
            ),
          );
          return;
        }
        _goHome();
      } else {
        _onWrongPin();
      }
    }
  }

  void _goHome() async {
    await DbService.setAppLocked(false);
    if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainNavScreen()));
  }

  Widget _goldButton(String label, {bool isIcon = false, VoidCallback? onTap, double fontSize = 30}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(100),
      child: Container(
        width: 74,
        height: 74,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
            center: Alignment(-0.35, -0.45),
            radius: 1.15,
            colors: [
              Color(0xFFFFF2B0),
              Color(0xFFD4AF37),
              Color(0xFFA67C00),
              Color(0xFF8A6D1B),
            ],
            stops: [0.0, 0.45, 0.8, 1.0],
          ),
          border: Border.all(color: Color(0xFFFFF2B0), width: 2),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 12, offset: Offset(0, 6)),
            BoxShadow(color: gold.withOpacity(0.35), blurRadius: 14),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: goldDark.withOpacity(0.55), width: 1.2),
              ),
            ),
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: goldDark.withOpacity(0.3), width: 0.8),
              ),
            ),
            isIcon
                ? const Icon(Icons.backspace_outlined, color: navy, size: 24)
                : Text(
                    label,
                    style: TextStyle(
                      color: navy,
                      fontSize: fontSize,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _tagline() {
    final text = _t('كل خدماتك في مكان واحد', 'Everything you need, in one place');
    return AnimatedBuilder(
      animation: _taglineController,
      builder: (context, child) {
        return Opacity(
          opacity: _taglineFade.value,
          child: Transform.translate(
            offset: Offset(0, (1 - _taglineFade.value) * 8),
            child: ShaderMask(
              shaderCallback: (bounds) {
                return LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: const [Color(0xFFFFF2B0), Colors.white, Color(0xFFD4AF37), Color(0xFFFFF2B0)],
                  stops: [0.0, 0.45, 0.55, 1.0],
                  transform: GradientRotation(0.0),
                ).createShader(Rect.fromLTWH(bounds.left + _taglineShine.value * bounds.width, bounds.top, bounds.width * 2, bounds.height));
              },
              blendMode: BlendMode.srcATop,
              child: Text(
                text,
                style: TextStyle(color: goldLight.withOpacity(0.9), fontSize: 15, letterSpacing: 0.5, fontWeight: FontWeight.w500),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    String message = '';
    if (_isLoadingGoogle) {
      message = _t('جارٍ التحقق...', 'Verifying...');
    } else if (_isLockedOut) {
      message = _t('استنى $_remainingLockSeconds ثانية', 'Wait $_remainingLockSeconds sec');
    } else if (_isResettingPin) {
      message = _isConfirmingPin ? _t('أكّد الرقم الجديد', 'Confirm new PIN') : _t('اكتب رقم جديد', 'Enter new PIN');
    } else if (_isError) {
      message = _t('رقم غلط', 'Incorrect PIN');
    } else {
      message = _t('أدخل الرقم السري', 'Enter PIN');
    }

    return Scaffold(
      backgroundColor: navy,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0A1A38), Color(0xFF0E2448), Color(0xFF0A1A38)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SizedBox(width: 44),
                    InkWell(
                      onTap: () async {
                        await LanguageService.toggleLanguage();
                        if (mounted) setState(() {});
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: gold.withOpacity(0.6)),
                          color: navy.withOpacity(0.4),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.language, size: 16, color: goldLight),
                            const SizedBox(width: 6),
                            Text(_isArabic ? 'EN' : 'عربي', style: const TextStyle(color: goldLight, fontSize: 14, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedBuilder(
                          animation: _glowAnimation,
                          builder: (context, child) {
                            return Container(
                              width: 150,
                              height: 150,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: gold, width: 2),
                                boxShadow: [
                                  BoxShadow(
                                    color: gold.withOpacity(0.35 + _glowAnimation.value * 0.45),
                                    blurRadius: 18 + _glowAnimation.value * 22,
                                    spreadRadius: 1 + _glowAnimation.value * 4,
                                  ),
                                  BoxShadow(
                                    color: goldLight.withOpacity(0.15 + _glowAnimation.value * 0.25),
                                    blurRadius: 40 + _glowAnimation.value * 20,
                                    spreadRadius: 8,
                                  ),
                                ],
                              ),
                              child: child,
                            );
                          },
                          child: ClipOval(
                            child: Transform.scale(
                              scale: 1.65,
                              child: Image.asset('assets/images/logo_gold.png', width: 150, height: 150, fit: BoxFit.cover),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        AnimatedBuilder(
                          animation: _glowAnimation,
                          builder: (context, child) {
                            return Text(
                              'Fazlaka',
                              style: TextStyle(
                                color: goldLight,
                                fontSize: 56,
                                height: 0.9,
                                fontWeight: FontWeight.w600,
                                fontStyle: FontStyle.italic,
                                shadows: [
                                  Shadow(color: Color(0xFFD4AF37).withOpacity(0.6 + _glowAnimation.value * 0.4), blurRadius: 12 + _glowAnimation.value * 16),
                                ],
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 8),
                        _tagline(),
                        const SizedBox(height: 12),
                        Text(message, style: TextStyle(color: _isError || _isLockedOut ? Colors.redAccent : goldLight, fontSize: 19, letterSpacing: 1.2)),
                        const SizedBox(height: 14),
                        AnimatedBuilder(
                          animation: _shakeAnimation,
                          builder: (context, child) => Transform.translate(offset: Offset(_isError ? _shakeAnimation.value : 0, 0), child: child),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(4, (index) {
                              final filled = index < _pin.length;
                              return Container(
                                margin: const EdgeInsets.symmetric(horizontal: 8),
                                width: 13,
                                height: 13,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _isError ? Colors.redAccent : (filled ? gold : Colors.transparent),
                                  border: Border.all(color: _isError ? Colors.redAccent : gold, width: 0.8),
                                ),
                              );
                            }),
                          ),
                        ),
                        const SizedBox(height: 22),
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 34),
                            child: Column(
                              children: [
                                Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                                  _goldButton('1', onTap: () => _onKeyPress('1')),
                                  _goldButton('2', onTap: () => _onKeyPress('2')),
                                  _goldButton('3', onTap: () => _onKeyPress('3')),
                                ]),
                                const SizedBox(height: 10),
                                Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                                  _goldButton('4', onTap: () => _onKeyPress('4')),
                                  _goldButton('5', onTap: () => _onKeyPress('5')),
                                  _goldButton('6', onTap: () => _onKeyPress('6')),
                                ]),
                                const SizedBox(height: 10),
                                Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                                  _goldButton('7', onTap: () => _onKeyPress('7')),
                                  _goldButton('8', onTap: () => _onKeyPress('8')),
                                  _goldButton('9', onTap: () => _onKeyPress('9')),
                                ]),
                                const SizedBox(height: 10),
                                Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                                  _goldButton(_t('مسح', 'Clear'), onTap: () => setState(() => _pin = ""), fontSize: 16),
                                  _goldButton('0', onTap: () => _onKeyPress('0')),
                                  _goldButton('', isIcon: true, onTap: () { if (_pin.isNotEmpty) setState(() => _pin = _pin.substring(0, _pin.length - 1)); }),
                                ]),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        if (_canBiometric && !_isResettingPin && !_isLoadingGoogle)
                          AnimatedBuilder(
                            animation: _glowAnimation,
                            builder: (context, child) {
                              return Transform.scale(
                                scale: 1.0 + math.sin(_glowAnimation.value * math.pi) * 0.06,
                                child: child,
                              );
                            },
                            child: Column(
                              children: [
                                InkWell(
                                  onTap: _authenticateBiometrics,
                                  borderRadius: BorderRadius.circular(50),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(50),
                                      border: Border.all(color: gold.withOpacity(0.6)),
                                      color: navy.withOpacity(0.4),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.fingerprint, color: goldLight, size: 24),
                                        const SizedBox(width: 8),
                                        Text(_t('بصمة', 'Fingerprint'), style: const TextStyle(color: goldLight, fontSize: 14, fontWeight: FontWeight.bold)),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (!_isResettingPin && !_isLoadingGoogle)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: TextButton(
                              onPressed: _forgotPin,
                              child: Text(_t('نسيت الرقم السري؟', 'Forgot PIN?'), style: const TextStyle(color: goldLight, fontSize: 14)),
                            ),
                          ),
                        if (_isResettingPin)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: TextButton(
                              onPressed: () => setState(() { _isResettingPin = false; _isConfirmingPin = false; _pin = ""; _newPin = ""; }),
                              child: Text(_t('إلغاء', 'Cancel'), style: const TextStyle(color: goldLight, fontSize: 14)),
                            ),
                          ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
