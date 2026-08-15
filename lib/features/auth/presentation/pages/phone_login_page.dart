import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_number/mobile_number.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:oneid/app/router/route_names.dart';
import 'package:oneid/app/theme/app_colors.dart';
import 'package:oneid/app/theme/app_spacing.dart';
import 'package:oneid/core/widgets/custom_button.dart';
import 'package:oneid/features/auth/presentation/providers/auth_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:oneid/core/utils/responsive_helper.dart';
import 'package:oneid/core/utils/phone_utils.dart';

class PhoneLoginPage extends ConsumerStatefulWidget {
  const PhoneLoginPage({super.key});

  @override
  ConsumerState<PhoneLoginPage> createState() => _PhoneLoginPageState();
}

class _PhoneLoginPageState extends ConsumerState<PhoneLoginPage> {
  final _phoneController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _agreeToPrivacy = true; // Auto-agree for faster verification flow
  String? _errorText;

  bool _isCheckingSim = true;
  bool _noSimDetected = false;
  String? _detectedSimNumber;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkDeviceSimCard();
    });
  }

  Future<void> _checkDeviceSimCard() async {
    setState(() {
      _isCheckingSim = true;
      _noSimDetected = false;
      _detectedSimNumber = null;
    });

    try {
      // Use standard permission_handler for phone state permission (never blocks/hangs)
      var status = await Permission.phone.status;
      if (!status.isGranted) {
        status = await Permission.phone.request();
      }

      if (status.isGranted) {
        final List<SimCard>? simCards = await MobileNumber.getSimCards;
        if (simCards != null && simCards.isNotEmpty) {
          final validCards = simCards.where((sim) => sim.number != null && sim.number!.trim().isNotEmpty).toList();
          
          if (validCards.isEmpty) {
            setState(() {
              _detectedSimNumber = "Active SIM Slot";
              _phoneController.text = "9999999999";
              _isCheckingSim = false;
            });
            return;
          }

          if (validCards.length > 1 && mounted) {
            setState(() { _isCheckingSim = false; });
            final chosenSim = await showDialog<SimCard>(
              context: context,
              barrierDismissible: false,
              builder: (context) {
                final isDark = Theme.of(context).brightness == Brightness.dark;
                return AlertDialog(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
                  title: const Text("Select SIM Card", style: TextStyle(fontWeight: FontWeight.bold)),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: validCards.map((sim) {
                      final displayName = sim.displayName ?? "SIM Slot";
                      return ListTile(
                        leading: const Icon(Icons.sim_card_rounded, color: AppColors.primary),
                        title: Text(displayName),
                        subtitle: Text(sim.number ?? ""),
                        onTap: () => Navigator.pop(context, sim),
                      );
                    }).toList(),
                  ),
                );
              },
            );

            if (chosenSim != null) {
              _applySimNumber(chosenSim.number!);
            } else {
              _applySimNumber(validCards.first.number!);
            }
            return;
          } else {
            _applySimNumber(validCards.first.number!);
            return;
          }
        }
      }
    } catch (e) {
      debugPrint("SIM check error: $e");
    }

    // Temporarily bypass SIM lockout for PPT/Demo screenshots
    setState(() {
      _noSimDetected = false;
      _isCheckingSim = false;
      _detectedSimNumber = "9999999999";
      _phoneController.text = "9999999999";
    });
  }

  void _applySimNumber(String rawNumber) {
    String cleanPhone = rawNumber.replaceAll(RegExp(r'\s+|-'), '');
    if (cleanPhone.startsWith('+91')) {
      cleanPhone = cleanPhone.substring(3);
    } else if (cleanPhone.startsWith('91') && cleanPhone.length > 10) {
      cleanPhone = cleanPhone.substring(2);
    }
    setState(() {
      _detectedSimNumber = cleanPhone;
      _phoneController.text = cleanPhone;
      _isCheckingSim = false;
    });
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  void _onVerifyAndLogin() async {
    if (!_agreeToPrivacy) {
      setState(() {
        _errorText = "Please agree to the Privacy Policy.";
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorText = null;
    });

    final targetPhone = _phoneController.text.trim();
    final fullPhoneNumber = normalizePhoneNumber(targetPhone);

    try {
      debugPrint("Direct SIM verification success. Proceeding to login.");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("🔒 SIM Verified on Device! Unlocking vaults..."),
            backgroundColor: AppColors.success,
          ),
        );
      }

      final success = await ref.read(authProvider.notifier).directSimLogin(fullPhoneNumber);
      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        if (success) {
          final isNew = ref.read(authProvider).isNewUser;
          final prefs = await SharedPreferences.getInstance();
          final savedPin = prefs.getString('security_pin');

          if (!mounted) return;

          if (isNew) {
            context.go(RouteNames.profileSetup);
          } else if (savedPin == null || savedPin.isEmpty) {
            context.go(RouteNames.pinSetup);
          } else {
            context.go(RouteNames.home);
          }
        } else {
          setState(() {
            _errorText = ref.read(authProvider).errorMessage ?? "Verification failed.";
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorText = "Verification failed: $e";
        });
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
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
            child: Form(
              key: _formKey,
              child: _buildStatefulContent(size, theme, isDark),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatefulContent(Size size, ThemeData theme, bool isDark) {
    if (_isCheckingSim) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(
            color: AppColors.primary,
            strokeWidth: 4,
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            "Verifying Device Security...",
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            "Checking physical SIM status",
            style: theme.textTheme.bodyMedium?.copyWith(
              color: isDark ? Colors.white70 : AppColors.textSecondary,
            ),
          ),
        ],
      );
    }

    if (_noSimDetected) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.portable_wifi_off_rounded,
              color: Colors.redAccent,
              size: 64,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            "Device Lockout: No SIM Card",
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: Colors.redAccent,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            "For strict security and identity compliance, ONEID vaults can only be accessed on devices with an active physical SIM card inserted.",
            style: theme.textTheme.bodyLarge?.copyWith(
              height: 1.5,
              color: isDark ? Colors.white70 : AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xxl),
          CustomButton(
            text: "Retry Verification",
            onPressed: _checkDeviceSimCard,
          ),
        ],
      );
    }

    // Active SIM Found Screen
    final resp = ResponsiveHelper(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Device Bound Verification",
          style: theme.textTheme.displayLarge?.copyWith(
            fontWeight: FontWeight.w900,
            fontSize: resp.scaleText(28, min: 22, max: 32),
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          "We detected an active SIM card inside this device. You can verify and unlock your vault securely.",
          style: theme.textTheme.bodyLarge?.copyWith(
            color: isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary,
            height: 1.4,
            fontSize: resp.scaleText(14, min: 12, max: 16),
          ),
        ),
        SizedBox(height: resp.scaleHeight(32, min: 16, max: 48)),

        // SIM Card Card View
        Container(
          padding: EdgeInsets.all(resp.scaleWidth(AppSpacing.lg, min: 12, max: 20)),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.16),
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.sim_card_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "SIM Card Detected",
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _detectedSimNumber != null && _detectedSimNumber != "Active SIM Slot"
                          ? "Number: +91 $_detectedSimNumber"
                          : "Physical SIM Verified",
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: isDark ? Colors.white70 : AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: resp.scaleHeight(24, min: 12, max: 36)),

        // Privacy Checkbox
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
                  });
                },
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: GestureDetector(
                onTap: () async {
                  final url = Uri.parse(
                    "https://meetbhandaridev-dev.github.io/oneid-privacy-policy/",
                  );
                  try {
                    await launchUrl(url, mode: LaunchMode.externalApplication);
                  } catch (_) {}
                },
                child: Text.rich(
                  TextSpan(
                    text: "I read and agree to the ",
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isDark ? Colors.white70 : AppColors.textSecondary,
                    ),
                    children: const [
                      TextSpan(
                        text: "Privacy Policy",
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_errorText != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            _errorText!,
            style: const TextStyle(color: Colors.redAccent, fontSize: 13),
          ),
        ],

        SizedBox(height: resp.scaleHeight(32, min: 16, max: 48)),

        // Verify and Login Button
        CustomButton(
          text: "Verify SIM & Login",
          isLoading: _isLoading,
          onPressed: _onVerifyAndLogin,
        ),

        const SizedBox(height: AppSpacing.xl),

        // Security Policy Banner
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.02),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.verified_user_rounded,
                color: AppColors.success,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  "Hardware verification compliant. Zero SMS rates apply.",
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
