import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../models/booking_model.dart';
import '../../../providers/booking_provider.dart';
import '../../../widgets/courtmate_pressable.dart';
import '../../booking/widgets/stitch_ui.dart';
import 'booking_detail_screen.dart';

/// Layar 4 Stitch: `CourtMate — Booking Saya` (`node_9133606343733018130`)
class BookingHistoryScreen extends StatelessWidget {
  const BookingHistoryScreen({super.key, this.showTitleHeader = true});

  final bool showTitleHeader;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BookingProvider>();
    final items = provider.filteredBookings;

    const filters = <(String, BookingStatus?)>[
      ('Semua', null),
      ('Menunggu Bayar', BookingStatus.pendingPayment),
      ('Terkonfirmasi', BookingStatus.confirmed),
      ('Selesai', BookingStatus.completed),
      ('Dibatalkan', BookingStatus.cancelled),
    ];

    return StitchScope(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Sticky Header + Pill Status Filter
          Container(
            padding: EdgeInsets.fromLTRB(
              16,
              showTitleHeader ? 16 : 12,
              16,
              12,
            ),
            decoration: const BoxDecoration(
              color: StitchTokens.background,
              border: Border(bottom: BorderSide(color: StitchTokens.border)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showTitleHeader) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Booking Saya', style: StitchTokens.h2),
                      Text(
                        '${items.length} reservasi',
                        style: StitchTokens.labelSm,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: filters.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final (label, status) = filters[index];
                      final isActive = provider.historyFilter == status;

                      return InkWell(
                        onTap: () => provider.setHistoryFilter(status),
                        borderRadius: BorderRadius.circular(
                          StitchTokens.radiusPill,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isActive
                                ? StitchTokens.primary
                                : StitchTokens.surface,
                            borderRadius: BorderRadius.circular(
                              StitchTokens.radiusPill,
                            ),
                            border: isActive
                                ? null
                                : Border.all(color: StitchTokens.border),
                          ),
                          child: Text(
                            label,
                            style: StitchTokens.labelSm.copyWith(
                              color: isActive
                                  ? StitchTokens.onPrimary
                                  : StitchTokens.textSecondary,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          // Daftar Kartu Booking
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: StitchTokens.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: StitchTokens.border),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: StitchTokens.surfaceElevated,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: StitchTokens.border),
                              ),
                              child: const Icon(
                                Icons.receipt_long_outlined,
                                color: StitchTokens.primary,
                                size: 24,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Belum ada riwayat reservasi pada filter ini.',
                              textAlign: TextAlign.center,
                              style: StitchTokens.bodyMd.copyWith(
                                color: StitchTokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : RefreshIndicator(
                    color: StitchTokens.primary,
                    backgroundColor: StitchTokens.surface,
                    onRefresh: () async {
                      HapticFeedback.lightImpact();
                      await Future<void>.delayed(
                        const Duration(milliseconds: 350),
                      );
                    },
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final booking = items[index];
                      final scheduleStr =
                          '${DateFormat('EEE, dd MMM').format(booking.startAt)} · '
                          '${CurrencyFormatter.formatSlotTimeRange(booking.startAt, booking.endAt)}';
                      final accentColor = switch (booking.bookingStatus) {
                        BookingStatus.confirmed => StitchTokens.primary,
                        BookingStatus.pendingPayment => StitchTokens.tertiary,
                        BookingStatus.completed => StitchTokens.secondary,
                        BookingStatus.cancelled ||
                        BookingStatus.paymentFailed => StitchTokens.error,
                        BookingStatus.expired => StitchTokens.textSecondary,
                      };

                      return CourtMatePressable(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () {
                          provider.setActiveBooking(booking.id);
                          Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  BookingDetailScreen(bookingId: booking.id),
                            ),
                          );
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: StitchTokens.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: StitchTokens.border),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Container(
                                  width: 4,
                                  color: accentColor,
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Flexible(
                                              child: Text(
                                                booking.id.toUpperCase(),
                                                overflow: TextOverflow.ellipsis,
                                                style: StitchTokens.labelSm,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            StitchBookingStatusBadge(
                                              status: booking.bookingStatus,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          booking.courtName ?? booking.courtId,
                                          style: StitchTokens.bodyStrong.copyWith(
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        const Divider(
                                          height: 1,
                                          color: StitchTokens.border,
                                        ),
                                        const SizedBox(height: 10),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 9,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color:
                                                    StitchTokens.surfaceElevated,
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                scheduleStr,
                                                style: StitchTokens.labelSm
                                                    .copyWith(
                                                  color:
                                                      StitchTokens.textPrimary,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              CurrencyFormatter.formatIdr(
                                                booking.amount,
                                              ),
                                              style: StitchTokens.bodyStrong
                                                  .copyWith(
                                                color: booking.bookingStatus ==
                                                        BookingStatus.cancelled
                                                    ? StitchTokens.textSecondary
                                                    : StitchTokens.primary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  ),
          ),
        ],
      ),
    );
  }
}
