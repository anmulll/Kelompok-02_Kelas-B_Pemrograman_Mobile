import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/booking_model.dart';
import '../../../models/invitation_model.dart';

/// Token desain resmi proyek CourtMate yang langsung mengacu pada `AppColors`
/// agar seluruh modul Customer dan Admin memakai satu design system tunggal.
class StitchTokens {
  StitchTokens._();

  // Colors (terpusat dari AppColors)
  static const Color primary = AppColors.primary;
  static const Color primaryHover = AppColors.primaryHover;
  static const Color onPrimary = AppColors.onPrimary;
  static const Color secondary = AppColors.secondary;
  static const Color tertiary = AppColors.tertiary;
  static const Color background = AppColors.background;
  static const Color surface = AppColors.surface;
  static const Color surfaceElevated = AppColors.surfaceElevated;
  static const Color textPrimary = AppColors.textPrimary;
  static const Color textSecondary = AppColors.textSecondary;
  static const Color textMuted = AppColors.textMuted;
  static const Color border = AppColors.border;
  static const Color borderHover = AppColors.borderHover;
  static const Color success = AppColors.success;
  static const Color warning = AppColors.warning;
  static const Color error = AppColors.error;

  // Radii
  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 20;
  static const double radiusPill = 9999;

  // Typography Styles (Inter / Tabular Figures)
  static const TextStyle h2 = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: -0.2,
    color: textPrimary,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const TextStyle bodyMd = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: textPrimary,
  );

  static const TextStyle bodyStrong = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.4,
    color: textPrimary,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const TextStyle labelSm = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0.4,
    color: textSecondary,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static ThemeData scopedDarkTheme(BuildContext context) {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      colorScheme: const ColorScheme.dark(
        primary: primary,
        onPrimary: onPrimary,
        secondary: secondary,
        tertiary: tertiary,
        surface: surface,
        onSurface: textPrimary,
        error: error,
        outline: border,
      ),
      dividerColor: border,
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceElevated,
        contentTextStyle: bodyMd,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          side: const BorderSide(color: border),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

/// Pembungkus tema gelap Stitch terisolasi agar tampilan modul Anmul
/// 100% sesuai desain Stitch tanpa memengaruhi layar anggota tim lain.
class StitchScope extends StatelessWidget {
  const StitchScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: StitchTokens.scopedDarkTheme(context),
      child: DefaultTextStyle(
        style: StitchTokens.bodyMd,
        child: ColoredBox(
          color: StitchTokens.background,
          child: child,
        ),
      ),
    );
  }
}

class StitchHeaderBar extends StatelessWidget {
  const StitchHeaderBar({
    super.key,
    required this.title,
    this.subtitle,
    this.leadingIcon = Icons.arrow_back,
    this.onLeadingTap,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final IconData leadingIcon;
  final VoidCallback? onLeadingTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: StitchTokens.background,
        border: Border(bottom: BorderSide(color: StitchTokens.border)),
      ),
      child: Row(
        children: [
          if (onLeadingTap != null) ...[
            InkWell(
              onTap: onLeadingTap,
              borderRadius: BorderRadius.circular(StitchTokens.radiusMd),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: StitchTokens.surface,
                  borderRadius: BorderRadius.circular(StitchTokens.radiusMd),
                  border: Border.all(color: StitchTokens.border),
                ),
                child: Icon(
                  leadingIcon,
                  size: 20,
                  color: StitchTokens.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: subtitle == null
                      ? StitchTokens.h2
                      : StitchTokens.bodyStrong,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: StitchTokens.labelSm),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class StitchCard extends StatelessWidget {
  const StitchCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.backgroundColor = StitchTokens.surface,
    this.borderColor = StitchTokens.border,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color backgroundColor;
  final Color borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(StitchTokens.radiusLg),
        border: Border.all(color: borderColor),
      ),
      child: child,
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(StitchTokens.radiusLg),
        child: content,
      ),
    );
  }
}

class StitchPrimaryButton extends StatelessWidget {
  const StitchPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;

    return Material(
      color: enabled ? StitchTokens.primary : StitchTokens.surfaceElevated,
      borderRadius: BorderRadius.circular(StitchTokens.radiusMd),
      child: InkWell(
        onTap: enabled ? onPressed : null,
        borderRadius: BorderRadius.circular(StitchTokens.radiusMd),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          alignment: Alignment.center,
          child: isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: StitchTokens.onPrimary,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      Icon(
                        icon,
                        size: 18,
                        color: enabled
                            ? StitchTokens.onPrimary
                            : StitchTokens.textMuted,
                      ),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: StitchTokens.bodyStrong.copyWith(
                          color: enabled
                              ? StitchTokens.onPrimary
                              : StitchTokens.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class StitchSecondaryButton extends StatelessWidget {
  const StitchSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.borderColor = StitchTokens.border,
    this.textColor = StitchTokens.textPrimary,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color borderColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: StitchTokens.surfaceElevated,
      borderRadius: BorderRadius.circular(StitchTokens.radiusMd),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(StitchTokens.radiusMd),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(StitchTokens.radiusMd),
            border: Border.all(color: borderColor),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: textColor),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  style: StitchTokens.bodyStrong.copyWith(color: textColor),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StitchBookingStatusBadge extends StatelessWidget {
  const StitchBookingStatusBadge({super.key, required this.status});

  final BookingStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, bg, border, fg) = switch (status) {
      BookingStatus.confirmed => (
        'Terkonfirmasi',
        StitchTokens.primary.withValues(alpha: 0.15),
        Colors.transparent,
        StitchTokens.primary,
      ),
      BookingStatus.pendingPayment => (
        'Menunggu Pembayaran',
        StitchTokens.surfaceElevated,
        StitchTokens.tertiary,
        StitchTokens.tertiary,
      ),
      BookingStatus.completed => (
        'Selesai',
        StitchTokens.surfaceElevated,
        StitchTokens.secondary,
        StitchTokens.secondary,
      ),
      BookingStatus.cancelled => (
        'Dibatalkan',
        StitchTokens.surfaceElevated,
        StitchTokens.error,
        StitchTokens.error,
      ),
      BookingStatus.paymentFailed => (
        'Gagal',
        StitchTokens.surfaceElevated,
        StitchTokens.error,
        StitchTokens.error,
      ),
      BookingStatus.expired => (
        'Kedaluwarsa',
        StitchTokens.surfaceElevated,
        StitchTokens.border,
        StitchTokens.textSecondary,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(StitchTokens.radiusPill),
        border: border == Colors.transparent ? null : Border.all(color: border),
      ),
      child: Text(label, style: StitchTokens.labelSm.copyWith(color: fg)),
    );
  }
}

class StitchInvitationBadge extends StatelessWidget {
  const StitchInvitationBadge({super.key, required this.status});

  final InvitationStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = switch (status) {
      InvitationStatus.pending => (
        'Menunggu',
        StitchTokens.warning.withValues(alpha: 0.15),
        StitchTokens.warning,
      ),
      InvitationStatus.accepted => (
        'Diterima',
        StitchTokens.primary.withValues(alpha: 0.15),
        StitchTokens.primary,
      ),
      InvitationStatus.rejected => (
        'Ditolak',
        StitchTokens.error.withValues(alpha: 0.15),
        StitchTokens.error,
      ),
      InvitationStatus.cancelled => (
        'Dibatalkan',
        StitchTokens.surfaceElevated,
        StitchTokens.textSecondary,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(StitchTokens.radiusPill),
      ),
      child: Text(label, style: StitchTokens.labelSm.copyWith(color: fg)),
    );
  }
}

/// Indikator progres alur booking (1: Pilih Slot, 2: Ringkasan, 3: Pembayaran).
class StitchBookingStepIndicator extends StatelessWidget {
  const StitchBookingStepIndicator({super.key, required this.currentStep});

  final int currentStep;

  @override
  Widget build(BuildContext context) {
    const steps = [
      (1, 'Pilih Slot'),
      (2, 'Ringkasan'),
      (3, 'Pembayaran'),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: StitchTokens.surface,
        borderRadius: BorderRadius.circular(StitchTokens.radiusMd),
        border: Border.all(color: StitchTokens.border),
      ),
      child: Row(
        children: [
          for (int i = 0; i < steps.length; i++) ...[
            Expanded(
              child: _StepNode(
                number: steps[i].$1,
                label: steps[i].$2,
                isActive: steps[i].$1 == currentStep,
                isCompleted: steps[i].$1 < currentStep,
              ),
            ),
            if (i < steps.length - 1)
              Expanded(
                flex: 0,
                child: Container(
                  width: 16,
                  height: 1.5,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  color: steps[i].$1 < currentStep
                      ? StitchTokens.primary
                      : StitchTokens.border,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _StepNode extends StatelessWidget {
  const _StepNode({
    required this.number,
    required this.label,
    required this.isActive,
    required this.isCompleted,
  });

  final int number;
  final String label;
  final bool isActive;
  final bool isCompleted;

  @override
  Widget build(BuildContext context) {
    final highlight = isActive || isCompleted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: highlight ? StitchTokens.primary : StitchTokens.surfaceElevated,
            shape: BoxShape.circle,
            border: Border.all(
              color: highlight ? StitchTokens.primary : StitchTokens.border,
            ),
          ),
          child: Center(
            child: isCompleted
                ? const Icon(
                    Icons.check,
                    size: 12,
                    color: StitchTokens.onPrimary,
                  )
                : Text(
                    '$number',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: isActive
                          ? StitchTokens.onPrimary
                          : StitchTokens.textSecondary,
                    ),
                  ),
          ),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
              color: isActive
                  ? StitchTokens.textPrimary
                  : isCompleted
                      ? StitchTokens.primary
                      : StitchTokens.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

/// Garis pemisah bergaya sobekan e-ticket untuk kartu detail booking.
class StitchTicketDivider extends StatelessWidget {
  const StitchTicketDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const dashWidth = 5.0;
          const dashSpace = 4.0;
          final count =
              (constraints.maxWidth / (dashWidth + dashSpace)).floor().clamp(1, 100);
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(
              count,
              (_) => Container(
                width: dashWidth,
                height: 1.2,
                color: StitchTokens.borderHover,
              ),
            ),
          );
        },
      ),
    );
  }
}
