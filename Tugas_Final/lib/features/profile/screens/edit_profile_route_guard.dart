import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../providers/auth_provider.dart';
import '../../explore/screens/explore_screen.dart';
import 'edit_profile_screen.dart';

class EditProfileRouteGuard extends StatelessWidget {
  const EditProfileRouteGuard({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.isSessionReady) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(
            color: AppColors.primary,
          ),
        ),
      );
    }

    if (!auth.isAuthenticated) {
      return const HomeShellScreen();
    }

    return const EditProfileScreen();
  }
}
