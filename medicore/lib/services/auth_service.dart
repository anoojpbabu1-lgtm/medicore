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

  /// Returns a friendly display name immediately from Auth or email prefix.
  String get fallbackDisplayName {
    final user = _auth.currentUser;
    final authName = user?.displayName?.trim();
    if (authName != null && authName.isNotEmpty) return authName;
    final email = user?.email ?? '';
    if (email.contains('@')) {
      final prefix = email.split('@').first.trim();
      if (prefix.isNotEmpty) {
        return prefix[0].toUpperCase() + prefix.substring(1);
      }
    }
    return 'there';
  }

  /// Streams the signed-in user's name from Firestore `users/{uid}` with fallback.
  Stream<String> watchDisplayName() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value('there');
    return _db.collection('users').doc(user.uid).snapshots().map((doc) {
      final fsName = (doc.data()?['name'] as String?)?.trim();
      if (fsName != null && fsName.isNotEmpty) return fsName;
      return fallbackDisplayName;
    });
  }

  Future<void> signIn({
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
      if (doc.exists) {
        final data = doc.data()!;
        if (data['blocked'] == true) {
          await _auth.signOut();
          throw const AuthException('Your account has been blocked by admin.');
        }
        final role = data['role'] as String?;
        if (role != null && role != 'customer') {
          await _auth.signOut();
          throw const AuthException(
            'This account is not a customer account. Use the matching Medi Core app.',
          );
        }
      }
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseError(e));
    } on FirebaseException catch (e) {
      throw AuthException(e.message ?? 'Database error (${e.code}).');
    }
  }

  Future<void> signUpCustomer({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user;
      if (user == null) {
        throw const AuthException('Account creation failed. Please try again.');
      }

      await user.updateDisplayName(name.trim());

      await _db.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'name': name.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'role': 'customer',
        'approvalStatus': 'approved',
        'blocked': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseError(e));
    } on FirebaseException catch (e) {
      throw AuthException(e.message ?? 'Could not save profile (${e.code}).');
    }
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseError(e));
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
      case 'email-already-in-use':
        return 'An account already exists for this email.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'operation-not-allowed':
        return 'Email/Password sign-in is not enabled in Firebase Console.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      default:
        return e.message ?? 'Authentication failed (${e.code}).';
    }
  }
}
