import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}

class PartnerSessionInfo {
  final String uid;
  final String role;
  final String approvalStatus;
  final String name;
  final bool blocked;

  const PartnerSessionInfo({
    required this.uid,
    required this.role,
    required this.approvalStatus,
    required this.name,
    required this.blocked,
  });

  bool get isPharmacy => role == 'pharmacy';
  bool get isDeliveryPartner =>
      role == 'delivery_partner' || role == 'delivery';
  bool get isApproved => !blocked;
}

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  /// Resolves an email, Partner ID, or phone number to an email address.
  Future<String> _resolveEmail(String identifier) async {
    final trimmed = identifier.trim();
    if (trimmed.contains('@')) return trimmed;

    try {
      final byPartnerId = await _db
          .collection('users')
          .where('partnerId', isEqualTo: trimmed)
          .limit(1)
          .get();
      if (byPartnerId.docs.isNotEmpty) {
        final email = (byPartnerId.docs.first.data()['email'] as String?)?.trim();
        if (email != null && email.isNotEmpty) return email;
      }

      final byPhone = await _db
          .collection('users')
          .where('phone', isEqualTo: trimmed)
          .limit(1)
          .get();
      if (byPhone.docs.isNotEmpty) {
        final email = (byPhone.docs.first.data()['email'] as String?)?.trim();
        if (email != null && email.isNotEmpty) return email;
      }
    } on FirebaseException {
      throw const AuthException(
        'Please sign in with your registered email address.',
      );
    }

    throw const AuthException(
      'No partner account found for this Partner ID or phone number.',
    );
  }

  /// Signs in a Pharmacy or Delivery Partner and verifies role & approval.
  Future<PartnerSessionInfo> signInPartner({
    required String identifier,
    required String password,
    required String expectedRole, // 'pharmacy' or 'delivery_partner'
  }) async {
    try {
      final email = await _resolveEmail(identifier);
      final cred = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = cred.user;
      if (user == null) {
        throw const AuthException('Sign in failed. Please try again.');
      }

      final doc = await _db.collection('users').doc(user.uid).get();
      if (!doc.exists) {
        await _auth.signOut();
        throw const AuthException('Partner profile not found in Medi Core.');
      }

      final data = doc.data()!;
      if (data['blocked'] == true) {
        await _auth.signOut();
        throw const AuthException('This partner account has been blocked.');
      }

      final role = (data['role'] as String?)?.trim().toLowerCase() ?? '';
      final isDeliveryMatch = expectedRole == 'delivery_partner' &&
          (role == 'delivery_partner' || role == 'delivery');
      final isPharmacyMatch =
          expectedRole == 'pharmacy' && role == 'pharmacy';

      if (!isPharmacyMatch && !isDeliveryMatch) {
        await _auth.signOut();
        final expectedLabel = expectedRole == 'pharmacy'
            ? 'Pharmacy Partner'
            : 'Delivery Partner';
        throw AuthException(
          'This account is not registered as a $expectedLabel.',
        );
      }

      final status = (data['approvalStatus'] as String?) ?? 'approved';

      return PartnerSessionInfo(
        uid: user.uid,
        role: role,
        approvalStatus: status,
        name: (data['name'] as String?) ?? user.displayName ?? 'Partner',
        blocked: data['blocked'] == true,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseError(e));
    } on FirebaseException catch (e) {
      throw AuthException(e.message ?? 'Database error (${e.code}).');
    }
  }

  /// Backward-compatible alias for pharmacy sign-in.
  Future<void> signInPharmacy({
    required String email,
    required String password,
  }) async {
    await signInPartner(
      identifier: email,
      password: password,
      expectedRole: 'pharmacy',
    );
  }

  Future<PartnerSessionInfo?> fetchCurrentSession() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    try {
      final doc = await _db.collection('users').doc(user.uid).get();
      if (!doc.exists) return null;
      final data = doc.data()!;
      return PartnerSessionInfo(
        uid: user.uid,
        role: (data['role'] as String?)?.trim().toLowerCase() ?? '',
        approvalStatus: (data['approvalStatus'] as String?) ?? 'pending',
        name: (data['name'] as String?) ?? user.displayName ?? 'Partner',
        blocked: data['blocked'] == true,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> sendPasswordReset(String identifier) async {
    try {
      final email = await _resolveEmail(identifier);
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseError(e));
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
        'approvalStatus': 'approved',
        'isStoreOpen': true,
        'blocked': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseError(e));
    } on FirebaseException catch (e) {
      throw AuthException(e.message ?? 'Could not save pharmacy (${e.code}).');
    }
  }

  Future<void> registerDeliveryPartner({
    required String fullName,
    required String email,
    required String phone,
    required String vehicle,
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

      await user.updateDisplayName(fullName.trim());

      await _db.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'name': fullName.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'vehicle': vehicle.trim(),
        'role': 'delivery_partner',
        'approvalStatus': 'approved',
        'isOnline': false,
        'rating': 5.0,
        'completedDeliveries': 0,
        'blocked': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseError(e));
    } on FirebaseException catch (e) {
      throw AuthException(
        e.message ?? 'Could not save delivery partner (${e.code}).',
      );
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
        return 'Invalid credentials. Please check and try again.';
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
