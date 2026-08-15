import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:oneid/app/router/route_names.dart';
import 'package:oneid/app/theme/app_colors.dart';
import 'package:oneid/app/theme/app_spacing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:oneid/core/services/biometric_service.dart';
import 'package:oneid/core/utils/responsive_helper.dart';
import 'package:oneid/features/auth/presentation/providers/auth_provider.dart';

class PinLockPage extends ConsumerStatefulWidget {
  const PinLockPage({super.key});

  @override
  ConsumerState<PinLockPage> createState() => _PinLockPageState();
}

class _PinLockPageState extends ConsumerState<PinLockPage> {
  String _pin = '';
  String? _errorMessage;
  String? _savedPin;

  @override
  void initState() {
    super.initState();
    _loadSavedPin();
  }

  void _loadSavedPin() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _savedPin = prefs.getString('security_pin');
    });

    // Automatically trigger biometric unlock on launch if enabled
    final isBioEnabled = await BiometricService.instance.isBiometricLockEnabled();
    if (isBioEnabled) {
      final authenticated = await BiometricService.instance.authenticate();
      if (authenticated && mounted) {
        context.go(RouteNames.home);
      }
    }
  }

  void _onKeyPress(String val) {
    if (_pin.length < 4) {
      setState(() {
        _errorMessage = null;
        _pin += val;
      });
    }
    if (_pin.length == 4) {
      _verifyPin();
    }
  }

  void _onBackspace() {
    if (_pin.isNotEmpty) {
      setState(() {
        _errorMessage = null;
        _pin = _pin.substring(0, _pin.length - 1);
      });
    }
  }

  void _verifyPin() {
    if (_savedPin != null && _pin == _savedPin) {
      context.go(RouteNames.home);
    } else {
      setState(() {
        _errorMessage = "Incorrect PIN. Please try again.";
        _pin = '';
      });
    }
  }

  void _onForgotPin() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Reset Security PIN?"),
        content: const Text("To reset your security PIN, you will need to re-verify your device's active physical SIM card. Are you sure you want to proceed?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text("Reset & Re-verify"),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('security_pin');
      
      await ref.read(authProvider.notifier).logout();

      if (mounted) {
        context.go(RouteNames.login);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
          child: Column(
            children: [
              const Spacer(),
              // Profile Photo Avatar
              CircleAvatar(
                radius: 44,
                backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                child: const Icon(
                  Icons.person_rounded,
                  color: AppColors.primary,
                  size: 48,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Title
              Text(
                "Welcome Back",
                style: theme.textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  fontSize: 26,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                "Enter PIN to unlock your secure locker",
                style: TextStyle(
                  color: isDark ? Colors.white70 : AppColors.textSecondary,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),

              // Code Dots
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (index) {
                  final filled = index < _pin.length;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled
                          ? AppColors.primary
                          : (isDark ? Colors.white10 : Colors.black12),
                      border: Border.all(
                        color: filled ? AppColors.primary : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Error messages
              if (_errorMessage != null)
                Text(
                  _errorMessage!,
                  style: const TextStyle(
                    color: AppColors.error,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),

              const SizedBox(height: AppSpacing.md),

              // Forgot PIN Button
              GestureDetector(
                onTap: _onForgotPin,
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(
                    "Forgot PIN?",
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),

              const Spacer(flex: 2),

              // Custom Numpad Grid
              _buildKeypad(isDark),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKeypad(bool isDark) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildKeyButton("1", isDark),
            _buildKeyButton("2", isDark),
            _buildKeyButton("3", isDark),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildKeyButton("4", isDark),
            _buildKeyButton("5", isDark),
            _buildKeyButton("6", isDark),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildKeyButton("7", isDark),
            _buildKeyButton("8", isDark),
            _buildKeyButton("9", isDark),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildBiometricTriggerButton(isDark),
            _buildKeyButton("0", isDark),
            _buildBackspaceButton(isDark),
          ],
        ),
      ],
    );
  }

  Widget _buildKeyButton(String label, bool isDark) {
    final resp = ResponsiveHelper(context);
    final buttonSize = resp.scaleWidth(72, min: 54, max: 76);
    final buttonTextSize = resp.scaleText(26, min: 20, max: 30);

    return GestureDetector(
      onTap: () => _onKeyPress(label),
      child: Container(
        width: buttonSize,
        height: buttonSize,
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          shape: BoxShape.circle,
          border: Border.all(
            color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 4,
              offset: const Offset(0, 2),
            )
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: buttonTextSize,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildBackspaceButton(bool isDark) {
    final resp = ResponsiveHelper(context);
    final buttonSize = resp.scaleWidth(72, min: 54, max: 76);

    return GestureDetector(
      onTap: _onBackspace,
      child: Container(
        width: buttonSize,
        height: buttonSize,
        color: Colors.transparent,
        alignment: Alignment.center,
        child: Icon(
          Icons.backspace_outlined,
          color: isDark ? Colors.white70 : Colors.black87,
          size: resp.scaleWidth(26, min: 20, max: 28),
        ),
      ),
    );
  }

  Widget _buildBiometricTriggerButton(bool isDark) {
    return FutureBuilder<bool>(
      future: BiometricService.instance.isBiometricLockEnabled(),
      builder: (context, snapshot) {
        final isEnabled = snapshot.data == true;
        final resp = ResponsiveHelper(context);
        final buttonSize = resp.scaleWidth(72, min: 54, max: 76);

        if (!isEnabled) {
          return SizedBox(width: buttonSize, height: buttonSize);
        }

        return GestureDetector(
          onTap: () async {
            final authenticated = await BiometricService.instance.authenticate();
            if (!context.mounted) return;
            if (authenticated) {
              context.go(RouteNames.home);
            }
          },
          child: Container(
            width: buttonSize,
            height: buttonSize,
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
              ),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.fingerprint_rounded,
              color: AppColors.primary,
              size: resp.scaleWidth(32, min: 24, max: 34),
            ),
          ),
        );
      },
    );
  }
}
