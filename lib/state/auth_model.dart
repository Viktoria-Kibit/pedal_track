import 'dart:async';

import 'package:flutter/foundation.dart';

import '../auth/auth_repository.dart';

/// Shared session and operation state. Existing screens use the same repository API.
class AuthModel extends ChangeNotifier implements AuthRepository {
  AuthModel(this._repository) {
    _subscription = _repository.accounts.listen(
      (value) {
        account = value;
        loading = false;
        sessionError = null;
        if (!busy) notifyListeners();
      },
      onError: (Object error) {
        loading = false;
        sessionError = error;
        notifyListeners();
      },
    );
  }

  final AuthRepository _repository;
  late final StreamSubscription<Account?> _subscription;
  Account? account;
  bool loading = true;
  bool busy = false;
  Object? sessionError;
  Object? operationError;
  bool _disposed = false;

  @override
  Stream<Account?> get accounts => _repository.accounts;

  Future<void> _run(Future<void> Function() action) async {
    if (busy) throw StateError('An account operation is already running.');
    busy = true;
    operationError = null;
    notifyListeners();
    try {
      await action();
    } catch (error) {
      operationError = error;
      rethrow;
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  Future<void> signIn(String email, String password) =>
      _run(() => _repository.signIn(email, password));
  @override
  Future<void> signUp(String name, String email, String password) =>
      _run(() => _repository.signUp(name, email, password));
  @override
  Future<void> resetPassword(String email) =>
      _run(() => _repository.resetPassword(email));
  @override
  Future<void> updateProfile(String name, String? photoUrl) =>
      _run(() => _repository.updateProfile(name, photoUrl));
  @override
  Future<void> changePassword(String oldPassword, String newPassword) =>
      _run(() => _repository.changePassword(oldPassword, newPassword));
  @override
  Future<void> signOut() => _run(_repository.signOut);

  @override
  void dispose() {
    _disposed = true;
    _subscription.cancel();
    super.dispose();
  }
}
