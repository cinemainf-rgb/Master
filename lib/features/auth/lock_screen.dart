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

  bool _isResettingPin = false;
  bool _isConfirmingPin = false;
  String _newPin = "";
  bool _isLoadingGoogle = false;

  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  static const Color navy = Color(0xFF0A1A38);
  static const Color gold = Color(0xFFD4AF37);
  static const Color goldLight = Color(0xFFFFF2B0);
  static const Color goldDark = Color(0xFF8A6D1B);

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
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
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
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر التحقق من حساب جوجل ❌'), backgroundColor: Colors.red));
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
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تغيير الرقم السري بنجاح ✅'), backgroundColor: Colors.green));
            });
          } else {
            HapticFeedback.vibrate();
            _shakeController.forward(from: 0);
            setState(() { _pin = ""; _isError = true; });
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الأرقام مش زي بعض، حاول تاني ❌'), backgroundColor: Colors.red));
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

  Widget _goldButton(String label, {bool isIcon = false, VoidCallback? onTap, double fontSize = 30}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(100),
      child: Container(
        width: 78,
        height: 78,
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
              width: 66,
              height: 66,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: goldDark.withOpacity(0.55), width: 1.2),
              ),
            ),
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: goldDark.withOpacity(0.3), width: 0.8),
              ),
            ),
            isIcon
                ? const Icon(Icons.backspace_outlined, color: Color(0xFFFFF2B0), size: 24)
                : Text(
                    label,
                    style: TextStyle(
                      color: goldLight,
                      fontSize: fontSize,
                      fontWeight: FontWeight.bold,
                      shadows: const [
                        Shadow(color: Color(0xFF8A6D1B), blurRadius: 2, offset: Offset(0, 2)),
                        Shadow(color: Color(0xFF6B5200), blurRadius: 5, offset: Offset(0, 1)),
                        Shadow(color: Colors.white, blurRadius: 1, offset: Offset(0, -1)),
                      ],
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: LanguageService.isEnglish,
      builder: (context, isEnglish, child) {
        String message = '';
        if (_isLoadingGoogle) {
          message = isEnglish ? 'Verifying...' : 'جاري التحقق...';
        } else if (_isResettingPin) {
          message = _isConfirmingPin
              ? (isEnglish ? 'Confirm new PIN' : 'أعد إدخال الرقم الجديد')
              : (isEnglish ? 'Enter new PIN' : 'أدخل الرقم الجديد');
        } else if (_isError) {
          message = isEnglish ? 'Incorrect PIN' : 'الرقم غير صحيح';
        } else {
          message = isEnglish ? 'Enter PIN' : 'أدخل الرقم السري';
        }

        return Scaffold(
          backgroundColor: navy,
          body: SafeArea(
            child: Container(
              width: double.infinity,
              height: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF0A1A38), Color(0xFF0E2448), Color(0xFF0A1A38)],
                ),
              ),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.topRight,
                    child: TextButton(
                      onPressed: () => LanguageService.toggleLanguage(),
                      child: Text(isEnglish ? 'عربي' : 'EN', style: const TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 14)),
                    ),
                  ),
                  Container(
                    width: 108,
                    height: 108,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: gold, width: 2),
                      boxShadow: [BoxShadow(color: gold.withOpacity(0.45), blurRadius: 22, spreadRadius: 1)],
                    ),
                    child: ClipOval(
                      child: Image.asset('assets/images/logo_gold.png', width: 108, height: 108, fit: BoxFit.cover),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Fazlaka',
                    style: TextStyle(
                      color: goldLight,
                      fontSize: 58,
                      height: 0.9,
                      fontWeight: FontWeight.w600,
                      fontStyle: FontStyle.italic,
                      shadows: [Shadow(color: Color(0xFFD4AF37), blurRadius: 18)],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(message, style: TextStyle(color: _isError ? Colors.redAccent : goldLight, fontSize: 19, letterSpacing: 1.2)),
                  const SizedBox(height: 14),
                  AnimatedBuilder(
                    animation: _shakeAnimation,
                    builder: (context, child) => Transform.translate(offset: Offset(_isError ? _shakeAnimation.value : 0, 0), child: child),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(4, (index) {
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          width: 11,
                          height: 11,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: index < _pin.length ? gold : gold.withOpacity(0.3),
                            border: Border.all(color: _isError ? Colors.redAccent : gold, width: 0.8),
                            boxShadow: index < _pin.length ? [const BoxShadow(color: gold, blurRadius: 8)] : null,
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 26),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 46),
                    child: Column(
                      children: [
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          _goldButton('1', onTap: () => _onKeyPress('1')),
                          _goldButton('2', onTap: () => _onKeyPress('2')),
                          _goldButton('3', onTap: () => _onKeyPress('3')),
                        ]),
                        const SizedBox(height: 16),
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          _goldButton('4', onTap: () => _onKeyPress('4')),
                          _goldButton('5', onTap: () => _onKeyPress('5')),
                          _goldButton('6', onTap: () => _onKeyPress('6')),
                        ]),
                        const SizedBox(height: 16),
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          _goldButton('7', onTap: () => _onKeyPress('7')),
                          _goldButton('8', onTap: () => _onKeyPress('8')),
                          _goldButton('9', onTap: () => _onKeyPress('9')),
                        ]),
                        const SizedBox(height: 16),
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          _goldButton('Clear', onTap: () => setState(() => _pin = ""), fontSize: 16),
                          _goldButton('0', onTap: () => _onKeyPress('0')),
                          _goldButton('', isIcon: true, onTap: () { if (_pin.isNotEmpty) setState(() => _pin = _pin.substring(0, _pin.length - 1)); }),
                        ]),
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (!_isResettingPin && !_isLoadingGoogle)
                    InkWell(
                      onTap: _authenticateBiometrics,
                      child: const Icon(Icons.fingerprint, size: 48, color: goldLight),
                    ),
                  if (_isLoadingGoogle) const CircularProgressIndicator(color: gold),
                  TextButton(
                    onPressed: _isResettingPin || _isLoadingGoogle ? null : _forgotPin,
                    child: Text(_isResettingPin ? '' : (isEnglish ? 'Forgot PIN?' : 'نسيت الرقم السري؟'), style: const TextStyle(color: Colors.white54, fontSize: 13, decoration: TextDecoration.underline)),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
