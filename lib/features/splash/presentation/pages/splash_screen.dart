import 'dart:async';
import 'package:oneid/core/constants/app_assets.dart';
import 'package:flutter/material.dart';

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
      end: 1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));

    _controller.forward();

    Timer(const Duration(seconds: 2), () {
      // TODO:
      // Navigate to Onboarding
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

    final logoSize = (size.width * 0.30).clamp(110.0, 140.0);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: size.width * .08),
                child: Column(
                  children: [
                    const Spacer(),

                    Image.asset(
                      AppAssets.appIcon,
                      width: 240,
                      height: 240,
                      fit: BoxFit.contain,
                    ),

                    SizedBox(height: size.height * .045),

                    SizedBox(height: size.height * .025),

                    Text(
                      "One Family.\nOne Identity.\nEverything Secure.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: size.width * .043,
                        color: const Color(0xff6B7280),
                        height: 1.8,
                        fontWeight: FontWeight.w500,
                      ),
                    ),

                    const Spacer(),

                    Padding(
                      padding: EdgeInsets.only(bottom: size.height * .03),
                      child: Text(
                        "Version 0.1.0",
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: size.width * .032,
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
