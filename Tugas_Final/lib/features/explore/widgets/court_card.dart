import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/court_model.dart';
import '../../../widgets/court_photo_view.dart';
import '../../../widgets/courtmate_pressable.dart';

class CourtCard extends StatelessWidget {
  const CourtCard({
    super.key,
    required this.court,
    this.distanceKm,
    required this.onTap,
  });

  final CourtModel court;
  final double? distanceKm;
  final VoidCallback onTap;

  static final NumberFormat _rupiahFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  Widget build(BuildContext context) {
    final isVerified = court.canBeBooked;
    final sportText = court.sportTypes.isNotEmpty
        ? court.sportTypes.join(', ').toUpperCase()
        : 'OLAHRAGA';
    final distanceText = distanceKm != null
        ? ' · ${distanceKm!.toStringAsFixed(1).replaceAll('.', ',')} km'
        : '';
    final price = court.startingHourlyPrice;

    return CourtMatePressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildBanner(
              isVerified: isVerified,
              sportDistanceLabel: '$sportText$distanceText',
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    court.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (court.addressDisplay.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            court.addressDisplay,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  const Divider(height: 1, color: AppColors.border),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isVerified ? 'Mulai dari' : 'Sumber lokasi',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isVerified && price != null
                                  ? '${_rupiahFormat.format(price)}/jam'
                                  : isVerified
                                      ? 'Lihat jadwal & harga'
                                      : 'Belum terdaftar booking',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                color: isVerified
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (isVerified)
                        FilledButton(
                          onPressed: onTap,
                          child: const Text('Pesan'),
                        )
                      else
                        OutlinedButton(
                          onPressed: onTap,
                          child: const Text('Lihat Info'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBanner({
    required bool isVerified,
    required String sportDistanceLabel,
  }) {
    final trimmed = court.imageUrl?.trim();
    final Widget background = (!isVerified && (trimmed == null || trimmed.isEmpty))
        ? Container(
            color: AppColors.surfaceElevated,
            child: Center(
              child: Icon(
                Icons.place_outlined,
                size: 40,
                color: AppColors.secondary.withValues(alpha: 0.8),
              ),
            ),
          )
        : CourtPhotoView(
            imageUrl: court.imageUrl,
            sportTypes: court.sportTypes,
            scrimOpacity: 0.24,
          );

    return SizedBox(
      height: 108,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          background,
          Positioned(
            top: 10,
            right: 10,
            child: _StatusPill(isVerified: isVerified),
          ),
          Positioned(
            left: 10,
            bottom: 10,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 220),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.background.withValues(alpha: 0.86),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                sportDistanceLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.4,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.isVerified});

  final bool isVerified;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: isVerified ? AppColors.primary : AppColors.secondary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            isVerified ? 'Terdaftar CourtMate' : 'Info Google Maps',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: isVerified ? AppColors.primary : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
