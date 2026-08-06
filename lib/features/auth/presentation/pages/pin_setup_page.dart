import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:oneid/app/router/route_names.dart';
import 'package:oneid/app/theme/app_colors.dart';
import 'package:oneid/app/theme/app_spacing.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PinSetupPage extends StatefulWidget {
  const PinSetupPage({super.key});

  @override
  State<PinSetupPage> createState() => _PinSetupPageState();
}

class _PinSetupPageState extends State<PinSetupPage> {
  String _firstPin = '';
  String _confirmPin = '';
  bool _isConfirming = false;
  String? _errorMessage;

  void _onKeyPress(String val) {
    setState(() {
      _errorMessage = null;
      if (_isConfirming) {
        if (_confirmPin.length < 4) {
          _confirmPin += val;
        }
        if (_confirmPin.length == 4) {
          _verifyAndSavePin();
        }
      } else {
        if (_firstPin.length < 4) {
          _firstPin += val;
        }
        if (_firstPin.length == 4) {
          // Switch to confirmation mode
          _isConfirming = true;
        }
      }
    });
  }

  void _onBackspace() {
    setState(() {
      _errorMessage = null;
      if (_isConfirming) {
        if (_confirmPin.isNotEmpty) {
          _confirmPin = _confirmPin.substring(0, _confirmPin.length - 1);
        } else {
          // Go back to first PIN entry
          _isConfirming = false;
          _firstPin = _firstPin.substring(0, _firstPin.length - 1);
        }
      } else {
        if (_firstPin.isNotEmpty) {
          _firstPin = _firstPin.substring(0, _firstPin.length - 1);
        }
      }
    });
  }

  void _verifyAndSavePin() async {
    if (_firstPin == _confirmPin) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('security_pin', _firstPin);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Security PIN configured successfully!"),
              backgroundColor: AppColors.success,
            ),
          );
          context.go(RouteNames.home);
        }
      } catch (e) {
        setState(() {
          _errorMessage = "Failed to save PIN configuration locally.";
          _resetState();
        });
      }
    } else {
      setState(() {
        _errorMessage = "PINs do not match. Please try again.";
        _resetState();
      });
    }
  }

  void _resetState() {
    _firstPin = '';
    _confirmPin = '';
    _isConfirming = false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activePin = _isConfirming ? _confirmPin : _firstPin;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
          child: Column(
            children: [
              const Spacer(),
              // Shield Security Logo Icon
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_person_rounded,
                  color: AppColors.primary,
                  size: 40,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Headers
              Text(
                _isConfirming ? "Confirm Security PIN" : "Create Security PIN",
                style: theme.textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  fontSize: 26,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                _isConfirming
                    ? "Re-enter your 4-digit code to confirm."
                    : "Configure a 4-digit PIN to securely lock your identity vault.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isDark ? Colors.white70 : AppColors.textSecondary,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),

              // PIN Indicators (Dots)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (index) {
                  final filled = index < activePin.length;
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

              const Spacer(flex: 2),

              // Numerical Keypad Grid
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
            const SizedBox(width: 72, height: 72), // Empty placeholder
            _buildKeyButton("0", isDark),
            _buildBackspaceButton(isDark),
          ],
        ),
      ],
    );
  }

  Widget _buildKeyButton(String label, bool isDark) {
    return GestureDetector(
      onTap: () => _onKeyPress(label),
      child: Container(
        width: 72,
        height: 72,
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
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildBackspaceButton(bool isDark) {
    return GestureDetector(
      onTap: _onBackspace,
      child: Container(
        width: 72,
        height: 72,
        color: Colors.transparent,
        alignment: Alignment.center,
        child: Icon(
          Icons.backspace_outlined,
          color: isDark ? Colors.white70 : Colors.black87,
          size: 26,
        ),
      ),
    );
  }
}
