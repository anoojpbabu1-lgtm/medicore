import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  Future<void> signInAdmin({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user;
      if (user == null) {
        throw const AuthException('Sign in failed. Please try again.');
      }

      final doc = await _db.collection('users').doc(user.uid).get();
      if (!doc.exists) {
        await _auth.signOut();
        throw AuthException(
          'Admin profile missing in Firestore (users/${user.uid}).',
        );
      }
      final role = (doc.data()?['role'] as String?)?.trim().toLowerCase();
      if (role != 'admin') {
        await _auth.signOut();
        throw AuthException(
          'This account has role "$role" instead of "admin".',
        );
      }
      if (doc.data()?['blocked'] == true) {
        await _auth.signOut();
        throw const AuthException('This admin account is disabled.');
      }
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseError(e));
    } on FirebaseException catch (e) {
      throw AuthException(e.message ?? 'Database error (${e.code}).');
    }
  }

  Future<void> signOut() => _auth.signOut();

  String _mapFirebaseError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Invalid email or password.';
      case 'operation-not-allowed':
        return 'Email/Password sign-in is not enabled in Firebase Console.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      default:
        return e.message ?? 'Authentication failed (${e.code}).';
    }
  }
}
