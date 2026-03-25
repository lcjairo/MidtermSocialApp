import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../app_state.dart';
import 'user_profile_cache.dart';

class AuthService {
  AuthService._();
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Returns `null` on success, otherwise an error message for UI display.
  static Future<String?> signIn(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Sign in failed';
    }
  }

  static Future<String?> register({
    required String email,
    required String password,
    required String displayName,
    required String username,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final uid = cred.user!.uid;
      final uname = username.startsWith('@') ? username : '@$username';
      // App profile is stored in Firestore so it can be read across devices.
      await _db.collection('users').doc(uid).set({
        'email': email.trim(),
        'displayName': displayName.trim(),
        'username': uname,
        'photoUrl': null,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await cred.user!.updateDisplayName(displayName.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Registration failed';
    } catch (e) {
      return e.toString();
    }
  }

  static Future<void> signOut() async {
    await _auth.signOut();
    // Avoid stale cached profiles after account switch.
    UserProfileCache.clear();
  }

  /// Loads [UserAccount] from Firestore for the signed-in Firebase user.
  static Future<UserAccount?> loadCurrentAccount() async {
    final u = _auth.currentUser;
    if (u == null) return null;
    final doc = await _db.collection('users').doc(u.uid).get();
    if (!doc.exists || doc.data() == null) {
      return UserAccount(
        uid: u.uid,
        email: u.email ?? '',
        displayName: u.displayName ?? 'User',
        username: '@user',
        photoUrl: u.photoURL,
      );
    }
    return UserAccount.fromFirestore(doc);
  }

  static Future<String?> updateProfile({
    required String displayName,
    required String username,
  }) async {
    final u = _auth.currentUser;
    if (u == null) return 'Not signed in';
    final uname = username.startsWith('@') ? username : '@$username';
    try {
      await u.updateDisplayName(displayName.trim());
      await _db.collection('users').doc(u.uid).update({
        'displayName': displayName.trim(),
        'username': uname,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  static Future<String?> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final u = _auth.currentUser;
    if (u == null || u.email == null) return 'Not signed in';
    try {
      final cred = EmailAuthProvider.credential(
        email: u.email!,
        password: currentPassword,
      );
      await u.reauthenticateWithCredential(cred);
      await u.updatePassword(newPassword);
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Could not update password';
    }
  }
}
