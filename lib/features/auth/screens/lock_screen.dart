import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/threadly_logo.dart';
import '../providers/auth_provider.dart';

class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  final List<String> _enteredDigits = [];
  bool _shakeError = false;
  static const int _pinLength = 6;

  void _onDigitTap(String digit) {
    if (_enteredDigits.length >= _pinLength) return;
    setState(() => _enteredDigits.add(digit));
    if (_enteredDigits.length == _pinLength) {
      _submitPin();
    }
  }

  void _onBackspace() {
    if (_enteredDigits.isNotEmpty) {
      setState(() => _enteredDigits.removeLast());
    }
  }

  Future<void> _submitPin() async {
    final pin = _enteredDigits.join();
    final success =
        await ref.read(authProvider.notifier).unlockWithPin(pin);
    if (!mounted) return;
    if (!success) {
      setState(() {
        _enteredDigits.clear();
        _shakeError = true;
      });
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) setState(() => _shakeError = false);
      });
    }
    // On success, root router rebuilds automatically via authProvider state.
  }

  Future<void> _biometricUnlock() async {
    await ref.read(authProvider.notifier).unlockWithBiometrics();
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Sign out and return to the login screen?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Sign Out',
                  style: TextStyle(color: AppColors.danger))),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ref.read(authProvider.notifier).logout();
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(
            context, '/login', (route) => false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: AppColors.forestDark,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ThreadlyLogo(size: 56, color: Colors.white),
              const SizedBox(height: 16),
              const Text(
                'Unlock Threadly',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                authState.hasPinConfigured
                    ? 'Enter your PIN'
                    : 'Use biometrics to unlock',
                style: const TextStyle(
                  color: Color(0xBBFFFFFF),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 36),

              // PIN dots
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                transform: _shakeError
                    ? (Matrix4.identity()..translateByDouble(10.0, 0.0, 0.0, 1.0))
                    : Matrix4.identity(),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(_pinLength, (i) {
                    final filled = i < _enteredDigits.length;
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _shakeError
                            ? AppColors.danger
                            : filled
                                ? Colors.white
                                : Colors.white24,
                        border: Border.all(color: Colors.white38),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 40),

              // Numeric keypad
              SizedBox(
                width: 240,
                child: Column(
                  children: [
                    for (final row in [
                      ['1', '2', '3'],
                      ['4', '5', '6'],
                      ['7', '8', '9'],
                    ])
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: row.map((d) => _DigitButton(
                              digit: d,
                              onTap: () => _onDigitTap(d),
                            )).toList(),
                      ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Biometric button (or empty placeholder)
                        if (authState.biometricEnabled &&
                            authState.biometricSupported)
                          _IconKeyButton(
                            icon: Icons.fingerprint,
                            onTap: _biometricUnlock,
                          )
                        else
                          const SizedBox(width: 64),

                        _DigitButton(digit: '0', onTap: () => _onDigitTap('0')),

                        _IconKeyButton(
                          icon: Icons.backspace_outlined,
                          onTap: _onBackspace,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              TextButton(
                onPressed: _signOut,
                child: const Text(
                  'Sign out',
                  style: TextStyle(color: Color(0xAAFFFFFF), fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DigitButton extends StatelessWidget {
  const _DigitButton({required this.digit, required this.onTap});
  final String digit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.1),
          ),
          alignment: Alignment.center,
          child: Text(
            digit,
            style: const TextStyle(
                color: Colors.white, fontSize: 24, fontWeight: FontWeight.w500),
          ),
        ),
      ),
    );
  }
}

class _IconKeyButton extends StatelessWidget {
  const _IconKeyButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 64,
          height: 64,
          alignment: Alignment.center,
          child: Icon(icon, color: Colors.white70, size: 26),
        ),
      ),
    );
  }
}
