import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:oneid/app/router/route_names.dart';
import 'package:oneid/app/theme/app_colors.dart';
import 'package:oneid/app/theme/app_spacing.dart';
import 'package:oneid/core/widgets/custom_button.dart';
import 'package:oneid/features/onboarding/presentation/providers/onboarding_provider.dart';
import 'package:oneid/features/onboarding/presentation/widgets/onboarding_slide.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    ref.read(onboardingProvider.notifier).updatePage(index);
  }

  void _onNext(int currentPage) async {
    if (currentPage < OnboardingNotifier.totalPages - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('onboarding_completed', true);
      } catch (e) {
        debugPrint("Failed to save onboarding status: $e");
      }
      if (mounted) {
        context.go(RouteNames.login);
      }
    }
  }

  void _onSkip() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('onboarding_completed', true);
    } catch (e) {
      debugPrint("Failed to save onboarding status: $e");
    }
    ref.read(onboardingProvider.notifier).skip();
    _pageController.animateToPage(
      OnboardingNotifier.totalPages - 1,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentPage = ref.watch(onboardingProvider);
    final isLastPage = currentPage == OnboardingNotifier.totalPages - 1;
    final size = MediaQuery.sizeOf(context);

    final slides = [
      const OnboardingSlide(
        title: "One Family",
        description: "Connect and manage your entire family's identity securely from one unified dashboard.",
        icon: Icons.people_alt_rounded,
        accentColor: AppColors.primary,
      ),
      const OnboardingSlide(
        title: "One Identity",
        description: "Access your documents, credentials, and identity certificates anywhere, anytime.",
        icon: Icons.badge_rounded,
        accentColor: AppColors.secondary,
      ),
      const OnboardingSlide(
        title: "Everything Secure",
        description: "State-of-the-art encryption keeping your identity data safe and private.",
        icon: Icons.security_rounded,
        accentColor: AppColors.success,
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar with Skip
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screen,
                vertical: AppSpacing.md,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.xs),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.fingerprint_rounded,
                          color: AppColors.primary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        "ONEID",
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                      ),
                    ],
                  ),
                  if (!isLastPage)
                    TextButton(
                      onPressed: _onSkip,
                      child: Text(
                        "Skip",
                        style: TextStyle(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white70
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // PageView Slides
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: slides.length,
                onPageChanged: _onPageChanged,
                itemBuilder: (context, index) => slides[index],
              ),
            ),

            // Indicator and Navigation Buttons
            Padding(
              padding: const EdgeInsets.all(AppSpacing.screen),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Page Indicators
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      slides.length,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        height: 8,
                        width: currentPage == index ? 24 : 8,
                        decoration: BoxDecoration(
                          color: currentPage == index
                              ? AppColors.primary
                              : AppColors.primary.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: size.height * 0.04),

                  // Actions Button
                  CustomButton(
                    text: isLastPage ? "Get Started" : "Next",
                    onPressed: () => _onNext(currentPage),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
