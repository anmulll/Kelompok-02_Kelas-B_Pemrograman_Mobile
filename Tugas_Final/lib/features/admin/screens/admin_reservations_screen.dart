import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_error_mapper.dart';
import '../../../models/booking_model.dart';
import '../../../models/court_model.dart';
import '../../../services/court_repository.dart';
import '../../../widgets/courtmate_pressable.dart';
import '../../booking/widgets/stitch_ui.dart';

class AdminReservationsScreen extends StatefulWidget {
  const AdminReservationsScreen({super.key});

  @override
  State<AdminReservationsScreen> createState() =>
      _AdminReservationsScreenState();
}

class _AdminReservationsScreenState extends State<AdminReservationsScreen> {
  static const Color backgroundColor = AppColors.background;
  static const Color surfaceColor = AppColors.surface;
  static const Color elevatedColor = AppColors.surfaceElevated;
  static const Color primaryColor = AppColors.primary;
  static const Color textColor = AppColors.textPrimary;
  static const Color secondaryColor = AppColors.textSecondary;
  static const Color borderColor = AppColors.border;
  static const Color orangeColor = AppColors.tertiary;
  static const Color redColor = AppColors.error;

  final CourtRepository _courtRepository = CourtRepository();

  String _selectedCourtId = '';
  String _selectedFilter = 'all';

  final List<Map<String, String>> _filters = const [
    {'key': 'all', 'label': 'Semua'},
    {'key': 'confirmed', 'label': 'Terkonfirmasi'},
    {'key': 'pending', 'label': 'Menunggu Bayar'},
    {'key': 'cancelled', 'label': 'Dibatalkan'},
    {'key': 'completed', 'label': 'Selesai'},
  ];

  String _statusLabel(BookingStatus status) {
    switch (status) {
      case BookingStatus.pendingPayment:
        return 'Menunggu Bayar';
      case BookingStatus.confirmed:
        return 'Terkonfirmasi';
      case BookingStatus.paymentFailed:
        return 'Pembayaran Gagal';
      case BookingStatus.expired:
        return 'Kedaluwarsa';
      case BookingStatus.cancelled:
        return 'Dibatalkan';
      case BookingStatus.completed:
        return 'Selesai';
    }
  }

  Color _statusColor(BookingStatus status) {
    switch (status) {
      case BookingStatus.pendingPayment:
        return orangeColor;
      case BookingStatus.confirmed:
      case BookingStatus.completed:
        return primaryColor;
      case BookingStatus.paymentFailed:
      case BookingStatus.expired:
      case BookingStatus.cancelled:
        return redColor;
    }
  }

  String _filterKey(BookingStatus status) {
    switch (status) {
      case BookingStatus.pendingPayment:
        return 'pending';
      case BookingStatus.confirmed:
        return 'confirmed';
      case BookingStatus.paymentFailed:
      case BookingStatus.expired:
      case BookingStatus.cancelled:
        return 'cancelled';
      case BookingStatus.completed:
        return 'completed';
    }
  }

  String _paymentLabel(BookingModel booking) {
    switch (booking.bookingStatus) {
      case BookingStatus.confirmed:
      case BookingStatus.completed:
        return booking.paymentId?.isNotEmpty == true
            ? 'Pembayaran terverifikasi'
            : 'Pembayaran dikonfirmasi';
      case BookingStatus.pendingPayment:
        return 'Menunggu pembayaran';
      case BookingStatus.paymentFailed:
        return 'Pembayaran gagal';
      case BookingStatus.expired:
        return 'Pembayaran kedaluwarsa';
      case BookingStatus.cancelled:
        return 'Reservasi dibatalkan';
    }
  }

  Color _paymentColor(BookingModel booking) {
    switch (booking.bookingStatus) {
      case BookingStatus.confirmed:
      case BookingStatus.completed:
        return primaryColor;
      case BookingStatus.pendingPayment:
        return orangeColor;
      case BookingStatus.paymentFailed:
      case BookingStatus.expired:
      case BookingStatus.cancelled:
        return redColor;
    }
  }

  String _formatRupiah(int amount) {
    final digits = amount.toString();
    final result = StringBuffer();

    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        result.write('.');
      }
      result.write(digits[i]);
    }

    return 'Rp $result';
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _formatTime(DateTime date) {
    return '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  String _formatBookingTime(BookingModel booking) {
    return '${_formatTime(booking.startAt)} - ${_formatTime(booking.endAt)}';
  }

  Widget _buildStatusBadge(BookingStatus status) {
    final color = _statusColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        _statusLabel(status),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildCourtFilter(List<CourtModel> courts) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: borderColor),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedCourtId,
          isExpanded: true,
          dropdownColor: elevatedColor,
          icon: const Icon(Icons.keyboard_arrow_down, color: secondaryColor),
          style: const TextStyle(color: textColor, fontSize: 12),
          items: [
            const DropdownMenuItem(
              value: '',
              child: Text('Semua Lapangan'),
            ),
            ...courts.map(
              (court) => DropdownMenuItem(
                value: court.id,
                child: Text(
                  court.name,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
          onChanged: (value) {
            setState(() => _selectedCourtId = value ?? '');
          },
        ),
      ),
    );
  }

  Widget _buildStatusFilters() {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = _filters[index];
          final selected = _selectedFilter == filter['key'];

          return ChoiceChip(
            label: Text(filter['label']!),
            selected: selected,
            onSelected: (_) {
              setState(() => _selectedFilter = filter['key']!);
            },
            backgroundColor: surfaceColor,
            selectedColor: primaryColor,
            side: BorderSide(
              color: selected ? primaryColor : borderColor,
            ),
            labelStyle: TextStyle(
              color: selected ? backgroundColor : secondaryColor,
              fontSize: 11,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 5),
            showCheckmark: false,
          );
        },
      ),
    );
  }

  Widget _buildReservationCard(
    BookingModel booking,
    Map<String, String> userNames,
    Map<String, String> courtNames,
  ) {
    final userName = userNames[booking.userId]?.trim();
    final displayName = userName?.isNotEmpty == true
        ? userName!
        : 'Pengguna ${booking.userId.length > 6 ? booking.userId.substring(0, 6) : booking.userId}';
    final courtName = courtNames[booking.courtId] ??
        booking.courtName ??
        booking.courtId;
    final paymentColor = _paymentColor(booking);
    final statusAccent = _statusColor(booking.bookingStatus);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: CourtMatePressable(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _showBookingDetails(booking, displayName, courtName),
        child: Container(
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor),
          ),
          clipBehavior: Clip.antiAlias,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4, color: statusAccent),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: textColor,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _buildStatusBadge(booking.bookingStatus),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          courtName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: secondaryColor,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: elevatedColor,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.calendar_today_outlined,
                                color: secondaryColor,
                                size: 12,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '${_formatDate(booking.startAt)} · ${_formatBookingTime(booking)}',
                                style: const TextStyle(
                                  color: textColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Divider(color: borderColor, height: 1),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.circle,
                                    size: 7,
                                    color: paymentColor,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      _paymentLabel(booking),
                                      style: TextStyle(
                                        color: paymentColor,
                                        fontSize: 10.5,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _formatRupiah(booking.amount),
                              style: const TextStyle(
                                color: primaryColor,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              'Lihat detail',
                              style: TextStyle(
                                color: primaryColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(width: 5),
                            Icon(
                              Icons.arrow_forward,
                              color: primaryColor,
                              size: 13,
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
      ),
    );
  }

  Widget _buildEmptyState(bool hasBookings) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 50),
      child: Column(
        children: [
          const Icon(Icons.receipt_long_outlined,
              color: secondaryColor, size: 42),
          const SizedBox(height: 14),
          Text(
            hasBookings ? 'Reservasi tidak ditemukan' : 'Belum ada reservasi',
            style: const TextStyle(
              color: textColor,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hasBookings
                ? 'Coba ubah filter lapangan atau status.'
                : 'Reservasi pengguna akan muncul di halaman ini.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: secondaryColor,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: redColor, size: 42),
            const SizedBox(height: 12),
            const Text(
              'Gagal memuat data reservasi.',
              style: TextStyle(color: textColor, fontSize: 14),
            ),
            const SizedBox(height: 6),
            const Text(
              'Periksa koneksi internet dan akses Firestore.',
              textAlign: TextAlign.center,
              style: TextStyle(color: secondaryColor, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  void _showBookingDetails(
    BookingModel booking,
    String userName,
    String courtName,
  ) {
    final paymentColor = _paymentColor(booking);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: backgroundColor,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: borderColor),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.78,
          minChildSize: 0.5,
          maxChildSize: 0.94,
          expand: false,
          builder: (context, scrollController) {
            return SafeArea(
              top: false,
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: borderColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 16, 12),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Panel Pengelola',
                                style: TextStyle(
                                  color: secondaryColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.4,
                                ),
                              ),
                              Text(
                                'Detail Reservasi',
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _buildStatusBadge(booking.bookingStatus),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => Navigator.pop(sheetContext),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: surfaceColor,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: borderColor),
                            ),
                            child: const Icon(
                              Icons.close,
                              size: 18,
                              color: textColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(color: borderColor, height: 1),
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                      children: [
                        // Kartu E-Ticket Ringkasan Reservasi
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: surfaceColor,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: borderColor),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: elevatedColor,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: borderColor),
                                    ),
                                    child: const Icon(
                                      Icons.stadium_outlined,
                                      color: primaryColor,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          courtName,
                                          style: const TextStyle(
                                            color: textColor,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          userName,
                                          style: const TextStyle(
                                            color: secondaryColor,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: elevatedColor,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.calendar_today_outlined,
                                      size: 13,
                                      color: primaryColor,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '${_formatDate(booking.startAt)} · ${_formatBookingTime(booking)}',
                                      style: const TextStyle(
                                        color: textColor,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const StitchTicketDivider(),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'KODE BOOKING',
                                          style: TextStyle(
                                            color: secondaryColor,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: 0.6,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                booking.id.toUpperCase(),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: textColor,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            InkWell(
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                              onTap: () {
                                                Clipboard.setData(
                                                  ClipboardData(
                                                    text: booking.id
                                                        .toUpperCase(),
                                                  ),
                                                );
                                                AppErrorMapper.showFeedback(
                                                  this.context,
                                                  'Kode booking disalin.',
                                                  isSuccess: true,
                                                );
                                              },
                                              child: const Padding(
                                                padding: EdgeInsets.all(4),
                                                child: Icon(
                                                  Icons.copy_rounded,
                                                  size: 14,
                                                  color: primaryColor,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      const Text(
                                        'TOTAL BAYAR',
                                        style: TextStyle(
                                          color: secondaryColor,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.6,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _formatRupiah(booking.amount),
                                        style: const TextStyle(
                                          color: primaryColor,
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        if (booking.reconciliationRequired) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: surfaceColor,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: redColor.withValues(alpha: 0.6),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.warning_amber_rounded,
                                  color: redColor,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Perlu Rekonsiliasi Manual',
                                        style: TextStyle(
                                          color: redColor,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        booking.reconciliationReason ??
                                            'Booking ditandai untuk pemeriksaan pengelola.',
                                        style: const TextStyle(
                                          color: textColor,
                                          fontSize: 12,
                                          height: 1.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],

                        // Section Pembayaran & Status
                        _buildDetailSection(
                          title: 'PEMBAYARAN & RIWAYAT',
                          rows: [
                            _buildDetailRow(
                              'Status Pembayaran',
                              _paymentLabel(booking),
                              valueColor: paymentColor,
                            ),
                            _buildDetailRow(
                              'Payment ID',
                              booking.paymentId ?? '-',
                            ),
                            _buildDetailRow(
                              'Waktu Konfirmasi',
                              booking.confirmedAt == null
                                  ? '-'
                                  : '${_formatDate(booking.confirmedAt!)} · ${_formatTime(booking.confirmedAt!)}',
                            ),
                            _buildDetailRow(
                              'Batas Hold',
                              booking.holdExpiresAt == null
                                  ? '-'
                                  : '${_formatDate(booking.holdExpiresAt!)} · ${_formatTime(booking.holdExpiresAt!)}',
                            ),
                            if (booking.refundStatus != null)
                              _buildDetailRow(
                                'Status Refund',
                                booking.refundStatus!,
                                valueColor: orangeColor,
                              ),
                            if (booking.cancelReason != null &&
                                booking.cancelReason!.trim().isNotEmpty)
                              _buildDetailRow(
                                'Alasan Pembatalan',
                                booking.cancelReason!,
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Section Metadata Teknis
                        _buildDetailSection(
                          title: 'METADATA TRANSAKSI',
                          rows: [
                            _buildDetailRow('User ID', booking.userId),
                            _buildDetailRow('Court ID', booking.courtId),
                            _buildDetailRow('Slot ID', booking.slotId),
                            _buildDetailRow(
                              'Dibuat',
                              '${_formatDate(booking.createdAt)} · ${_formatTime(booking.createdAt)}',
                            ),
                            _buildDetailRow(
                              'Diperbarui',
                              '${_formatDate(booking.updatedAt)} · ${_formatTime(booking.updatedAt)}',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDetailSection({
    required String title,
    required List<Widget> rows,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: secondaryColor,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < rows.length; i++) ...[
            rows[i],
            if (i < rows.length - 1) const Divider(color: borderColor, height: 1),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: secondaryColor, fontSize: 12),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SelectableText(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: valueColor ?? textColor,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReservationsContent(
    List<BookingModel> bookings,
    List<CourtModel> courts,
    Map<String, String> userNames,
  ) {
    final courtNames = {
      for (final court in courts) court.id: court.name,
    };

    final filteredBookings = bookings.where((booking) {
      if (_selectedCourtId.isNotEmpty && booking.courtId != _selectedCourtId) {
        return false;
      }
      if (_selectedFilter != 'all' &&
          _filterKey(booking.bookingStatus) != _selectedFilter) {
        return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      children: [
        Row(
          children: [
            Expanded(child: _buildCourtFilter(courts)),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: borderColor),
              ),
              child: Text(
                '${filteredBookings.length} transaksi',
                style: const TextStyle(
                  color: primaryColor,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildStatusFilters(),
        const SizedBox(height: 16),
        if (filteredBookings.isEmpty)
          _buildEmptyState(bookings.isNotEmpty)
        else
          ...filteredBookings.map(
            (booking) => _buildReservationCard(booking, userNames, courtNames),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<BookingModel>>(
      stream: _courtRepository.watchAllBookingsForAdmin(),
      builder: (context, bookingSnapshot) {
        if (bookingSnapshot.hasError) return _buildErrorState();
        if (!bookingSnapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: primaryColor),
          );
        }

        return StreamBuilder<List<CourtModel>>(
          stream: _courtRepository.watchAllCourtsForAdmin(),
          builder: (context, courtSnapshot) {
            if (courtSnapshot.hasError) return _buildErrorState();
            if (!courtSnapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: primaryColor),
              );
            }

            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection(AppConstants.usersCollection)
                  .snapshots(),
              builder: (context, userSnapshot) {
                if (userSnapshot.hasError) return _buildErrorState();
                if (!userSnapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: primaryColor),
                  );
                }

                final userNames = {
                  for (final doc in userSnapshot.data!.docs)
                    doc.id: (doc.data()['name'] as String?) ?? '',
                };

                return _buildReservationsContent(
                  bookingSnapshot.data!,
                  courtSnapshot.data!,
                  userNames,
                );
              },
            );
          },
        );
      },
    );
  }
}
