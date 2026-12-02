import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../models/booking_model.dart';
import '../../../models/court_model.dart';
import '../../../services/court_repository.dart';

class AdminReservationsScreen extends StatefulWidget {
  const AdminReservationsScreen({super.key});

  @override
  State<AdminReservationsScreen> createState() =>
      _AdminReservationsScreenState();
}

class _AdminReservationsScreenState extends State<AdminReservationsScreen> {
  static const Color backgroundColor = Color(0xFF0B0B0C);
  static const Color surfaceColor = Color(0xFF141516);
  static const Color elevatedColor = Color(0xFF1C1D1F);
  static const Color primaryColor = Color(0xFFC3F53C);
  static const Color textColor = Color(0xFFF2F3F0);
  static const Color secondaryColor = Color(0xFF8B8D88);
  static const Color borderColor = Color(0xFF232528);
  static const Color orangeColor = Color(0xFFF5A65B);
  static const Color redColor = Color(0xFFF2705B);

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

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => _showBookingDetails(booking, displayName, courtName),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: borderColor),
        ),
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
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _buildStatusBadge(booking.bookingStatus),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              courtName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: secondaryColor,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.calendar_today_outlined,
                    color: secondaryColor, size: 13),
                const SizedBox(width: 6),
                Text(
                  _formatDate(booking.startAt),
                  style: const TextStyle(color: secondaryColor, fontSize: 11),
                ),
                const SizedBox(width: 12),
                const Icon(Icons.schedule_outlined,
                    color: secondaryColor, size: 13),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _formatBookingTime(booking),
                    style: const TextStyle(color: secondaryColor, fontSize: 11),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Divider(color: borderColor, height: 1),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(Icons.circle, size: 7, color: paymentColor),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _paymentLabel(booking),
                          style: TextStyle(
                            color: paymentColor,
                            fontSize: 10,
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
                Icon(Icons.arrow_forward, color: primaryColor, size: 13),
              ],
            ),
          ],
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
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: surfaceColor,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: secondaryColor.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Detail Reservasi',
                          style: TextStyle(
                            color: textColor,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      _buildStatusBadge(booking.bookingStatus),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _buildDetailRow('Nama Pengguna', userName),
                  _buildDetailRow('Booking ID', booking.id),
                  _buildDetailRow('User ID', booking.userId),
                  _buildDetailRow('Nama Lapangan', courtName),
                  _buildDetailRow('Court ID', booking.courtId),
                  _buildDetailRow('Slot ID', booking.slotId),
                  _buildDetailRow('Tanggal', _formatDate(booking.startAt)),
                  _buildDetailRow('Waktu', _formatBookingTime(booking)),
                  _buildDetailRow('Jumlah Pembayaran', _formatRupiah(booking.amount)),
                  _buildDetailRow('Mata Uang', booking.currency),
                  _buildDetailRow(
                    'Dibuat',
                    '${_formatDate(booking.createdAt)} ${_formatTime(booking.createdAt)}',
                  ),
                  _buildDetailRow(
                    'Diperbarui',
                    '${_formatDate(booking.updatedAt)} ${_formatTime(booking.updatedAt)}',
                  ),
                  _buildDetailRow(
                    'Waktu Konfirmasi',
                    booking.confirmedAt == null
                        ? '-'
                        : '${_formatDate(booking.confirmedAt!)} ${_formatTime(booking.confirmedAt!)}',
                  ),
                  _buildDetailRow('Payment ID', booking.paymentId ?? '-'),
                  _buildDetailRow(
                    'Batas Hold',
                    booking.holdExpiresAt == null
                        ? '-'
                        : '${_formatDate(booking.holdExpiresAt!)} ${_formatTime(booking.holdExpiresAt!)}',
                  ),
                  _buildDetailRow('Status Refund', booking.refundStatus ?? '-'),
                  _buildDetailRow('Alasan Pembatalan', booking.cancelReason ?? '-'),
                  if (booking.reconciliationRequired) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: redColor.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: redColor.withValues(alpha: 0.4)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Perlu Rekonsiliasi',
                            style: TextStyle(
                              color: redColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            booking.reconciliationReason ??
                                'Booking ditandai untuk pemeriksaan.',
                            style: const TextStyle(color: textColor, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: secondaryColor, fontSize: 10)),
          const SizedBox(height: 4),
          SelectableText(value, style: const TextStyle(color: textColor, fontSize: 12)),
          const SizedBox(height: 8),
          Divider(color: borderColor, height: 1),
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
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        const Text(
          'Reservasi Masuk',
          style: TextStyle(
            color: textColor,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          '${filteredBookings.length} transaksi',
          style: const TextStyle(color: secondaryColor, fontSize: 12),
        ),
        const SizedBox(height: 18),
        _buildCourtFilter(courts),
        const SizedBox(height: 12),
        _buildStatusFilters(),
        const SizedBox(height: 18),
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
