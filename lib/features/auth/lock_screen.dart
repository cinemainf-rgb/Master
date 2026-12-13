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

  static const Color navy = Color(0xFF0A1628);
  static const Color gold = Color(0xFFD4AF37);
  static const Color goldLight = Color(0xFFF0D98C);
  static const Color goldDark = Color(0xFFB8912A);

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

  Widget _goldButton(String label, {bool isIcon = false, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(100),
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF5D67A), gold, goldDark],
          ),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.35), blurRadius: 10, offset: const Offset(0, 4))],
          border: Border.all(color: goldLight.withOpacity(0.8), width: 1.5),
        ),
        child: Center(
          child: isIcon
              ? const Icon(Icons.backspace_outlined, color: navy, size: 26)
              : Text(label, style: const TextStyle(color: navy, fontSize: 28, fontWeight: FontWeight.bold)),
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
              decoration: BoxDecoration(
                border: Border.all(color: gold.withOpacity(0.5), width: 1),
              ),
              margin: const EdgeInsets.all(10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Align(
                    alignment: Alignment.topRight,
                    child: TextButton(
                      onPressed: () => LanguageService.toggleLanguage(),
                      child: Text(isEnglish ? 'عربي' : 'EN', style: const TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 14)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: gold, width: 2),
                      boxShadow: [BoxShadow(color: gold.withOpacity(0.3), blurRadius: 20, spreadRadius: 2)],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(100),
                      child: Image.asset('assets/images/logo.png', width: 88, height: 88, fit: BoxFit.cover),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text('Fazlaka', style: TextStyle(color: gold, fontSize: 42, fontWeight: FontWeight.bold, letterSpacing: 1)),
                  const SizedBox(height: 4),
                  const Text('services shop', style: TextStyle(color: goldLight, fontSize: 14, letterSpacing: 6)),
                  const SizedBox(height: 22),
                  Text(message, style: TextStyle(color: _isError ? Colors.redAccent : goldLight, fontSize: 16, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 14),
                  AnimatedBuilder(
                    animation: _shakeAnimation,
                    builder: (context, child) => Transform.translate(offset: Offset(_isError ? _shakeAnimation.value : 0, 0), child: child),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(4, (index) {
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 9),
                          width: 13,
                          height: 13,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: index < _pin.length ? gold : Colors.transparent,
                            border: Border.all(color: gold, width: 1.5),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      children: [
                        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                          _goldButton('1', onTap: () => _onKeyPress('1')),
                          _goldButton('2', onTap: () => _onKeyPress('2')),
                          _goldButton('3', onTap: () => _onKeyPress('3')),
                        ]),
                        const SizedBox(height: 14),
                        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                          _goldButton('4', onTap: () => _onKeyPress('4')),
                          _goldButton('5', onTap: () => _onKeyPress('5')),
                          _goldButton('6', onTap: () => _onKeyPress('6')),
                        ]),
                        const SizedBox(height: 14),
                        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                          _goldButton('7', onTap: () => _onKeyPress('7')),
                          _goldButton('8', onTap: () => _onKeyPress('8')),
                          _goldButton('9', onTap: () => _onKeyPress('9')),
                        ]),
                        const SizedBox(height: 14),
                        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                          _goldButton('Clear', onTap: () => setState(() => _pin = "")),
                          _goldButton('0', onTap: () => _onKeyPress('0')),
                          _goldButton('', isIcon: true, onTap: () { if (_pin.isNotEmpty) setState(() => _pin = _pin.substring(0, _pin.length - 1)); }),
                        ]),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (!_isResettingPin && !_isLoadingGoogle)
                    InkWell(
                      onTap: _authenticateBiometrics,
                      child: Column(
                        children: const [
                          Icon(Icons.fingerprint, size: 52, color: gold),
                          SizedBox(height: 6),
                          Text('Touch with Fingerprint', style: TextStyle(color: goldLight, fontSize: 12)),
                        ],
                      ),
                    ),
                  if (_isLoadingGoogle) const CircularProgressIndicator(color: gold),
                  TextButton(
                    onPressed: _isResettingPin || _isLoadingGoogle ? null : _forgotPin,
                    child: Text(_isResettingPin ? '' : (isEnglish ? 'Forgot PIN?' : 'نسيت الرقم السري؟'), style: const TextStyle(color: Colors.white54, fontSize: 13, decoration: TextDecoration.underline)),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
