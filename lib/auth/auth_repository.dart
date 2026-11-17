import 'package:firebase_auth/firebase_auth.dart';

class Account {
  const Account({
    required this.id,
    required this.email,
    this.name,
    this.photoUrl,
  });

  final String id;
  final String email;
  final String? name;
  final String? photoUrl;

  factory Account.fromUser(User user) => Account(
    id: user.uid,
    email: user.email ?? '',
    name: user.displayName,
    photoUrl: user.photoURL,
  );
}

abstract interface class AuthRepository {
  Stream<Account?> get accounts;
  Future<void> signUp(String name, String email, String password);
  Future<void> signIn(String email, String password);
  Future<void> resetPassword(String email);
  Future<void> updateProfile(String name, String? photoUrl);
  Future<void> changePassword(String oldPassword, String newPassword);
  Future<void> signOut();
}

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth);

  final FirebaseAuth _auth;

  @override
  Stream<Account?> get accounts => _auth.userChanges().map(
    (user) => user == null ? null : Account.fromUser(user),
  );

  User get _user =>
      _auth.currentUser ??
      (throw FirebaseAuthException(code: 'requires-recent-login'));

  @override
  Future<void> signUp(String name, String email, String password) async {
    final result = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    try {
      await result.user!.updateDisplayName(name);
    } on FirebaseAuthException {
      await _auth.signOut();
      throw FirebaseAuthException(code: 'profile-setup-failed');
    }
  }

  @override
  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  @override
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (error) {
      if (error.code != 'user-not-found') rethrow;
    }
  }

  @override
  Future<void> updateProfile(String name, String? photoUrl) async {
    final user = _user;
    if (user.displayName != name) await user.updateDisplayName(name);
    if (user.photoURL != photoUrl) await user.updatePhotoURL(photoUrl);
  }

  @override
  Future<void> changePassword(String oldPassword, String newPassword) async {
    final user = _user;
    final email = user.email;
    if (email == null) {
      throw FirebaseAuthException(code: 'requires-recent-login');
    }
    await user.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: email, password: oldPassword),
    );
    await user.updatePassword(newPassword);
  }

  @override
  Future<void> signOut() => _auth.signOut();
}

String authError(Object error, {required String fallback}) {
  if (error is! FirebaseAuthException) return fallback;
  return switch (error.code) {
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' => 'Check your email and password and try again.',
    'email-already-in-use' =>
      'This email already has an account. Sign in instead.',
    'invalid-email' => 'Enter a valid email address.',
    'weak-password' => 'Use a stronger password.',
    'requires-recent-login' || 'user-token-expired' =>
      'Sign out and sign in again before making this change.',
    'too-many-requests' => 'Too many attempts. Try again later.',
    'network-request-failed' => 'Check your internet connection and try again.',
    'user-disabled' => 'This account has been disabled.',
    'operation-not-allowed' => 'Email and password sign-in is unavailable.',
    'profile-setup-failed' =>
      'Your account was created. Sign in and finish your profile.',
    _ => fallback,
  };
}
