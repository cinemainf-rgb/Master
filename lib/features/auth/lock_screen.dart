import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import '../../core/constants/app_colors.dart';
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
  String _pin = '';
  bool _isError = false;
  bool _isChecking = false;
  bool _canBiometric = true;
  bool _isAuthenticating = false;
  bool _isResettingPin = false;
  bool _isConfirmingPin = false;
  String _newPin = '';
  bool _isLoadingGoogle = false;

  int _failedAttempts = 0;
  DateTime? _lockoutUntil;
  Timer? _lockoutTimer;

  late final AnimationController _bgController;
  late final AnimationController _logoController;
  late final AnimationController _shakeController;
  late final Animation<double> _shakeAnim;
  final LocalAuthentication _auth = LocalAuthentication();

  bool get _isLockedOut =>
      _lockoutUntil != null && DateTime.now().isBefore(_lockoutUntil!);
  int get _remainingSeconds => _lockoutUntil == null
      ? 0
      : _lockoutUntil!.difference(DateTime.now()).inSeconds.clamp(0, 30);

  String _t(String ar, String en) =>
      LanguageService.isEnglish.value ? en : ar;

  @override
  void initState() {
    super.initState();
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _shakeAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 12.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 12.0, end: -12.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -12.0, end: 8.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 8.0, end: -4.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -4.0, end: 0.0), weight: 1),
    ]).animate(CurvedAnimation(parent: _shakeController, curve: Curves.easeOut));
    _initBiometric();
  }

  @override
  void dispose() {
    _lockoutTimer?.cancel();
    _bgController.dispose();
    _logoController.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  Future<void> _initBiometric() async {
    try {
      final can =
          await _auth.canCheckBiometrics || await _auth.isDeviceSupported();
      if (!mounted) return;
      setState(() => _canBiometric = can);
      if (can) {
        await Future.delayed(const Duration(milliseconds: 700));
        if (mounted && !_isLockedOut && !_isResettingPin) {
          _authenticateBiometrics();
        }
      }
    } catch (_) {
      if (mounted) setState(() => _canBiometric = false);
    }
  }

  Future<void> _authenticateBiometrics() async {
    if (_isLockedOut || !_canBiometric || _isAuthenticating) return;
    setState(() => _isAuthenticating = true);
    try {
      final ok = await _auth.authenticate(
        localizedReason: _t('افتح التطبيق ببصمتك', 'Unlock with your fingerprint'),
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
          useErrorDialogs: true,
        ),
      );
      if (ok) _goHome();
    } catch (e) {
      debugPrint('Auth error: $e');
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
      _showSnack(_t('محاولات كتير، استنى 30 ثانية', 'Too many attempts, wait 30s'),
          isError: true);
    }
    setState(() {
      _pin = '';
      _isError = true;
    });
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

  Future<void> _forgotPin() async {
    setState(() => _isLoadingGoogle = true);
    final ok = await GoogleDriveService.verifyGoogleAccount();
    if (!mounted) return;
    setState(() => _isLoadingGoogle = false);
    if (ok) {
      setState(() {
        _isResettingPin = true;
        _isConfirmingPin = false;
        _newPin = '';
        _pin = '';
        _isError = false;
      });
    } else {
      _showSnack(
        _t('تعذر التحقق من حساب جوجل', 'Google verification failed'),
        isError: true,
      );
    }
  }

  void _onKeyPress(String val) async {
    if (_isLoadingGoogle || _isLockedOut || _isChecking) return;

    if (_isResettingPin) {
      if (_pin.length < 4) {
        HapticFeedback.lightImpact();
        setState(() {
          _pin += val;
          _isError = false;
        });
      }
      if (_pin.length == 4) {
        if (!_isConfirmingPin) {
          setState(() {
            _newPin = _pin;
            _pin = '';
            _isConfirmingPin = true;
          });
        } else {
          if (_pin == _newPin) {
            await DbService.setAppPin(_pin);
            HapticFeedback.heavyImpact();
            if (!mounted) return;
            setState(() {
              _isResettingPin = false;
              _isConfirmingPin = false;
              _pin = '';
              _newPin = '';
            });
            _showSnack(
              _t('تم تغيير الرقم السري بنجاح', 'PIN changed successfully'),
              isError: false,
            );
          } else {
            _onWrongPin();
            _showSnack(
              _t('الأرقام مش متطابقة', 'PINs do not match'),
              isError: true,
            );
          }
        }
      }
      return;
    }

    if (_pin.length < 4) {
      HapticFeedback.lightImpact();
      setState(() {
        _pin += val;
        _isError = false;
      });
    }

    if (_pin.length == 4) {
      _isChecking = true;
      final ok = await DbService.verifyPin(_pin);
      _isChecking = false;
      if (!mounted) return;

      if (ok) {
        HapticFeedback.heavyImpact();
        _failedAttempts = 0;
        if (!DbService.isDefaultPinChanged() && _pin == '1234') {
          setState(() {
            _isResettingPin = true;
            _isConfirmingPin = false;
            _newPin = '';
            _pin = '';
            _isError = false;
          });
          _showSnack(
            _t('لازم تغيّر الرقم الافتراضي أول مرة',
                'Change the default PIN first'),
            isError: false,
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
    if (mounted) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 400),
          pageBuilder: (_, a, __) => FadeTransition(
            opacity: a,
            child: const MainNavScreen(),
          ),
        ),
      );
    }
  }

  void _showSnack(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String message;
    Color messageColor;
    if (_isLoadingGoogle) {
      message = _t('جارٍ التحقق...', 'Verifying...');
      messageColor = AppColors.gold;
    } else if (_isLockedOut) {
      message = _t('استنى $_remainingSeconds ثانية', 'Wait $_remainingSeconds sec');
      messageColor = AppColors.error;
    } else if (_isResettingPin) {
      message = _isConfirmingPin
          ? _t('أكّد الرقم الجديد', 'Confirm new PIN')
          : _t('اكتب رقم جديد', 'Enter new PIN');
      messageColor = AppColors.gold;
    } else if (_isError) {
      message = _t('رقم غلط', 'Wrong PIN');
      messageColor = AppColors.error;
    } else {
      message = _t('أدخل الرقم السري', 'Enter PIN');
      messageColor = AppColors.textMuted;
    }

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        children: [
          _buildAnimatedBackground(),
          SafeArea(
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(height: 8),
                              _buildLogo(),
                              const SizedBox(height: 12),
                              _buildBrand(),
                              const SizedBox(height: 4),
                              _buildTagline(),
                              const SizedBox(height: 18),
                              _buildMessage(message, messageColor),
                              const SizedBox(height: 14),
                              _buildPinDots(),
                              const SizedBox(height: 22),
                              _buildKeypad(),
                              const SizedBox(height: 14),
                              if (_canBiometric &&
                                  !_isResettingPin &&
                                  !_isLoadingGoogle)
                                _buildBiometricButton(),
                              if (!_isResettingPin && !_isLoadingGoogle)
                                _buildForgotPin(),
                              if (_isResettingPin) _buildCancelReset(),
                              const SizedBox(height: 10),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedBackground() {
    return AnimatedBuilder(
      animation: _bgController,
      builder: (context, _) {
        final t = _bgController.value * 2 * math.pi;
        final size = MediaQuery.of(context).size;
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF041316), Color(0xFF061A1F), Color(0xFF0A2530)],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                left: -100 + math.sin(t) * 40,
                top: -80 + math.cos(t * 0.7) * 30,
                child: Container(
                  width: 350,
                  height: 350,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.primary.withOpacity(0.25),
                        AppColors.primary.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                right: -120 + math.cos(t * 0.8) * 40,
                bottom: -60 + math.sin(t * 0.6) * 30,
                child: Container(
                  width: 400,
                  height: 400,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.gold.withOpacity(0.18),
                        AppColors.gold.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: size.width * 0.4 + math.sin(t * 0.5) * 30,
                top: size.height * 0.4 + math.cos(t * 0.9) * 30,
                child: Container(
                  width: 250,
                  height: 250,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFF14C8B8).withOpacity(0.12),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [_buildLanguagePill()],
      ),
    );
  }

  Widget _buildLanguagePill() {
    final isAr = !LanguageService.isEnglish.value;
    return InkWell(
      onTap: () async {
        await LanguageService.toggleLanguage();
        if (mounted) setState(() {});
      },
      borderRadius: BorderRadius.circular(30),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          color: Colors.white.withOpacity(0.06),
          border: Border.all(color: AppColors.gold.withOpacity(0.5), width: 1),
          boxShadow: [
            BoxShadow(
              color: AppColors.gold.withOpacity(0.15),
              blurRadius: 12,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.language_rounded, size: 15, color: AppColors.gold),
            const SizedBox(width: 6),
            Text(
              isAr ? 'EN' : 'عربي',
              style: const TextStyle(
                color: AppColors.gold,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return AnimatedBuilder(
      animation: _logoController,
      builder: (context, child) {
        final glow = 0.4 + _logoController.value * 0.6;
        return Container(
          width: 118,
          height: 118,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.35 * glow),
                blurRadius: 26 + glow * 18,
                spreadRadius: 3,
              ),
              BoxShadow(
                color: AppColors.gold.withOpacity(0.3 * glow),
                blurRadius: 42 + glow * 22,
                spreadRadius: 6,
              ),
            ],
          ),
          child: child,
        );
      },
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [AppColors.goldLight, AppColors.gold, AppColors.goldDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Container(
          decoration: const BoxDecoration(shape: BoxShape.circle),
          child: ClipOval(
            child: Container(
              color: AppColors.bg,
              child: Image.asset(
                'assets/images/logo_gold.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    const Icon(Icons.storefront, color: AppColors.gold, size: 58),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBrand() {
    return ShaderMask(
      shaderCallback: (bounds) => const LinearGradient(
        colors: [AppColors.goldLight, Colors.white, AppColors.gold],
        stops: [0.0, 0.5, 1.0],
      ).createShader(bounds),
      child: const Text(
        'Fazlaka',
        style: TextStyle(
          fontSize: 46,
          height: 1.0,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: 1.4,
        ),
      ),
    );
  }

  Widget _buildTagline() {
    return Text(
      _t('كل خدماتك في مكان واحد', 'Everything you need, in one place'),
      style: TextStyle(
        fontSize: 13,
        color: AppColors.goldLight.withOpacity(0.75),
        letterSpacing: 0.8,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _buildMessage(String message, Color color) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Text(
        message,
        style: TextStyle(
          color: color,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  Widget _buildPinDots() {
    return AnimatedBuilder(
      animation: _shakeAnim,
      builder: (context, child) => Transform.translate(
        offset: Offset(_isError ? _shakeAnim.value : 0, 0),
        child: child,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.04),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: AppColors.primary.withOpacity(0.25),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: _isError
                  ? AppColors.error.withOpacity(0.3)
                  : AppColors.primary.withOpacity(0.1),
              blurRadius: 18,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(4, (i) {
            final filled = i < _pin.length;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: const EdgeInsets.symmetric(horizontal: 9),
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: filled
                    ? const LinearGradient(
                        colors: [AppColors.goldLight, AppColors.gold],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                color: filled ? null : Colors.transparent,
                border: Border.all(
                  color:
                      _isError ? AppColors.error : AppColors.gold.withOpacity(0.5),
                  width: filled ? 0 : 1.5,
                ),
                boxShadow: filled
                    ? [
                        BoxShadow(
                          color: AppColors.gold.withOpacity(0.6),
                          blurRadius: 10,
                          spreadRadius: 1,
                        ),
                      ]
                    : null,
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildKeypad() {
    final rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['clear', '0', 'back'],
    ];

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          children: rows.map((row) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: row.map((key) => _buildKey(key)).toList(),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildKey(String key) {
    return _KeypadButton(
      label: key == 'clear' ? _t('مسح', 'CLR') : (key == 'back' ? '' : key),
      isBackspace: key == 'back',
      isSmallText: key == 'clear',
      onTap: () {
        if (key == 'clear') {
          setState(() {
            _pin = '';
            _isError = false;
          });
          HapticFeedback.selectionClick();
        } else if (key == 'back') {
          if (_pin.isNotEmpty) {
            setState(() => _pin = _pin.substring(0, _pin.length - 1));
            HapticFeedback.selectionClick();
          }
        } else {
          _onKeyPress(key);
        }
      },
    );
  }

  Widget _buildBiometricButton() {
    return AnimatedBuilder(
      animation: _logoController,
      builder: (context, child) {
        return Transform.scale(
          scale: 1.0 + _logoController.value * 0.04,
          child: child,
        );
      },
      child: InkWell(
        onTap: _authenticateBiometrics,
        borderRadius: BorderRadius.circular(50),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(50),
            gradient: LinearGradient(
              colors: [
                AppColors.primary.withOpacity(0.15),
                AppColors.primary.withOpacity(0.08),
              ],
            ),
            border: Border.all(
              color: AppColors.primary.withOpacity(0.5),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.3),
                blurRadius: 18,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.fingerprint_rounded,
                  color: AppColors.primary, size: 24),
              const SizedBox(width: 8),
              Text(
                _t('بصمة', 'Fingerprint'),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildForgotPin() {
    return TextButton(
      onPressed: _forgotPin,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.goldLight.withOpacity(0.7),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        _t('نسيت الرقم السري؟', 'Forgot PIN?'),
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.goldLight.withOpacity(0.7),
        ),
      ),
    );
  }

  Widget _buildCancelReset() {
    return TextButton(
      onPressed: () => setState(() {
        _isResettingPin = false;
        _isConfirmingPin = false;
        _pin = '';
        _newPin = '';
      }),
      style: TextButton.styleFrom(
        foregroundColor: AppColors.textMuted,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        _t('إلغاء', 'Cancel'),
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _KeypadButton extends StatefulWidget {
  final String label;
  final bool isBackspace;
  final bool isSmallText;
  final VoidCallback onTap;

  const _KeypadButton({
    required this.label,
    this.isBackspace = false,
    this.isSmallText = false,
    required this.onTap,
  });

  @override
  State<_KeypadButton> createState() => _KeypadButtonState();
}

class _KeypadButtonState extends State<_KeypadButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: _pressed
                  ? [
                      AppColors.primary.withOpacity(0.35),
                      AppColors.primary.withOpacity(0.15),
                    ]
                  : [
                      Colors.white.withOpacity(0.09),
                      Colors.white.withOpacity(0.03),
                    ],
            ),
            border: Border.all(
              color: AppColors.primary.withOpacity(_pressed ? 0.7 : 0.25),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(_pressed ? 0.5 : 0.15),
                blurRadius: _pressed ? 18 : 10,
                spreadRadius: _pressed ? 2 : 0,
              ),
            ],
          ),
          child: Center(
            child: widget.isBackspace
                ? Icon(
                    Icons.backspace_rounded,
                    color: _pressed ? AppColors.primary : AppColors.goldLight,
                    size: 22,
                  )
                : Text(
                    widget.label,
                    style: TextStyle(
                      color: _pressed ? AppColors.primary : AppColors.goldLight,
                      fontSize: widget.isSmallText ? 13 : 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
