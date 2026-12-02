import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_error_mapper.dart';
import '../../../models/court_model.dart';
import '../../../services/court_repository.dart';
import '../../../services/maps_service.dart';
import '../../../widgets/court_photo_view.dart';

class CourtDetailScreen extends StatelessWidget {
  const CourtDetailScreen({super.key, this.court});

  final CourtModel? court;

  static final NumberFormat _rupiahFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  void _shareCourtInfo(BuildContext context, CourtModel resolvedCourt, int? price) {
    HapticFeedback.lightImpact();
    final priceLabel = price != null
        ? '${_rupiahFormat.format(price)}/jam'
        : 'Sesuai jadwal pengelola';
    final summary =
        '${resolvedCourt.name}\n'
        'Alamat: ${resolvedCourt.addressDisplay}\n'
        'Jam buka: ${resolvedCourt.openingHoursLabel}\n'
        'Tarif mulai: $priceLabel\n'
        'Booking mudah via CourtMate!';
    Clipboard.setData(ClipboardData(text: summary));
    AppErrorMapper.showFeedback(
      context,
      'Info lapangan disalin! Siap dibagikan ke teman main.',
      isSuccess: true,
    );
  }

  void _openFullscreenPhoto(BuildContext context, CourtModel resolvedCourt) {
    HapticFeedback.selectionClick();
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.92),
      builder: (dialogContext) {
        return Dialog.fullscreen(
          backgroundColor: Colors.transparent,
          child: Stack(
            children: [
              Center(
                child: InteractiveViewer(
                  minScale: 1.0,
                  maxScale: 4.0,
                  child: AspectRatio(
                    aspectRatio: 16 / 10,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: CourtPhotoView(
                        imageUrl: resolvedCourt.imageUrl,
                        sportTypes: resolvedCourt.sportTypes,
                        showBottomScrim: false,
                      ),
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          resolvedCourt.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      InkWell(
                        onTap: () => Navigator.pop(dialogContext),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Icon(
                            Icons.close,
                            color: AppColors.textPrimary,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Positioned(
                left: 0,
                right: 0,
                bottom: 28,
                child: Center(
                  child: Text(
                    'Cubit layar untuk memperbesar foto',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final routeArg = ModalRoute.of(context)?.settings.arguments;
    final resolvedCourt = court ??
        (routeArg is CourtModel ? routeArg : CourtRepository.demoCourts.first);

    final isVerified = resolvedCourt.canBeBooked;
    final price = resolvedCourt.startingHourlyPrice;
    final sportText = resolvedCourt.sportTypes.isNotEmpty
        ? resolvedCourt.sportTypes.join(' · ').toUpperCase()
        : 'OLAHRAGA';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                // Header banner Stitch + Hero Foto Lapangan (Tap to Zoom) + Back + Share + Badge Status
                SizedBox(
                  height: 210,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      GestureDetector(
                        onTap: () => _openFullscreenPhoto(context, resolvedCourt),
                        child: _buildHeaderImage(resolvedCourt, isVerified),
                      ),
                      Positioned(
                        right: 14,
                        bottom: 12,
                        child: IgnorePointer(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.background.withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.zoom_out_map_rounded,
                                  size: 13,
                                  color: AppColors.primary,
                                ),
                                SizedBox(width: 5),
                                Text(
                                  'Perbesar',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      SafeArea(
                        bottom: false,
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                InkWell(
                                  onTap: () => Navigator.pop(context),
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: AppColors.surface
                                          .withValues(alpha: 0.92),
                                      borderRadius: BorderRadius.circular(12),
                                      border:
                                          Border.all(color: AppColors.border),
                                    ),
                                    child: const Icon(
                                      Icons.arrow_back,
                                      color: AppColors.textPrimary,
                                      size: 20,
                                    ),
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.background
                                            .withValues(alpha: 0.92),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                        border: Border.all(
                                          color: isVerified
                                              ? AppColors.primary
                                              : AppColors.secondary,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            isVerified
                                                ? Icons.verified
                                                : Icons.info_outline,
                                            size: 15,
                                            color: isVerified
                                                ? AppColors.primary
                                                : AppColors.secondary,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            isVerified
                                                ? 'Aktif & Terverifikasi'
                                                : 'Info Google Maps',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: isVerified
                                                  ? AppColors.primary
                                                  : AppColors.secondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Tooltip(
                                      message: 'Bagikan info lapangan',
                                      child: InkWell(
                                        onTap: () => _shareCourtInfo(
                                          context,
                                          resolvedCourt,
                                          price,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                        child: Container(
                                          width: 42,
                                          height: 42,
                                          decoration: BoxDecoration(
                                            color: AppColors.surface
                                                .withValues(alpha: 0.92),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            border: Border.all(
                                              color: AppColors.border,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.share_outlined,
                                            size: 19,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Card 1: Nama, Kategori, Alamat + Buka di Maps
                      _SectionCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              sportText,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              resolvedCourt.name,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              resolvedCourt.addressDisplay.isNotEmpty
                                  ? resolvedCourt.addressDisplay
                                  : 'Alamat belum tersedia',
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Divider(height: 1, color: AppColors.border),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  final ok = await MapsService()
                                      .openInExternalMaps(
                                        latitude: resolvedCourt.latitude,
                                        longitude: resolvedCourt.longitude,
                                        label: resolvedCourt.name,
                                      );
                                  if (!ok && context.mounted) {
                                    AppErrorMapper.showFeedback(
                                      context,
                                      'Tidak dapat membuka aplikasi peta.',
                                      isError: true,
                                    );
                                  }
                                },
                                icon: const Icon(
                                  Icons.location_on,
                                  size: 18,
                                  color: AppColors.primary,
                                ),
                                label: const Text('Buka di Maps'),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      if (!isVerified)
                        _SectionCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(
                                    Icons.info_outline,
                                    color: AppColors.secondary,
                                    size: 18,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'BELUM TERDAFTAR DI COURTMATE',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.secondary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Lokasi ini berasal dari penemuan Google Places dan belum diverifikasi pengelola di CourtMate. Pemesanan slot online belum tersedia untuk tempat ini.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        )
                      else ...[
                        // Card 2: Informasi Sewa
                        _SectionCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'INFORMASI SEWA',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              _InfoRow(
                                label: 'Jam Operasional',
                                value: resolvedCourt.openingHoursLabel,
                              ),
                              const Divider(height: 1, color: AppColors.border),
                              _InfoRow(
                                label: 'Hari Buka',
                                value: resolvedCourt.openDaysLabel,
                              ),
                              const Divider(height: 1, color: AppColors.border),
                              _InfoRow(
                                label: 'Harga per Jam',
                                value: price != null
                                    ? '${_rupiahFormat.format(price)} / jam'
                                    : 'Sesuai slot',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Card 3: Fasilitas Lapangan
                        _SectionCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'FASILITAS LAPANGAN',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (resolvedCourt.facilities.isEmpty)
                                const Text(
                                  'Belum ada data fasilitas dari pengelola.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                )
                              else
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: resolvedCourt.facilities
                                      .map((f) => _FacilityChip(label: f))
                                      .toList(),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Sticky Bottom Bar hanya jika court.canBeBooked (BR-003)
          if (isVerified)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Mulai dari',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          price != null
                              ? _rupiahFormat.format(price)
                              : 'Lihat Slot',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          Navigator.pushNamed(
                            context,
                            AppRoutes.slotSelection,
                            arguments: resolvedCourt,
                          );
                        },
                        child: const Text('Pilih Jadwal & Slot'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeaderImage(CourtModel resolvedCourt, bool isVerified) {
    final imageUrl = resolvedCourt.imageUrl?.trim();
    if (!isVerified && (imageUrl == null || imageUrl.isEmpty)) {
      return Container(
        color: AppColors.surfaceElevated,
        child: Center(
          child: Icon(
            Icons.place_outlined,
            size: 56,
            color: AppColors.secondary.withValues(alpha: 0.75),
          ),
        ),
      );
    }

    return CourtPhotoView(
      imageUrl: resolvedCourt.imageUrl,
      sportTypes: resolvedCourt.sportTypes,
      scrimOpacity: 0.28,
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FacilityChip extends StatelessWidget {
  const _FacilityChip({required this.label});

  final String label;

  IconData _iconFor(String facility) {
    final lower = facility.toLowerCase();
    if (lower.contains('parkir')) return Icons.local_parking;
    if (lower.contains('mushola') || lower.contains('masjid')) {
      return Icons.mosque;
    }
    if (lower.contains('toilet') || lower.contains('wc')) return Icons.wc;
    if (lower.contains('kantin') || lower.contains('makan')) {
      return Icons.restaurant;
    }
    if (lower.contains('wi-fi') || lower.contains('wifi')) return Icons.wifi;
    if (lower.contains('lampu')) return Icons.lightbulb_outline;
    if (lower.contains('ruang ganti') || lower.contains('locker')) {
      return Icons.checkroom_outlined;
    }
    if (lower.contains('tribun')) return Icons.stadium_outlined;
    if (lower.contains('raket') || lower.contains('sewa')) {
      return Icons.sports_tennis_outlined;
    }
    if (lower.contains('outdoor')) return Icons.wb_sunny_outlined;
    return Icons.check_circle_outline;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_iconFor(label), size: 16, color: AppColors.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
