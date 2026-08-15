import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oneid/app/router/app_router.dart';
import 'package:oneid/app/theme/app_theme.dart';
import 'package:oneid/app/theme/theme_provider.dart';
import 'package:oneid/features/auth/presentation/providers/auth_provider.dart';

class OneIDApp extends ConsumerWidget {
  const OneIDApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    // Active background sync for sent invitations accepted by others
    ref.watch(acceptedInvitationsListenerProvider);

    return MaterialApp.router(
      title: 'ONEID',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: appRouter,
    );
  }
}
