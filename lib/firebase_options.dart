import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

FirebaseOptions? get firebaseOptionsForCurrentPlatform {
  if (!kIsWeb) return null;

  const apiKey = String.fromEnvironment(
    'FIREBASE_API_KEY',
    defaultValue: 'AIzaSyBxrraCOcrIY9LgMG6TXvHJVdep45gDb38',
  );
  const appId = String.fromEnvironment(
    'FIREBASE_APP_ID',
    defaultValue: '1:682356424376:web:94d4e62d33c0dd52357e4d',
  );
  const messagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
    defaultValue: '682356424376',
  );
  const projectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
    defaultValue: 'miski-4ae7d',
  );
  const authDomain = String.fromEnvironment(
    'FIREBASE_AUTH_DOMAIN',
    defaultValue: 'miski-4ae7d.firebaseapp.com',
  );
  const storageBucket = String.fromEnvironment(
    'FIREBASE_STORAGE_BUCKET',
    defaultValue: 'miski-4ae7d.firebasestorage.app',
  );
  const measurementId = String.fromEnvironment(
    'FIREBASE_MEASUREMENT_ID',
    defaultValue: 'G-YBZZB02LCW',
  );

  return const FirebaseOptions(
    apiKey: apiKey,
    appId: appId,
    messagingSenderId: messagingSenderId,
    projectId: projectId,
    authDomain: authDomain,
    storageBucket: storageBucket,
    measurementId: measurementId,
  );
}
