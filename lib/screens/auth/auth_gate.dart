import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/auth_providers.dart';
import '../main_navigation_screen.dart';
import 'auth_screen.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);

    return authState.when<Widget>(
      data: (user) {
        FlutterNativeSplash.remove();
        if (user == null) {
          return const AuthScreen();
        }
        return MainNavigationScreen(user: user);
      },
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator(color: Color(0xFF6C63FF)))),
      error: (error, _) {
        FlutterNativeSplash.remove();
        return Scaffold(body: Center(child: Text('Auth error: $error')));
      },
    );
  }
}
