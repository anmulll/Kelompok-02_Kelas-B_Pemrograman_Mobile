import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/auth_provider.dart';
import '../../explore/screens/explore_screen.dart';
import 'admin_dashboard_screen.dart';

class AdminRouteGuard extends StatelessWidget {
  const AdminRouteGuard({
    super.key,
    this.adminScreen = const AdminDashboardScreen(),
  });

  final Widget adminScreen;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.isSessionReady) {
      return const Scaffold(
        backgroundColor: Color(0xFF0B0B0C),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFFC3F53C)),
        ),
      );
    }

    if (!auth.isAdmin) {
      return const HomeShellScreen();
    }

    return adminScreen;
  }
}
