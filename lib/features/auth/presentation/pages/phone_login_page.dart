import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:oneid/app/router/route_names.dart';
import 'package:oneid/app/theme/app_colors.dart';
import 'package:oneid/app/theme/app_spacing.dart';
import 'package:oneid/core/widgets/custom_button.dart';
import 'package:oneid/core/widgets/custom_text_field.dart';
import 'package:oneid/features/auth/presentation/providers/auth_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class PhoneLoginPage extends ConsumerStatefulWidget {
  const PhoneLoginPage({super.key});

  @override
  ConsumerState<PhoneLoginPage> createState() => _PhoneLoginPageState();
}

class _PhoneLoginPageState extends ConsumerState<PhoneLoginPage> {
  final _phoneController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _agreeToPrivacy = false;
  String? _errorText;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  void _onSendOtp() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_agreeToPrivacy) {
      setState(() {
        _errorText = "Please agree to the Privacy Policy to proceed.";
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorText = null;
    });

    final fullPhoneNumber = "+91${_phoneController.text.trim()}";

    try {
      final otp = await ref
          .read(authProvider.notifier)
          .sendOtp(
            fullPhoneNumber,
            onCodeAutoRetrieval: (code) {},
            onError: (error) {
              setState(() {
                _errorText = error;
                _isLoading = false;
              });
            },
          );
      if (otp != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "🔒 ONEID Debug: Simulated OTP code is $otp",
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            backgroundColor: AppColors.primary,
            duration: const Duration(seconds: 15),
          ),
        );
        setState(() {
          _isLoading = false;
        });
        context.go(RouteNames.otp, extra: fullPhoneNumber);
      }
    } catch (e) {
      // Fallback for development if Firebase fails to initialize
      debugPrint(
        "Firebase SendOTP failed, falling back to dummy authentication: $e",
      );
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        context.go(RouteNames.otp, extra: fullPhoneNumber);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: isDark ? Colors.white : AppColors.textPrimary,
          ),
          onPressed: () => context.go(RouteNames.onboarding),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: size.height * 0.04),
                // Heading
                Text(
                  "Welcome to ONEID",
                  style: theme.textTheme.displayLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  "Enter your phone number to sign in or register.",
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : AppColors.textSecondary,
                  ),
                ),
                SizedBox(height: size.height * 0.06),

                // Phone Input with Country Code
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 56,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurface
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDark ? Colors.white12 : AppColors.border,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Row(
                        children: [
                          Text(
                            "🇮🇳",
                            style: TextStyle(
                              fontSize: (size.width * 0.05).clamp(18.0, 22.0),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            "+91",
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: CustomTextField(
                        controller: _phoneController,
                        labelText: "Phone Number",
                        hintText: "10-digit number",
                        keyboardType: TextInputType.phone,
                        maxLength: 10,
                        errorText: _errorText,
                        prefixIcon: const Icon(
                          Icons.phone_iphone_rounded,
                          color: AppColors.primary,
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter phone number';
                          }
                          if (value.length != 10 ||
                              int.tryParse(value) == null) {
                            return 'Please enter a valid 10-digit number';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),

                SizedBox(height: size.height * 0.03),

                // Privacy Policy Checkbox Row
                Row(
                  children: [
                    SizedBox(
                      height: 24,
                      width: 24,
                      child: Checkbox(
                        value: _agreeToPrivacy,
                        activeColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                        onChanged: (val) {
                          setState(() {
                            _agreeToPrivacy = val ?? false;
                            if (_agreeToPrivacy) {
                              _errorText = null;
                            }
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: GestureDetector(
                        onTap: () async {
                          final url = Uri.parse(
                            "https://htmlpreview.github.io/?https://github.com/meetbhandaridev-dev/ONEID/blob/main/privacy_policy.html",
                          );
                          try {
                            await launchUrl(
                              url,
                              mode: LaunchMode.externalApplication,
                            );
                          } catch (e) {
                            debugPrint("Could not launch $url: $e");
                          }
                        },
                        child: Text.rich(
                          TextSpan(
                            text: "I read and agree to the ",
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: isDark
                                  ? Colors.white70
                                  : AppColors.textSecondary,
                            ),
                            children: [
                              TextSpan(
                                text: "Privacy Policy",
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                SizedBox(height: size.height * 0.03),

                // Submit Button
                CustomButton(
                  text: "Send OTP Verification",
                  isLoading: _isLoading,
                  onPressed: _onSendOtp,
                ),

                SizedBox(height: size.height * 0.04),

                // Secure Info Card
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.verified_user_rounded,
                        color: AppColors.primary,
                        size: 24,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          "Your data is fully secure. By continuing, you agree to our Terms and Privacy Policy.",
                          style: theme.textTheme.bodySmall?.copyWith(
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
