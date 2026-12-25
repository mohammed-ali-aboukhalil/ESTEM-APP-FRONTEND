import 'package:flutter/foundation.dart';

import '../../../core/network/api_exceptions.dart';
import '../data/auth_repository.dart';
import '../models/user_session.dart';

enum AuthStatus {
  restoring,
  unauthenticated,
  authenticated,
  restoreUnavailable,
}

class AuthController extends ChangeNotifier {
  AuthController({required this.repository});

  final AuthRepository repository;

  AuthStatus _status = AuthStatus.restoring;
  UserSession? _userSession;
  String? _errorMessage;
  bool _isLoading = false;
  Future<void>? _initialization;
  Future<void>? _logoutOperation;

  AuthStatus get status => _status;
  UserSession? get userSession => _userSession;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;
  bool get isAuthenticated =>
      _status == AuthStatus.authenticated && _userSession != null;

  Future<void> initialize() {
    _initialization ??= _restoreSession();
    return _initialization!;
  }

  Future<void> retryRestore() {
    if (_status == AuthStatus.restoring) return initialize();
    _initialization = null;
    return initialize();
  }

  Future<bool> login(String username, String password) async {
    if (_isLoading) return false;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _userSession = await repository.login(username, password);
      _status = AuthStatus.authenticated;
      return true;
    } on ApiException catch (error) {
      _userSession = null;
      _status = AuthStatus.unauthenticated;
      _errorMessage = error.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout({String? reason}) {
    final activeLogout = _logoutOperation;
    if (activeLogout != null) return activeLogout;

    _userSession = null;
    _status = AuthStatus.unauthenticated;
    _errorMessage = reason;
    notifyListeners();

    final operation = _deleteStoredToken();
    _logoutOperation = operation;
    return operation.whenComplete(() {
      if (identical(_logoutOperation, operation)) {
        _logoutOperation = null;
      }
    });
  }

  Future<void> handleUnauthorized() {
    return logout(reason: 'Votre session a expiré. Veuillez vous reconnecter.');
  }

  Future<void> _restoreSession() async {
    _status = AuthStatus.restoring;
    _errorMessage = null;
    notifyListeners();

    try {
      _userSession = await repository.restoreSession();
      _status = _userSession == null
          ? AuthStatus.unauthenticated
          : AuthStatus.authenticated;
    } on UnsupportedUserRoleException catch (error) {
      _userSession = null;
      _status = AuthStatus.unauthenticated;
      _errorMessage = error.message;
    } on ApiException catch (error) {
      _userSession = null;
      _status = AuthStatus.restoreUnavailable;
      _errorMessage = error.message;
    } finally {
      notifyListeners();
    }
  }

  Future<void> _deleteStoredToken() async {
    try {
      await repository.logout();
    } on ApiException catch (error) {
      _errorMessage = error.message;
      notifyListeners();
    }
  }
}
