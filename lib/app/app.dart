import 'package:flutter/material.dart';
import 'package:oneid/app/router/app_router.dart';
import 'package:oneid/app/theme/app_theme.dart';

class OneIDApp extends StatelessWidget {
  const OneIDApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'ONEID',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      routerConfig: appRouter,
    );
  }
}
