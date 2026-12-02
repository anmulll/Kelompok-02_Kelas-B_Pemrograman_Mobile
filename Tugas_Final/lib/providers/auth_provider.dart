import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firebase_bootstrap.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({
    AuthService? authService,
    bool? listenToAuthStateChanges,
    bool? firebaseInitialized,
  }) : _authService = authService ?? AuthService(),
       _firebaseInitializedOverride = firebaseInitialized {
    final shouldListen =
        listenToAuthStateChanges ?? FirebaseBootstrap.isInitialized;

    if (shouldListen) {
      _isSessionReady = false;
      _authSubscription = _authService.authStateChanges.listen(
        _handleAuthStateChanged,
        onError: _handleAuthStateError,
      );
    } else {
      _isSessionReady = true;
    }
  }

  final AuthService _authService;

  final bool? _firebaseInitializedOverride;

  bool get _firebaseInitialized =>
      _firebaseInitializedOverride ?? FirebaseBootstrap.isInitialized;

  StreamSubscription<User?>? _authSubscription;

  UserModel? _currentUser;
  bool _isLoading = false;
  bool _isSessionReady = false;
  String? _errorMessage;
  int _sessionVersion = 0;

  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isAdmin => _currentUser?.isAdmin ?? false;
  bool get isLoading => _isLoading;
  bool get isSessionReady => _isSessionReady;
  String? get errorMessage => _errorMessage;

  Future<void> _handleAuthStateChanged(User? firebaseUser) async {
    final version = ++_sessionVersion;

    if (firebaseUser == null) {
      _currentUser = null;
      _isLoading = false;
      _isSessionReady = true;
      _errorMessage = null;
      notifyListeners();
      return;
    }

    _isLoading = true;
    _isSessionReady = false;
    notifyListeners();

    try {
      final profile = await _authService.fetchUserProfile(firebaseUser.uid);

      if (version != _sessionVersion) return;

      _currentUser = profile;
      _errorMessage = profile == null
          ? 'Profil pengguna tidak ditemukan.'
          : null;
    } catch (error) {
      if (version != _sessionVersion) return;

      _currentUser = null;
      _errorMessage = 'Gagal memuat profil pengguna.';
      debugPrint('AuthProvider.sessionRestore error: $error');
    } finally {
      if (version == _sessionVersion) {
        _isLoading = false;
        _isSessionReady = true;
        notifyListeners();
      }
    }
  }

  void _handleAuthStateError(Object error) {
    ++_sessionVersion;
    _currentUser = null;
    _isLoading = false;
    _isSessionReady = true;
    _errorMessage = 'Gagal memeriksa sesi login.';
    debugPrint('AuthProvider.authStateChanges error: $error');
    notifyListeners();
  }

  Future<bool> signIn({required String email, required String password}) async {
    if (!_firebaseInitialized) {
      _errorMessage = FirebaseBootstrap.configurationHint;
      notifyListeners();
      return false;
    }

    _setLoading(true);

    try {
      final user = await _authService.signInWithEmail(
        email: email,
        password: password,
      );

      _currentUser = user;
      _errorMessage = null;
      return user != null;
    } catch (error) {
      _errorMessage = 'Gagal masuk. Periksa kembali email dan kata sandi Anda.';
      debugPrint('AuthProvider.signIn error: $error');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> registerStudent({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) async {
    if (!_firebaseInitialized) {
      _errorMessage = FirebaseBootstrap.configurationHint;
      notifyListeners();
      return false;
    }

    _setLoading(true);

    try {
      _currentUser = await _authService.registerStudent(
        name: name,
        email: email,
        password: password,
        phone: phone,
      );
      _errorMessage = null;
      return true;
    } catch (error) {
      _errorMessage = 'Registrasi gagal diproses. Silakan coba lagi.';
      debugPrint('AuthProvider.registerStudent error: $error');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> updateProfile({
    required String name,
    String? phone,
    String? nimInstitution,
  }) async {
    final user = _currentUser;

    if (user == null) {
      _errorMessage = 'Pengguna belum login.';
      notifyListeners();
      return false;
    }

    _setLoading(true);

    try {
      _currentUser = await _authService.updateUserProfile(
        uid: user.uid,
        name: name,
        phone: phone,
        nimInstitution: nimInstitution,
      );

      _errorMessage = null;
      return true;
    } catch (error) {
      _errorMessage = 'Gagal memperbarui profil. Silakan coba lagi.';
      debugPrint('AuthProvider.updateProfile error: $error');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    if (_firebaseInitialized) {
      await _authService.signOut();
    }

    ++_sessionVersion;
    _currentUser = null;
    _isLoading = false;
    _isSessionReady = true;
    _errorMessage = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
