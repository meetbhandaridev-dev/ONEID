import 'dart:async';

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
      duration: const Duration(milliseconds: 1200),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.92,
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

    final logoSize = size.width * .30;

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

                    Container(
                      width: logoSize,
                      height: logoSize,
                      decoration: BoxDecoration(
                        color: const Color(0xff2563EB),
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: Center(
                        child: Text(
                          "1",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: logoSize * .42,
                          ),
                        ),
                      ),
                    ),

                    SizedBox(height: size.height * .045),

                    Text(
                      "ONEID",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: size.width * .085,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.3,
                        color: const Color(0xff111827),
                      ),
                    ),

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
