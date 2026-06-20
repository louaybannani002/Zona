import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/zona_service.dart';
import 'login_screen.dart';
import 'profile_setup_screen.dart';
import 'home_screen.dart';

/// Decides which screen to show based on auth + whether a profile exists.
///   not signed in        -> LoginScreen
///   signed in, no profile -> ProfileSetupScreen
///   signed in, has profile -> HomeScreen
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = Supabase.instance.client.auth.currentSession;
        if (session == null) {
          return const LoginScreen();
        }
        // Signed in — check for a completed profile.
        return FutureBuilder(
          future: ZonaService.instance.myProfile(),
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            final profile = snap.data;
            if (profile == null || profile.displayName.isEmpty) {
              return const ProfileSetupScreen();
            }
            return const HomeScreen();
          },
        );
      },
    );
  }
}
