import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter_test/flutter_test.dart';

import 'package:courtmate/models/user_model.dart';
import 'package:courtmate/providers/auth_provider.dart';
import 'package:courtmate/services/auth_service.dart';
import 'package:courtmate/services/firebase_bootstrap.dart';

class _FakeFirebaseUser implements User {
  _FakeFirebaseUser(this.uid);

  @override
  final String uid;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuthService extends AuthService {
  _FakeAuthService() : super();

  final authController = StreamController<User?>.broadcast();

  Future<UserModel?> Function(String email, String password)? signInHandler;
  Future<UserModel> Function(
    String name,
    String email,
    String password,
    String? phone,
  )?
  registerHandler;
  Future<UserModel> Function(
    String uid,
    String name,
    String? phone,
    String? nimInstitution,
  )?
  updateProfileHandler;
  Future<UserModel?> Function(String uid)? profileHandler;

  int signInCalls = 0;
  int registerCalls = 0;
  int updateProfileCalls = 0;
  int fetchProfileCalls = 0;
  int signOutCalls = 0;

  @override
  Stream<User?> get authStateChanges => authController.stream;

  @override
  Future<UserModel?> signInWithEmail({
    required String email,
    required String password,
  }) {
    signInCalls++;
    final handler = signInHandler;
    if (handler != null) return handler(email, password);
    return Future.value(_profile());
  }

  @override
  Future<UserModel> registerStudent({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) {
    registerCalls++;
    final handler = registerHandler;
    if (handler != null) return handler(name, email, password, phone);
    return Future.value(_profile());
  }

  @override
  Future<UserModel> updateUserProfile({
    required String uid,
    required String name,
    String? phone,
    String? nimInstitution,
  }) {
    updateProfileCalls++;
    final handler = updateProfileHandler;
    if (handler != null) {
      return handler(uid, name, phone, nimInstitution);
    }
    return Future.value(_profile(uid: uid));
  }

  @override
  Future<UserModel?> fetchUserProfile(String uid) {
    fetchProfileCalls++;
    final handler = profileHandler;
    if (handler != null) return handler(uid);
    return Future.value(null);
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
  }

  Future<void> close() => authController.close();
}

UserModel _profile({
  String uid = 'user-001',
  UserRole role = UserRole.student,
}) {
  final now = DateTime(2026, 12, 2);

  return UserModel(
    uid: uid,
    name: 'Test User',
    email: 'test@example.com',
    role: role,
    isActive: true,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('AuthProvider — Session Restoration (Y-02)', () {
    late _FakeAuthService service;
    late AuthProvider provider;

    setUp(() {
      service = _FakeAuthService();
      provider = AuthProvider(
        authService: service,
        listenToAuthStateChanges: true,
      );
    });

    tearDown(() async {
      provider.dispose();
      await service.close();
    });

    test('YT-01: initial state waits for auth session', () {
      expect(provider.isSessionReady, isFalse);
      expect(provider.isLoading, isFalse);
      expect(provider.isAuthenticated, isFalse);
      expect(provider.currentUser, isNull);
    });

    test('YT-02: null auth event resolves session as guest', () async {
      service.authController.add(null);
      await Future<void>.delayed(Duration.zero);

      expect(provider.isSessionReady, isTrue);
      expect(provider.isLoading, isFalse);
      expect(provider.isAuthenticated, isFalse);
      expect(provider.currentUser, isNull);
      expect(provider.errorMessage, isNull);
    });

    test('YT-03: restores student profile from auth event', () async {
      service.profileHandler = (uid) async => _profile(uid: uid);

      service.authController.add(_FakeFirebaseUser('student-001'));
      await Future<void>.delayed(Duration.zero);

      expect(service.fetchProfileCalls, 1);
      expect(provider.isSessionReady, isTrue);
      expect(provider.isLoading, isFalse);
      expect(provider.isAuthenticated, isTrue);
      expect(provider.currentUser?.uid, 'student-001');
      expect(provider.isAdmin, isFalse);
      expect(provider.errorMessage, isNull);
    });

    test('YT-04: restores admin profile and admin role', () async {
      service.profileHandler = (uid) async =>
          _profile(uid: uid, role: UserRole.admin);

      service.authController.add(_FakeFirebaseUser('admin-001'));
      await Future<void>.delayed(Duration.zero);

      expect(provider.isSessionReady, isTrue);
      expect(provider.isAuthenticated, isTrue);
      expect(provider.isAdmin, isTrue);
      expect(provider.currentUser?.role, UserRole.admin);
    });

    test('YT-05: missing profile does not authenticate user', () async {
      service.profileHandler = (_) async => null;

      service.authController.add(_FakeFirebaseUser('missing-001'));
      await Future<void>.delayed(Duration.zero);

      expect(provider.isSessionReady, isTrue);
      expect(provider.isLoading, isFalse);
      expect(provider.isAuthenticated, isFalse);
      expect(provider.currentUser, isNull);
      expect(provider.errorMessage, 'Profil pengguna tidak ditemukan.');
    });

    test('YT-06: profile fetch error resolves session safely', () async {
      service.profileHandler = (_) async {
        throw Exception('Firestore unavailable');
      };

      service.authController.add(_FakeFirebaseUser('error-001'));
      await Future<void>.delayed(Duration.zero);

      expect(provider.isSessionReady, isTrue);
      expect(provider.isLoading, isFalse);
      expect(provider.isAuthenticated, isFalse);
      expect(provider.currentUser, isNull);
      expect(provider.errorMessage, 'Gagal memuat profil pengguna.');
    });

    test('YT-07: auth stream error resolves session safely', () async {
      service.authController.addError(Exception('Auth stream failure'));
      await Future<void>.delayed(Duration.zero);

      expect(provider.isSessionReady, isTrue);
      expect(provider.isLoading, isFalse);
      expect(provider.isAuthenticated, isFalse);
      expect(provider.currentUser, isNull);
      expect(provider.errorMessage, 'Gagal memeriksa sesi login.');
    });

    test(
      'YT-08: stale profile restore cannot override newer guest state',
      () async {
        final completer = Completer<UserModel?>();

        service.profileHandler = (_) => completer.future;

        service.authController.add(_FakeFirebaseUser('old-session'));
        await Future<void>.delayed(Duration.zero);

        expect(provider.isSessionReady, isFalse);
        expect(provider.isLoading, isTrue);

        service.authController.add(null);
        await Future<void>.delayed(Duration.zero);

        expect(provider.isSessionReady, isTrue);
        expect(provider.isAuthenticated, isFalse);
        expect(provider.currentUser, isNull);

        completer.complete(_profile(uid: 'old-session'));
        await Future<void>.delayed(Duration.zero);

        expect(provider.isSessionReady, isTrue);
        expect(provider.isLoading, isFalse);
        expect(provider.isAuthenticated, isFalse);
        expect(provider.currentUser, isNull);
      },
    );
  });

  group('AuthProvider — Authentication (Y-01)', () {
    late _FakeAuthService service;
    late AuthProvider provider;

    setUp(() {
      service = _FakeAuthService();
      provider = AuthProvider(
        authService: service,
        listenToAuthStateChanges: false,
        firebaseInitialized: true,
      );
    });

    tearDown(() async {
      provider.dispose();
      await service.close();
    });

    test('SI-01: sign-in succeeds and stores user profile', () async {
      service.signInHandler = (_, _) async => _profile(uid: 'login-001');

      final result = await provider.signIn(
        email: 'test@example.com',
        password: 'password123',
      );

      expect(result, isTrue);
      expect(service.signInCalls, 1);
      expect(provider.isAuthenticated, isTrue);
      expect(provider.currentUser?.uid, 'login-001');
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, isNull);
    });

    test('SI-02: sign-in exception returns failure safely', () async {
      service.signInHandler = (_, _) async {
        throw Exception('Invalid credentials');
      };

      final result = await provider.signIn(
        email: 'test@example.com',
        password: 'wrong-password',
      );

      expect(result, isFalse);
      expect(provider.isAuthenticated, isFalse);
      expect(provider.currentUser, isNull);
      expect(provider.isLoading, isFalse);
      expect(
        provider.errorMessage,
        'Gagal masuk. Periksa kembali email dan kata sandi Anda.',
      );
    });

    test('SI-03: sign-in null profile returns failure', () async {
      service.signInHandler = (_, _) async => null;

      final result = await provider.signIn(
        email: 'test@example.com',
        password: 'password123',
      );

      expect(result, isFalse);
      expect(provider.isAuthenticated, isFalse);
      expect(provider.currentUser, isNull);
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, isNull);
    });

    test('SI-04: sign-in blocked when Firebase is not initialized', () async {
      provider.dispose();

      provider = AuthProvider(
        authService: service,
        listenToAuthStateChanges: false,
        firebaseInitialized: false,
      );

      final result = await provider.signIn(
        email: 'test@example.com',
        password: 'password123',
      );

      expect(result, isFalse);
      expect(service.signInCalls, 0);
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, FirebaseBootstrap.configurationHint);
    });

    test('SI-05: loading state remains active during sign-in', () async {
      final completer = Completer<UserModel?>();

      service.signInHandler = (_, _) => completer.future;

      final future = provider.signIn(
        email: 'test@example.com',
        password: 'password123',
      );

      expect(provider.isLoading, isTrue);

      completer.complete(_profile(uid: 'loading-001'));

      final result = await future;

      expect(result, isTrue);
      expect(provider.isLoading, isFalse);
      expect(provider.currentUser?.uid, 'loading-001');
    });
  });

  group('AuthProvider — Registration (Y-01)', () {
    late _FakeAuthService service;
    late AuthProvider provider;

    setUp(() {
      service = _FakeAuthService();
      provider = AuthProvider(
        authService: service,
        listenToAuthStateChanges: false,
        firebaseInitialized: true,
      );
    });

    tearDown(() async {
      provider.dispose();
      await service.close();
    });

    test('REG-01: registration succeeds and stores user profile', () async {
      service.registerHandler = (name, email, password, phone) async {
        return _profile(uid: 'register-001');
      };

      final result = await provider.registerStudent(
        name: 'Test Student',
        email: 'student@example.com',
        password: 'password123',
        phone: '081234567890',
      );

      expect(result, isTrue);
      expect(service.registerCalls, 1);
      expect(provider.isAuthenticated, isTrue);
      expect(provider.currentUser?.uid, 'register-001');
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, isNull);
    });

    test('REG-02: registration exception returns failure safely', () async {
      service.registerHandler = (_, _, _, _) async {
        throw Exception('Registration failed');
      };

      final result = await provider.registerStudent(
        name: 'Test Student',
        email: 'student@example.com',
        password: 'password123',
      );

      expect(result, isFalse);
      expect(service.registerCalls, 1);
      expect(provider.isAuthenticated, isFalse);
      expect(provider.currentUser, isNull);
      expect(provider.isLoading, isFalse);
      expect(
        provider.errorMessage,
        'Registrasi gagal diproses. Silakan coba lagi.',
      );
    });

    test(
      'REG-03: registration blocked when Firebase is not initialized',
      () async {
        provider.dispose();

        provider = AuthProvider(
          authService: service,
          listenToAuthStateChanges: false,
          firebaseInitialized: false,
        );

        final result = await provider.registerStudent(
          name: 'Test Student',
          email: 'student@example.com',
          password: 'password123',
        );

        expect(result, isFalse);
        expect(service.registerCalls, 0);
        expect(provider.isAuthenticated, isFalse);
        expect(provider.isLoading, isFalse);
        expect(provider.errorMessage, FirebaseBootstrap.configurationHint);
      },
    );

    test('REG-04: loading state remains active during registration', () async {
      final completer = Completer<UserModel>();

      service.registerHandler = (_, _, _, _) => completer.future;

      final future = provider.registerStudent(
        name: 'Test Student',
        email: 'student@example.com',
        password: 'password123',
      );

      expect(provider.isLoading, isTrue);

      completer.complete(_profile(uid: 'register-loading-001'));

      final result = await future;

      expect(result, isTrue);
      expect(provider.isLoading, isFalse);
      expect(provider.currentUser?.uid, 'register-loading-001');
    });
  });

  group('AuthProvider — Update Profile (Y-01)', () {
    late _FakeAuthService service;
    late AuthProvider provider;

    setUp(() {
      service = _FakeAuthService();
      provider = AuthProvider(
        authService: service,
        listenToAuthStateChanges: false,
        firebaseInitialized: true,
      );
    });

    tearDown(() async {
      provider.dispose();
      await service.close();
    });

    test('UP-01: profile update succeeds and stores updated profile', () async {
      service.signInHandler = (_, _) async => _profile(uid: 'update-001');

      await provider.signIn(email: 'test@example.com', password: 'password123');

      service.updateProfileHandler = (uid, name, phone, nimInstitution) async {
        expect(uid, 'update-001');
        expect(name, 'Updated Student');
        expect(phone, '081234567890');
        expect(nimInstitution, '123456789');

        return _profile(uid: uid);
      };

      final result = await provider.updateProfile(
        name: 'Updated Student',
        phone: '081234567890',
        nimInstitution: '123456789',
      );

      expect(result, isTrue);
      expect(service.updateProfileCalls, 1);
      expect(provider.isAuthenticated, isTrue);
      expect(provider.currentUser?.uid, 'update-001');
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, isNull);
    });

    test('UP-02: profile update exception returns failure safely', () async {
      service.signInHandler = (_, _) async => _profile(uid: 'update-002');

      await provider.signIn(email: 'test@example.com', password: 'password123');

      service.updateProfileHandler = (_, _, _, _) async {
        throw Exception('Profile update failed');
      };

      final result = await provider.updateProfile(name: 'Updated Student');

      expect(result, isFalse);
      expect(service.updateProfileCalls, 1);
      expect(provider.isAuthenticated, isTrue);
      expect(provider.currentUser?.uid, 'update-002');
      expect(provider.isLoading, isFalse);
      expect(
        provider.errorMessage,
        'Gagal memperbarui profil. Silakan coba lagi.',
      );
    });

    test('UP-03: profile update blocked when user is not logged in', () async {
      final result = await provider.updateProfile(
        name: 'Updated Student',
        phone: '081234567890',
      );

      expect(result, isFalse);
      expect(service.updateProfileCalls, 0);
      expect(provider.isAuthenticated, isFalse);
      expect(provider.currentUser, isNull);
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, 'Pengguna belum login.');
    });

    test('UP-04: loading state remains active during profile update', () async {
      service.signInHandler = (_, _) async => _profile(uid: 'update-004');

      await provider.signIn(email: 'test@example.com', password: 'password123');

      final completer = Completer<UserModel>();

      service.updateProfileHandler = (_, _, _, _) => completer.future;

      final future = provider.updateProfile(
        name: 'Updated Student',
        phone: '081234567890',
      );

      expect(provider.isLoading, isTrue);

      completer.complete(_profile(uid: 'update-004'));

      final result = await future;

      expect(result, isTrue);
      expect(provider.isLoading, isFalse);
      expect(provider.currentUser?.uid, 'update-004');
    });
  });

  group('AuthProvider — Sign Out (Y-01)', () {
    late _FakeAuthService service;
    late AuthProvider provider;

    setUp(() {
      service = _FakeAuthService();
      provider = AuthProvider(
        authService: service,
        listenToAuthStateChanges: false,
        firebaseInitialized: true,
      );
    });

    tearDown(() async {
      provider.dispose();
      await service.close();
    });

    test('SO-01: sign-out clears authenticated session', () async {
      service.signInHandler = (_, _) async => _profile(uid: 'logout-001');

      await provider.signIn(email: 'test@example.com', password: 'password123');

      expect(provider.isAuthenticated, isTrue);

      await provider.signOut();

      expect(service.signOutCalls, 1);
      expect(provider.isAuthenticated, isFalse);
      expect(provider.currentUser, isNull);
      expect(provider.isSessionReady, isTrue);
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, isNull);
    });

    test(
      'SO-02: sign-out skips Firebase service when not initialized',
      () async {
        provider.dispose();

        provider = AuthProvider(
          authService: service,
          listenToAuthStateChanges: false,
          firebaseInitialized: false,
        );

        await provider.signOut();

        expect(service.signOutCalls, 0);
        expect(provider.isAuthenticated, isFalse);
        expect(provider.currentUser, isNull);
        expect(provider.isSessionReady, isTrue);
        expect(provider.isLoading, isFalse);
        expect(provider.errorMessage, isNull);
      },
    );

    test('SO-03: sign-out safely clears guest state', () async {
      await provider.signOut();

      expect(service.signOutCalls, 1);
      expect(provider.isAuthenticated, isFalse);
      expect(provider.currentUser, isNull);
      expect(provider.isSessionReady, isTrue);
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, isNull);
    });
  });
}
