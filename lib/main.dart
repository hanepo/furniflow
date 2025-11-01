import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:provider/provider.dart';
import 'package:furniflow_apps/firebase_options.dart';
import 'package:furniflow_apps/services/auth_service.dart';
import 'package:furniflow_apps/services/firestore_service.dart';
import 'package:furniflow_apps/services/notification_service.dart';
import 'package:furniflow_apps/utils/theme.dart';
import 'package:furniflow_apps/screens/auth/auth_gate.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Set up background message handler
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthService>(
          create: (_) => AuthService(),
        ),
        Provider<FirestoreService>(
          create: (_) => FirestoreService(),
        ),
        Provider<NotificationService>(
          create: (_) => NotificationService(),
        ),
      ],
      child: MaterialApp(
        title: 'FurniFlow',
        theme: AppTheme.lightTheme,
        // The AuthGate is now the single source of truth for navigation
        home: const AuthGate(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
