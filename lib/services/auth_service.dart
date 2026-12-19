import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class AuthService {
  AuthService._();
  static final instance = AuthService._();

  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  Stream<User?> get authChanges => _auth.authStateChanges();

  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(
        email: email.trim(), password: password);
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String role,
    String phone = '',
  }) async {
    if (role != 'jobSeeker' && role != 'employer') {
      throw ArgumentError('Administrator registration is disabled.');
    }
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    try {
      await credential.user!.updateDisplayName(name.trim());
      await credential.user!.sendEmailVerification();
      await _db.collection('users').doc(credential.user!.uid).set({
        'uid': credential.user!.uid,
        'name': name.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'role': role,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await _db.collection('profiles').doc(credential.user!.uid).set({
        'uid': credential.user!.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      await credential.user?.delete();
      rethrow;
    }
  }

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> signInWithGoogle() async {
    final GoogleAuthProvider provider = GoogleAuthProvider()
      ..addScope('email')
      ..setCustomParameters({'prompt': 'select_account'});
    final UserCredential credential;
    try {
      credential = kIsWeb
          ? await _auth.signInWithPopup(provider)
          : await _auth.signInWithProvider(provider);
    } on FirebaseAuthException catch (error) {
      if (error.code == 'popup-closed-by-user' ||
          error.code == 'web-context-cancelled') {
        throw FirebaseAuthException(
          code: 'google-sign-in-cancelled',
          message: 'Google sign-in was cancelled.',
        );
      }
      rethrow;
    } on UnimplementedError {
      throw FirebaseAuthException(
        code: 'google-sign-in-unsupported',
        message:
            'Google sign-in is unavailable on this platform. Configure a supported Firebase provider.',
      );
    }
    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'google-sign-in-cancelled',
        message: 'Google sign-in did not return an account.',
      );
    }
    final userRef = _db.collection('users').doc(user.uid);
    final existing = await userRef.get();
    if (!existing.exists) {
      await userRef.set({
        'uid': user.uid,
        'name': user.displayName ?? '',
        'email': user.email ?? '',
        'role': 'jobSeeker',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await userRef.set({
      'uid': user.uid,
      'name': user.displayName ?? existing.data()?['name'] ?? '',
      'email': user.email ?? existing.data()?['email'] ?? '',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    if (!existing.exists) {
      await _db.collection('profiles').doc(user.uid).set({
        'uid': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
  }

  Future<void> signOut() => _auth.signOut();
}
