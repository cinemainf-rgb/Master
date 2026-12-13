import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import '../../core/services/db_service.dart';

class LockScreen extends StatefulWidget {
  final VoidCallback onUnlock;
  const LockScreen({super.key, required this.onUnlock});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  static const navy = Color(0xFF0A1A38);
  static const gold = Color(0xFFD4AF37);
  static const goldLight = Color(0xFFFFF2B0);
  static const goldDark = Color(0xFF8A6D1B);

  final _pin = <String>[];
  bool _wrong = false;
  bool _busy = false;

  Future<void> _tryUnlock(String pin) async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await DbService.instance.checkPin(pin);
    if (!mounted) return;
    if (ok) {
      HapticFeedback.lightImpact();
      widget.onUnlock();
    } else {
      HapticFeedback.heavyImpact();
      setState(() {
        _wrong = true;
        _pin.clear();
      });
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) setState(() => _wrong = false);
    }
    if (mounted) setState(() => _busy = false);
  }

  void _onKey(String v) {
    if (_pin.length >= 4) return;
    setState(() => _pin.add(v));
    if (_pin.length == 4) _tryUnlock(_pin.join());
  }

  void _onDelete() {
    if (_pin.isNotEmpty) setState(() => _pin.removeLast());
  }

  void _onClear() => setState(() => _pin.clear());

  Future<void> _fingerprint() async {
    try {
      final auth = LocalAuthentication();
      final canCheck = await auth.canCheckBiometrics;
      if (!canCheck) return;
      final ok = await auth.authenticate(
        localizedReason: 'افتح ببصمتك',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
      if (ok && mounted) widget.onUnlock();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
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
              const SizedBox(height: 18),
              Container(
                width: 108,
                height: 108,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: gold.withOpacity(0.45), blurRadius: 22, spreadRadius: 1),
                  ],
                  border: Border.all(color: gold, width: 2),
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/logo_gold.png',
                    width: 108,
                    height: 108,
                    fit: BoxFit.cover,
                  ),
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
              const Text(
                'Enter PIN',
                style: TextStyle(color: goldLight, fontSize: 19, letterSpacing: 1.2),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (i) {
                  final filled = i < _pin.length;
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled ? gold : gold.withOpacity(0.3),
                      border: Border.all(color: _wrong ? Colors.redAccent : gold, width: 0.8),
                      boxShadow: filled
                          ? [const BoxShadow(color: gold, blurRadius: 8)]
                          : null,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 26),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 46),
                child: Column(
                  children: [
                    _row(['1', '2', '3']),
                    const SizedBox(height: 16),
                    _row(['4', '5', '6']),
                    const SizedBox(height: 16),
                    _row(['7', '8', '9']),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _coinBtn('Clear', onTap: _onClear, fontSize: 16),
                        _coinBtn('0', onTap: () => _onKey('0')),
                        _coinBtn('⌫', onTap: _onDelete, fontSize: 24),
                      ],
                    ),
                  ],
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: _fingerprint,
                child: const Icon(Icons.fingerprint, color: goldLight, size: 48),
              ),
              const SizedBox(height: 22),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(List<String> nums) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: nums.map((n) => _coinBtn(n, onTap: () => _onKey(n))).toList(),
    );
  }

  Widget _coinBtn(String label, {required VoidCallback onTap, double fontSize = 30}) {
    return GestureDetector(
      onTap: onTap,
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
            Text(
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
}
