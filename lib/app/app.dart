import 'package:flutter/material.dart';
import 'package:oneid/features/splash/presentation/pages/splash_screen.dart';

class OneIDApp extends StatelessWidget {
  const OneIDApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ONEID',
      debugShowCheckedModeBanner: false,

      theme: ThemeData(useMaterial3: true),

      home: const SplashScreen(),
    );
  }
}
