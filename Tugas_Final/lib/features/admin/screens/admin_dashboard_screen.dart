import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/courtmate_pressable.dart';
import '../../../widgets/courtmate_shell_chrome.dart';
import 'add_court_screen.dart';
import 'manage_courts_screen.dart';
import 'admin_reservations_screen.dart';
import 'admin_schedule_screen.dart';
import '../../../models/booking_model.dart';
import '../../../models/court_model.dart';
import '../../../models/slot_model.dart';
import '../../../services/court_repository.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _selectedIndex = 0;

  final CourtRepository _courtRepository = CourtRepository();

  late final Stream<List<BookingModel>> _bookingsStream;
  late final Stream<List<CourtModel>> _courtsStream;
  late final Stream<List<SlotModel>> _slotsStream;

  @override
  void initState() {
    super.initState();

    _bookingsStream = _courtRepository.watchAllBookingsForAdmin();
    _courtsStream = _courtRepository.watchAllCourtsForAdmin();
    _slotsStream = _courtRepository.watchAllSlotsForDate(date: DateTime.now());
  }

  static const Color backgroundColor = AppColors.background;
  static const Color surfaceColor = AppColors.surface;
  static const Color elevatedColor = AppColors.surfaceElevated;
  static const Color primaryColor = AppColors.primary;
  static const Color secondaryColor = AppColors.textSecondary;
  static const Color textColor = AppColors.textPrimary;
  static const Color borderColor = AppColors.border;
  static const Color orangeColor = AppColors.tertiary;
  static const Color errorColor = AppColors.error;

  Widget _buildMetricCard({
    required String title,
    required String value,
    required String subtitle,
    IconData icon = Icons.analytics_outlined,
    Color accentColor = primaryColor,
    double? progress,
    VoidCallback? onTap,
  }) {
    return CourtMatePressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      pressedScale: 0.965,
      child: Container(
        padding: const EdgeInsets.all(16),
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
                Expanded(
                  child: Text(
                    title.toUpperCase(),
                    style: const TextStyle(
                      color: secondaryColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 15, color: accentColor),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              child: Text(
                value,
                key: ValueKey(value),
                style: const TextStyle(
                  color: textColor,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
            if (progress != null) ...[
              const SizedBox(height: 8),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: progress.clamp(0.0, 1.0)),
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOutCubic,
                builder: (context, animatedVal, _) => ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: animatedVal,
                    minHeight: 5,
                    backgroundColor: elevatedColor,
                    valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: secondaryColor, fontSize: 11),
                  ),
                ),
                if (onTap != null)
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 14,
                    color: secondaryColor,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status, String statusType) {
    Color color;
    Color background;

    switch (statusType) {
      case 'warning':
        color = orangeColor;
        background = elevatedColor;
        break;
      case 'error':
        color = errorColor;
        background = elevatedColor;
        break;
      default:
        color = primaryColor;
        background = primaryColor.withValues(alpha: 0.12);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: statusType == 'success'
            ? null
            : Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildReservationItem(BookingModel booking) {
    final courtName = booking.courtName ?? booking.courtId;
    final customerId = booking.userId.length > 12
        ? '${booking.userId.substring(0, 8)}...'
        : booking.userId;

    final time =
        '${booking.startAt.hour.toString().padLeft(2, '0')}:'
        '${booking.startAt.minute.toString().padLeft(2, '0')} - '
        '${booking.endAt.hour.toString().padLeft(2, '0')}:'
        '${booking.endAt.minute.toString().padLeft(2, '0')}';

    final String status;
    final String statusType;

    switch (booking.bookingStatus) {
      case BookingStatus.confirmed:
        status = 'Terkonfirmasi';
        statusType = 'success';
        break;
      case BookingStatus.pendingPayment:
        status = 'Menunggu';
        statusType = 'warning';
        break;
      case BookingStatus.paymentFailed:
        status = 'Gagal';
        statusType = 'error';
        break;
      case BookingStatus.expired:
        status = 'Kedaluwarsa';
        statusType = 'error';
        break;
      case BookingStatus.cancelled:
        status = 'Dibatalkan';
        statusType = 'error';
        break;
      case BookingStatus.completed:
        status = 'Selesai';
        statusType = 'success';
        break;
    }

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _showQuickReservationSheet(booking, courtName, time, status, statusType),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: elevatedColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.stadium_outlined,
                color: secondaryColor,
                size: 19,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    courtName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: textColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '$customerId · $time',
                    style: const TextStyle(color: secondaryColor, fontSize: 11),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _buildStatusBadge(status, statusType),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              size: 16,
              color: secondaryColor,
            ),
          ],
        ),
      ),
    );
  }

  void _showQuickReservationSheet(
    BookingModel booking,
    String courtName,
    String time,
    String statusLabel,
    String statusType,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: borderColor),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: borderColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        courtName,
                        style: const TextStyle(
                          color: textColor,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _buildStatusBadge(statusLabel, statusType),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Booking ${booking.id.toUpperCase()} · $time',
                  style: const TextStyle(color: secondaryColor, fontSize: 12),
                ),
                const SizedBox(height: 14),
                const Divider(color: borderColor, height: 1),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Nominal Transaksi',
                      style: TextStyle(color: secondaryColor, fontSize: 12),
                    ),
                    Text(
                      _formatRupiah(booking.amount),
                      style: const TextStyle(
                        color: primaryColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(sheetCtx);
                    setState(() => _selectedIndex = 3);
                  },
                  icon: const Icon(Icons.receipt_long_outlined, size: 18),
                  label: const Text('Buka di Tab Reservasi'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDashboardContent() {
    return StreamBuilder<List<BookingModel>>(
      stream: _bookingsStream,
      builder: (context, bookingsSnapshot) {
        if (bookingsSnapshot.hasError) {
          return _buildDashboardError('Gagal memuat data booking.');
        }

        if (!bookingsSnapshot.hasData) {
          return _buildDashboardLoading();
        }

        return StreamBuilder<List<CourtModel>>(
          stream: _courtsStream,
          builder: (context, courtsSnapshot) {
            if (courtsSnapshot.hasError) {
              return _buildDashboardError('Gagal memuat data lapangan.');
            }

            if (!courtsSnapshot.hasData) {
              return _buildDashboardLoading();
            }

            return StreamBuilder<List<SlotModel>>(
              stream: _slotsStream,
              builder: (context, slotsSnapshot) {
                if (slotsSnapshot.hasError) {
                  return _buildDashboardError('Gagal memuat data slot.');
                }

                if (!slotsSnapshot.hasData) {
                  return _buildDashboardLoading();
                }

                return _buildDashboardData(
                  bookings: bookingsSnapshot.data!,
                  courts: courtsSnapshot.data!,
                  slots: slotsSnapshot.data!,
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildDashboardLoading() {
    return const Center(child: CircularProgressIndicator(color: primaryColor));
  }

  Widget _buildDashboardError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: errorColor, size: 40),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: textColor, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardData({
    required List<BookingModel> bookings,
    required List<CourtModel> courts,
    required List<SlotModel> slots,
  }) {
    final latestBookings = [...bookings]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final reservations = latestBookings.take(5).toList();

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final tomorrowStart = todayStart.add(const Duration(days: 1));

    final todayBookings = bookings.where((booking) {
      return !booking.createdAt.isBefore(todayStart) &&
          booking.createdAt.isBefore(tomorrowStart);
    }).length;

    final confirmedBookings = bookings.where((booking) {
      return booking.bookingStatus == BookingStatus.confirmed;
    }).toList();

    final totalRevenue = confirmedBookings.fold<int>(
      0,
      (total, booking) => total + booking.amount,
    );

    final activeCourts = courts.where((court) {
      return court.isActive &&
          court.verificationStatus == CourtVerificationStatus.verified;
    }).length;

    final operationalSlots = slots.where((slot) {
      return slot.status == SlotStatus.available ||
          slot.status == SlotStatus.held ||
          slot.status == SlotStatus.booked;
    }).toList();

    final bookedSlots = operationalSlots.where((slot) {
      return slot.status == SlotStatus.booked;
    }).length;

    final occupancy = operationalSlots.isEmpty
        ? null
        : (bookedSlots / operationalSlots.length * 100).round();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        // Aksi Cepat solid untuk mempercepat navigasi admin
        Row(
          children: [
            Expanded(
              child: _buildQuickActionTile(
                label: 'Tambah Lapangan',
                icon: Icons.add_business_outlined,
                highlighted: true,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const AddCourtScreen(),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildQuickActionTile(
                label: 'Kelola Jadwal',
                icon: Icons.schedule_outlined,
                onTap: () => setState(() => _selectedIndex = 2),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildQuickActionTile(
                label: 'Reservasi',
                icon: Icons.receipt_long_outlined,
                onTap: () => setState(() => _selectedIndex = 3),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.25,
          children: [
            _buildMetricCard(
              title: 'Booking Hari Ini',
              value: todayBookings.toString(),
              subtitle: 'Booking dibuat hari ini',
              icon: Icons.calendar_today_outlined,
              accentColor: primaryColor,
              onTap: () => setState(() => _selectedIndex = 3),
            ),
            _buildMetricCard(
              title: 'Transaksi Lunas',
              value: _formatRupiah(totalRevenue),
              subtitle: '${confirmedBookings.length} terkonfirmasi',
              icon: Icons.payments_outlined,
              accentColor: AppColors.secondary,
              onTap: () => setState(() => _selectedIndex = 3),
            ),
            _buildMetricCard(
              title: 'Lapangan Aktif',
              value: '$activeCourts / ${courts.length}',
              subtitle:
                  '${courts.length - activeCourts} nonaktif / pending',
              icon: Icons.stadium_outlined,
              accentColor: orangeColor,
              progress: courts.isEmpty ? null : activeCourts / courts.length,
              onTap: () => setState(() => _selectedIndex = 1),
            ),
            _buildMetricCard(
              title: 'Tingkat Okupansi',
              value: occupancy == null ? '—' : '$occupancy%',
              subtitle: occupancy == null
                  ? 'Belum ada slot operasional'
                  : '$bookedSlots / ${operationalSlots.length} slot terisi',
              icon: Icons.trending_up,
              accentColor: primaryColor,
              progress: occupancy == null ? null : occupancy / 100,
              onTap: () => setState(() => _selectedIndex = 2),
            ),
          ],
        ),
        const SizedBox(height: 20),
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
                  const Expanded(
                    child: Text(
                      'RESERVASI TERBARU',
                      style: TextStyle(
                        color: secondaryColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: primaryColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'Pantauan langsung',
                    style: TextStyle(color: secondaryColor, fontSize: 10),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (reservations.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      'Belum ada reservasi.',
                      style: TextStyle(color: secondaryColor, fontSize: 12),
                    ),
                  ),
                )
              else
                ...reservations.asMap().entries.map((entry) {
                  final index = entry.key;
                  final booking = entry.value;

                  return Column(
                    children: [
                      _buildReservationItem(booking),
                      if (index != reservations.length - 1)
                        const Divider(color: borderColor, height: 1),
                    ],
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }

  String _formatRupiah(int amount) {
    final formatted = amount.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'),
      (match) => '${match[1]}.',
    );

    return 'Rp $formatted';
  }

  Widget _buildPlaceholderContent() {
    final titles = ['Dashboard', 'Kelola Lapangan', 'Jadwal', 'Reservasi'];

    final descriptions = [
      '',
      'Kelola informasi, fasilitas, harga, dan status lapangan.',
      'Atur jadwal operasional dan ketersediaan slot lapangan.',
      'Pantau dan kelola seluruh reservasi pengguna.',
    ];

    final icons = [
      Icons.dashboard_outlined,
      Icons.stadium_outlined,
      Icons.schedule_outlined,
      Icons.receipt_long_outlined,
    ];

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(icons[_selectedIndex], color: primaryColor, size: 32),
            ),
            const SizedBox(height: 20),
            Text(
              titles[_selectedIndex],
              style: const TextStyle(
                color: textColor,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              descriptions[_selectedIndex],
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: secondaryColor,
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: elevatedColor,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: borderColor),
              ),
              child: const Text(
                'Modul belum tersedia',
                style: TextStyle(color: secondaryColor, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionTile({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    bool highlighted = false,
  }) {
    return CourtMatePressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      pressedScale: 0.96,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: highlighted ? primaryColor : surfaceColor,
          borderRadius: BorderRadius.circular(14),
          border: highlighted ? null : Border.all(color: borderColor),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 19,
              color: highlighted ? backgroundColor : primaryColor,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: highlighted ? backgroundColor : textColor,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const List<CourtMateNavItem> _adminNavItems = [
    CourtMateNavItem(
      label: 'Dashboard',
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard,
    ),
    CourtMateNavItem(
      label: 'Lapangan',
      icon: Icons.stadium_outlined,
      selectedIcon: Icons.stadium,
    ),
    CourtMateNavItem(
      label: 'Jadwal',
      icon: Icons.schedule_outlined,
      selectedIcon: Icons.schedule,
    ),
    CourtMateNavItem(
      label: 'Reservasi',
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final titles = [
      'Halo, Pengelola',
      'Kelola Lapangan',
      'Kelola Jadwal & Slot',
      'Reservasi',
    ];

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: CourtMateShellAppBar(
        eyebrow: 'Panel Pengelola',
        title: titles[_selectedIndex],
        actions: [
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: borderColor),
              ),
              child: const Text(
                'Admin',
                style: TextStyle(
                  color: primaryColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          CourtMateHeaderActionButton(
            tooltip: 'Logout',
            onTap: () => _showLogoutConfirmation(context),
            icon: Icons.logout_outlined,
            iconColor: errorColor,
          ),
        ],
      ),
      body: CourtMateTabBody(
        index: _selectedIndex,
        child: _selectedIndex == 0
            ? _buildDashboardContent()
            : _selectedIndex == 1
            ? const ManageCourtsScreen()
            : _selectedIndex == 2
            ? const AdminScheduleScreen(showTitleHeader: false)
            : _selectedIndex == 3
            ? const AdminReservationsScreen()
            : _buildPlaceholderContent(),
      ),
      bottomNavigationBar: CourtMateBottomNav(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        items: _adminNavItems,
      ),
    );
  }

  void _showLogoutConfirmation(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: elevatedColor,
        title: const Text(
          'Keluar dari akun admin?',
          style: TextStyle(color: textColor),
        ),
        content: const Text(
          'Anda akan keluar dari sesi Admin CourtMate.',
          style: TextStyle(color: secondaryColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal', style: TextStyle(color: secondaryColor)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              await context.read<AuthProvider>().signOut();

              if (context.mounted) {
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  AppRoutes.authGate,
                  (_) => false,
                );
              }
            },
            child: const Text('Keluar', style: TextStyle(color: errorColor)),
          ),
        ],
      ),
    );
  }
}
