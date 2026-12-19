import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class NotificationService {
  static Future<void> initialize() async {
    if (kIsWeb) return;
    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission();
    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) _reportFailure(_storeToken(user.uid));
    });
    messaging.onTokenRefresh.listen((token) {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) _reportFailure(_saveToken(user.uid, token));
    });
  }

  static Future<void> _storeToken(String uid) async {
    final token = await FirebaseMessaging.instance.getToken();
    if (token != null) await _saveToken(uid, token);
  }

  static Future<void> _saveToken(String uid, String token) async {
    await FirebaseFirestore.instance.collection('users').doc(uid).set(
      {
        'fcmTokens': FieldValue.arrayUnion([token])
      },
      SetOptions(merge: true),
    );
  }

  static void _reportFailure(Future<void> task) {
    task.catchError((Object error, StackTrace stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          context: ErrorDescription('while synchronizing FCM device token'),
        ),
      );
    });
  }
}
