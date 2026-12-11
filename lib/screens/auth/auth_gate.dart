import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../main_shell.dart';
import 'login_screen.dart';

/// First route of the app (`AppRoutes.login`).
///
/// Firebase remembers the session, so on start we wait for it to answer:
/// spinner -> Home if a session was restored, otherwise Login. It also
/// shows Login again if the session ends (e.g. logout).
/// Owner: Kaan İspiroğlu
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    if (auth.isInitializing) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }
    return auth.isLoggedIn ? const MainShell() : const LoginScreen();
  }
}
