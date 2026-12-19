import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(options: firebaseOptionsForCurrentPlatform);
  } on FirebaseException catch (error) {
    runApp(FirebaseSetupFailureApp(message: error.message ?? error.code));
    return;
  } catch (error) {
    runApp(FirebaseSetupFailureApp(message: error.toString()));
    return;
  }
  runApp(const OpportunityHubApp());
  await NotificationService.initialize();
}

class FirebaseSetupFailureApp extends StatelessWidget {
  const FirebaseSetupFailureApp({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'OpportunityHub setup',
        theme: ThemeData(
          colorScheme: const ColorScheme.light(
            primary: Color(0xFF2563EB),
            surface: Colors.white,
          ),
          scaffoldBackgroundColor: Colors.white,
        ),
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off,
                      size: 48, color: Color(0xFF0F172A)),
                  const SizedBox(height: 16),
                  const Text('Firebase setup is required',
                      style:
                          TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(message, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  const Text(
                    'Run flutterfire configure, add the generated platform configuration, then restart the app.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
