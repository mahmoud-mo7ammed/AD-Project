import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../widgets/common.dart';
import '../home/home_shell.dart';
import 'login_screen.dart';

/// Decides which screen to show from the login state.
///
/// Signed out -> LoginScreen. Signed in -> HomeShell.
/// The protected screens are only reachable through HomeShell, so a
/// logged-out user can never open them.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: LoadingView());
        }
        final user = snapshot.data;
        if (user == null) return const LoginScreen();
        // The key rebuilds HomeShell from scratch if another user logs in.
        return HomeShell(key: ValueKey(user.uid), uid: user.uid);
      },
    );
  }
}
