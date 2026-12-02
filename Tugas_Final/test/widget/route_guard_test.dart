import 'package:courtmate/features/admin/screens/admin_route_guard.dart';
import 'package:courtmate/features/admin/screens/admin_dashboard_screen.dart';
import 'package:courtmate/features/explore/screens/explore_screen.dart';
import 'package:courtmate/features/profile/screens/edit_profile_route_guard.dart';
import 'package:courtmate/features/profile/screens/edit_profile_screen.dart';
import 'package:courtmate/models/user_model.dart';
import 'package:courtmate/providers/auth_provider.dart';
import 'package:courtmate/providers/court_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeAuthProvider extends AuthProvider {
  _FakeAuthProvider({required this.sessionReady, this.user})
    : super(listenToAuthStateChanges: false);

  final bool sessionReady;
  final UserModel? user;

  @override
  UserModel? get currentUser => user;

  @override
  bool get isAuthenticated => user != null;

  @override
  bool get isAdmin => user?.isAdmin ?? false;

  @override
  bool get isSessionReady => sessionReady;
}

class _FakeCourtProvider extends CourtProvider {
  @override
  Future<void> initializeDiscovery() async {}
}

UserModel _makeUser({required UserRole role}) {
  final now = DateTime(2026, 12, 2);

  return UserModel(
    uid: 'test-user',
    name: 'Test User',
    email: 'test@example.com',
    phone: '081234567890',
    nimInstitution: '123456',
    role: role,
    createdAt: now,
    updatedAt: now,
  );
}

Widget _buildGuardApp({required AuthProvider auth, required Widget guard}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: auth),
      ChangeNotifierProvider<CourtProvider>(
        create: (_) => _FakeCourtProvider(),
      ),
    ],
    child: MaterialApp(home: guard),
  );
}

void main() {
  group('Y-05 — Admin Route Guard', () {
    testWidgets('RG-01: loading session menampilkan loading indicator', (
      tester,
    ) async {
      final auth = _FakeAuthProvider(sessionReady: false);

      await tester.pumpWidget(
        _buildGuardApp(auth: auth, guard: const AdminRouteGuard()),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(AdminDashboardScreen), findsNothing);
    });

    testWidgets('RG-02: guest ditolak dari halaman admin', (tester) async {
      final auth = _FakeAuthProvider(sessionReady: true);

      await tester.pumpWidget(
        _buildGuardApp(auth: auth, guard: const AdminRouteGuard()),
      );

      expect(find.byType(HomeShellScreen), findsOneWidget);
      expect(find.byType(AdminDashboardScreen), findsNothing);
    });

    testWidgets('RG-03: student ditolak dari halaman admin', (tester) async {
      final auth = _FakeAuthProvider(
        sessionReady: true,
        user: _makeUser(role: UserRole.student),
      );

      await tester.pumpWidget(
        _buildGuardApp(auth: auth, guard: const AdminRouteGuard()),
      );

      expect(find.byType(HomeShellScreen), findsOneWidget);
      expect(find.byType(AdminDashboardScreen), findsNothing);
    });

    testWidgets('RG-04: admin mendapatkan akses ke dashboard', (tester) async {
      final auth = _FakeAuthProvider(
        sessionReady: true,
        user: _makeUser(role: UserRole.admin),
      );

      await tester.pumpWidget(
        _buildGuardApp(
          auth: auth,
          guard: const AdminRouteGuard(
            adminScreen: Text('Admin Dashboard Test'),
          ),
        ),
      );

      expect(find.text('Admin Dashboard Test'), findsOneWidget);
      expect(find.byType(HomeShellScreen), findsNothing);
    });

    group('Y-05 — Edit Profile Route Guard', () {
      testWidgets('RG-05: loading session menampilkan loading indicator', (
        tester,
      ) async {
        final auth = _FakeAuthProvider(sessionReady: false);

        await tester.pumpWidget(
          _buildGuardApp(auth: auth, guard: const EditProfileRouteGuard()),
        );

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.byType(EditProfileScreen), findsNothing);
      });

      testWidgets('RG-06: guest diarahkan ke HomeShell', (tester) async {
        final auth = _FakeAuthProvider(sessionReady: true);

        await tester.pumpWidget(
          _buildGuardApp(auth: auth, guard: const EditProfileRouteGuard()),
        );

        expect(find.byType(HomeShellScreen), findsOneWidget);
        expect(find.byType(EditProfileScreen), findsNothing);
      });

      testWidgets('RG-07: student dapat mengakses Edit Profile', (
        tester,
      ) async {
        final auth = _FakeAuthProvider(
          sessionReady: true,
          user: _makeUser(role: UserRole.student),
        );

        await tester.pumpWidget(
          _buildGuardApp(auth: auth, guard: const EditProfileRouteGuard()),
        );

        expect(find.byType(EditProfileScreen), findsOneWidget);
      });

      testWidgets('RG-08: admin dapat mengakses Edit Profile', (tester) async {
        final auth = _FakeAuthProvider(
          sessionReady: true,
          user: _makeUser(role: UserRole.admin),
        );

        await tester.pumpWidget(
          _buildGuardApp(auth: auth, guard: const EditProfileRouteGuard()),
        );

        expect(find.byType(EditProfileScreen), findsOneWidget);
      });
    });
  });
}
