import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:furniflow_apps/services/auth_service.dart';
import 'package:furniflow_apps/screens/auth/login_screen.dart'; // Changed from SplashScreen
import 'package:furniflow_apps/screens/main_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context, listen: false);

    return StreamBuilder<User?>(
      stream: authService.authStateChanges,
      builder: (context, snapshot) {
        // While waiting for the initial auth state
        if (snapshot.connectionState == ConnectionState.waiting) {
          // You can show your splash screen here while Firebase initializes
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }

        // If the user is logged out, show the LoginScreen directly
        if (!snapshot.hasData) {
          return const LoginScreen();
        }

        // The user is logged in, fetch their role and show the MainScreen
        final user = snapshot.data!;
        return FutureBuilder<String?>(
          future: authService.getUserRole(user.uid),
          builder: (context, roleSnapshot) {
            if (roleSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text("Verifying user role..."),
                    ],
                  ),
                ),
              );
            }

            if (!roleSnapshot.hasData || roleSnapshot.data == null) {
              return _buildErrorScreen(
                  context, authService, 'User role not found in database.');
            }

            final role = roleSnapshot.data!;
            return MainScreen(userRole: role);
          },
        );
      },
    );
  }

  Widget _buildErrorScreen(
      BuildContext context, AuthService authService, String message) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                message,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => authService.signOut(),
                child: const Text('Logout'),
              )
            ],
          ),
        ),
      ),
    );
  }
}
