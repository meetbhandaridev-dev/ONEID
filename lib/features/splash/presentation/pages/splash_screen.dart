import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:oneid/app/router/route_names.dart';
import 'package:oneid/core/constants/app_assets.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.85,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));

    _controller.forward();

    Timer(const Duration(seconds: 2), () async {
      if (!mounted) return;
      try {
        final prefs = await SharedPreferences.getInstance();
        final onboardingCompleted = prefs.getBool('onboarding_completed') ?? false;
        final hasUserSession = FirebaseAuth.instance.currentUser != null;
        final savedPin = prefs.getString('security_pin');

        if (!mounted) return;

        if (hasUserSession) {
          if (savedPin != null && savedPin.isNotEmpty) {
            context.go(RouteNames.pinLock);
          } else {
            context.go(RouteNames.pinSetup);
          }
        } else {
          if (onboardingCompleted) {
            context.go(RouteNames.login);
          } else {
            context.go(RouteNames.onboarding);
          }
        }
      } catch (e) {
        debugPrint("Splash initialization platform checks failed: $e. Falling back to onboarding.");
        if (mounted) {
          context.go(RouteNames.onboarding);
        }
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    final logoSize = (size.width * 0.55).clamp(180.0, 240.0);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: size.width * 0.08),
                child: Column(
                  children: [
                    const Spacer(),

                    Image.asset(
                      AppAssets.appIcon,
                      width: logoSize,
                      height: logoSize,
                      fit: BoxFit.contain,
                    ),

                    SizedBox(height: size.height * 0.045),

                    Text(
                      "One Family.\nOne Identity.\nEverything Secure.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: (size.width * 0.043).clamp(15.0, 18.0),
                        fontWeight: FontWeight.w500,
                        height: 1.8,
                        color: const Color(0xFF6B7280),
                      ),
                    ),

                    const Spacer(),

                    Padding(
                      padding: EdgeInsets.only(bottom: size.height * 0.03),
                      child: Text(
                        "Version 0.1.0",
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: (size.width * 0.032).clamp(11.0, 13.0),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
