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

  Future<void> signInPharmacy({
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
        throw const AuthException('Pharmacy profile not found.');
      }

      final data = doc.data()!;
      if (data['blocked'] == true) {
        await _auth.signOut();
        throw const AuthException('This pharmacy account has been blocked.');
      }
      if (data['role'] != 'pharmacy') {
        await _auth.signOut();
        throw const AuthException('This account is not registered as a pharmacy.');
      }

      final status = data['approvalStatus'] as String? ?? 'pending';
      if (status == 'pending') {
        await _auth.signOut();
        throw const AuthException(
          'Your pharmacy registration is pending admin approval.',
        );
      }
      if (status == 'rejected') {
        await _auth.signOut();
        throw const AuthException(
          'Your pharmacy registration was rejected by admin.',
        );
      }
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseError(e));
    } on FirebaseException catch (e) {
      throw AuthException(e.message ?? 'Database error (${e.code}).');
    }
  }

  Future<void> registerPharmacy({
    required String pharmacyName,
    required String ownerName,
    required String email,
    required String phone,
    required String licenceNumber,
    required String address,
    required String password,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user;
      if (user == null) {
        throw const AuthException('Registration failed. Please try again.');
      }

      await user.updateDisplayName(pharmacyName.trim());

      await _db.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'name': pharmacyName.trim(),
        'ownerName': ownerName.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'licenceNumber': licenceNumber.trim(),
        'address': address.trim(),
        'role': 'pharmacy',
        'approvalStatus': 'pending',
        'blocked': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Sign out until an admin approves the pharmacy account.
      await _auth.signOut();
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseError(e));
    } on FirebaseException catch (e) {
      throw AuthException(e.message ?? 'Could not save pharmacy (${e.code}).');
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
      case 'operation-not-allowed':
        return 'Email/Password sign-in is not enabled in Firebase Console.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      default:
        return e.message ?? 'Authentication failed (${e.code}).';
    }
  }
}
