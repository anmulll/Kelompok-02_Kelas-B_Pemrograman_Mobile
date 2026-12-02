import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../widgets/courtmate_brand_mark.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  late final Animation<double> _circlePosition;
  late final Animation<double> _circleBurst;
  late final Animation<double> _burstOpacity;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _logoScale;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3500),
    );

    // Circle bergerak dari bawah menuju tengah.
    _circlePosition = Tween<double>(begin: 1.35, end: 0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.40, curve: Curves.easeOutCubic),
      ),
    );

    // Circle meledak / membesar di tengah.
    _circleBurst = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.38, 0.70, curve: Curves.easeOutExpo),
    );

    // Circle menghilang setelah ledakan.
    _burstOpacity = Tween<double>(begin: 1, end: 0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.70, 0.84, curve: Curves.easeIn),
      ),
    );

    // Logo muncul.
    _logoOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.65, 0.83, curve: Curves.easeOut),
    );

    _logoScale = Tween<double>(begin: 0.75, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.65, 0.86, curve: Curves.easeOutBack),
      ),
    );

    _startSplash();
  }

  Future<void> _startSplash() async {
    await _controller.forward();

    if (!mounted) return;

    Navigator.pushReplacementNamed(context, AppRoutes.authGate);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SizedBox.expand(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final screenSize = MediaQuery.sizeOf(context);
            final maxDimension = math.max(screenSize.width, screenSize.height);

            // Ukuran circle cukup besar untuk menutupi seluruh layar.
            final burstScale = (maxDimension * 1.8) / 32;

            return Stack(
              alignment: Alignment.center,
              children: [
                // Background.
                const Positioned.fill(
                  child: ColoredBox(color: AppColors.background),
                ),

                // Circle yang bergerak dan meledak.
                Align(
                  alignment: Alignment(0, _circlePosition.value),
                  child: Opacity(
                    opacity: _burstOpacity.value,
                    child: Transform.scale(
                      scale: 1 + (_circleBurst.value * burstScale),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ),

                // Logo selalu berada tepat di tengah layar.
                Center(
                  child: Opacity(
                    opacity: _logoOpacity.value,
                    child: Transform.scale(
                      scale: _logoScale.value,
                      child: const _CourtMateLogo(),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CourtMateLogo extends StatelessWidget {
  const _CourtMateLogo();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CourtMateBrandMark(size: 48, borderRadius: 12),
        SizedBox(height: 12),
        Text(
          'CourtMate',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.5,
          ),
        ),
        SizedBox(height: 6),
        Text(
          'BOOKING LAPANGAN OLAHRAGA',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w500,
            letterSpacing: 1.4,
          ),
        ),
      ],
    );
  }
}
