import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';
import '../../../providers/settings_provider.dart';

/// Full-screen PIN/Biometric lock screen
class AppLockScreen extends StatefulWidget {
  final VoidCallback onUnlocked;
  const AppLockScreen({super.key, required this.onUnlocked});

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen>
    with SingleTickerProviderStateMixin {
  String _enteredPIN = '';
  bool _error = false;
  int _attempts = 0;
  late final AnimationController _shakeCtrl;
  late final Animation<double> _shakeAnim;

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _shakeAnim = Tween<double>(begin: 0, end: 12).animate(
      CurvedAnimation(parent: _shakeCtrl, curve: Curves.elasticIn),
    );
    // Try biometric on first load
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometric());
  }

  @override
  void dispose() {
    _shakeCtrl.dispose();
    super.dispose();
  }

  Future<void> _tryBiometric() async {
    if (kIsWeb) return;
    final settings = context.read<SettingsProvider>();
    if (!settings.biometricEnabled) return;

    final auth = LocalAuthentication();
    try {
      final canCheck = await auth.canCheckBiometrics;
      if (!canCheck) return;

      final didAuth = await auth.authenticate(
        localizedReason: 'استخدم بصمتك لفتح فلوسك',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );
      if (didAuth && mounted) {
        widget.onUnlocked();
      }
    } catch (_) {}
  }

  void _onKeyTap(String key) {
    HapticFeedback.lightImpact();
    if (key == 'delete') {
      if (_enteredPIN.isNotEmpty) {
        setState(() {
          _enteredPIN = _enteredPIN.substring(0, _enteredPIN.length - 1);
          _error = false;
        });
      }
      return;
    }
    if (key == 'bio') {
      _tryBiometric();
      return;
    }

    if (_enteredPIN.length >= 4) return;
    setState(() {
      _enteredPIN += key;
      _error = false;
    });

    if (_enteredPIN.length == 4) {
      _verifyPIN();
    }
  }

  void _verifyPIN() {
    final settings = context.read<SettingsProvider>();
    if (settings.verifyPIN(_enteredPIN)) {
      widget.onUnlocked();
    } else {
      _attempts++;
      setState(() {
        _error = true;
        _enteredPIN = '';
      });
      _shakeCtrl.forward(from: 0);
      HapticFeedback.heavyImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0F172A), Color(0xFF1E3A8A)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 2),
                // Lock icon
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.lock_rounded,
                      color: Colors.white, size: 40),
                ),
                const SizedBox(height: 20),
                const Text('فلوسك مقفل 🔒',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Text(
                  _error
                      ? 'رمز PIN خاطئ! ($_attempts محاولات)'
                      : 'أدخل رمز PIN',
                  style: TextStyle(
                    color: _error ? const Color(0xFFEF4444) : Colors.white60,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 32),

                // PIN dots
                AnimatedBuilder(
                  animation: _shakeAnim,
                  builder: (_, child) => Transform.translate(
                    offset: Offset(
                      _shakeCtrl.isAnimating
                          ? _shakeAnim.value *
                              ((_shakeCtrl.value * 10).toInt().isEven ? 1 : -1)
                          : 0,
                      0,
                    ),
                    child: child,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(4, (i) {
                      final filled = i < _enteredPIN.length;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 10),
                        width: filled ? 18 : 16,
                        height: filled ? 18 : 16,
                        decoration: BoxDecoration(
                          color: _error
                              ? const Color(0xFFEF4444)
                              : filled
                                  ? Colors.white
                                  : Colors.transparent,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _error
                                ? const Color(0xFFEF4444)
                                : Colors.white54,
                            width: 2,
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                const Spacer(),

                // Keypad
                _buildKeypad(settings),
                const SizedBox(height: 20),
                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKeypad(SettingsProvider settings) {
    const keys = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 48),
      child: Column(
        children: [
          ...keys.map((row) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: row
                      .map((k) => _KeypadButton(
                            label: k,
                            onTap: () => _onKeyTap(k),
                          ))
                      .toList(),
                ),
              )),
          // Last row: biometric, 0, delete
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _KeypadButton(
                icon: settings.biometricEnabled
                    ? Icons.fingerprint_rounded
                    : null,
                label: '',
                onTap:
                    settings.biometricEnabled ? () => _onKeyTap('bio') : null,
              ),
              _KeypadButton(
                label: '0',
                onTap: () => _onKeyTap('0'),
              ),
              _KeypadButton(
                icon: Icons.backspace_rounded,
                label: '',
                onTap: () => _onKeyTap('delete'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KeypadButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;

  const _KeypadButton({required this.label, this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    if (onTap == null && icon == null && label.isEmpty) {
      return const SizedBox(width: 72, height: 72);
    }
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white12),
        ),
        child: Center(
          child: icon != null
              ? Icon(icon, color: Colors.white70, size: 26)
              : Text(label,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }
}

/// PIN setup dialog/screen used from Settings
class PINSetupScreen extends StatefulWidget {
  final VoidCallback onComplete;
  const PINSetupScreen({super.key, required this.onComplete});

  @override
  State<PINSetupScreen> createState() => _PINSetupScreenState();
}

class _PINSetupScreenState extends State<PINSetupScreen> {
  String _pin1 = '';
  String _pin2 = '';
  bool _confirmStep = false;
  bool _mismatch = false;

  void _onKey(String key) {
    HapticFeedback.lightImpact();
    if (key == 'delete') {
      setState(() {
        if (_confirmStep) {
          if (_pin2.isNotEmpty) _pin2 = _pin2.substring(0, _pin2.length - 1);
        } else {
          if (_pin1.isNotEmpty) _pin1 = _pin1.substring(0, _pin1.length - 1);
        }
        _mismatch = false;
      });
      return;
    }

    setState(() {
      if (_confirmStep) {
        if (_pin2.length < 4) _pin2 += key;
        if (_pin2.length == 4) _verifyMatch();
      } else {
        if (_pin1.length < 4) _pin1 += key;
        if (_pin1.length == 4) {
          Future.delayed(const Duration(milliseconds: 300), () {
            if (mounted) setState(() => _confirmStep = true);
          });
        }
      }
    });
  }

  void _verifyMatch() {
    if (_pin1 == _pin2) {
      final settings = context.read<SettingsProvider>();
      settings.setAppLockPIN(_pin1);
      settings.setAppLockEnabled(true);
      widget.onComplete();
    } else {
      setState(() {
        _mismatch = true;
        _pin2 = '';
      });
      HapticFeedback.heavyImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentPIN = _confirmStep ? _pin2 : _pin1;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded,
                        color: Colors.white70, size: 26),
                  ),
                ),
                const SizedBox(height: 20),
                Icon(
                  _confirmStep
                      ? Icons.repeat_rounded
                      : Icons.lock_outline_rounded,
                  color: Colors.white,
                  size: 50,
                ),
                const SizedBox(height: 16),
                Text(
                  _confirmStep ? 'أعد إدخال الرمز' : 'أنشئ رمز PIN',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  _mismatch
                      ? 'الرمز غير متطابق! حاول مرة أخرى'
                      : _confirmStep
                          ? 'أدخل نفس الرمز للتأكيد'
                          : 'أدخل 4 أرقام',
                  style: TextStyle(
                    color: _mismatch ? const Color(0xFFFFB3B3) : Colors.white60,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 32),

                // PIN dots
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (i) {
                    final filled = i < currentPIN.length;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      width: filled ? 18 : 16,
                      height: filled ? 18 : 16,
                      decoration: BoxDecoration(
                        color: filled ? Colors.white : Colors.transparent,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white54, width: 2),
                      ),
                    );
                  }),
                ),
                const Spacer(),

                // Keypad
                _buildSetupKeypad(),
                const SizedBox(height: 20),
                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSetupKeypad() {
    const keys = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['', '0', 'delete'],
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 48),
      child: Column(
        children: keys
            .map((row) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: row.map((k) {
                      if (k.isEmpty) {
                        return const SizedBox(width: 72, height: 72);
                      }
                      return _KeypadButton(
                        label: k == 'delete' ? '' : k,
                        icon: k == 'delete' ? Icons.backspace_rounded : null,
                        onTap: () => _onKey(k),
                      );
                    }).toList(),
                  ),
                ))
            .toList(),
      ),
    );
  }
}
