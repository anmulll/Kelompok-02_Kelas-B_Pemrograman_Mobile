import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../models/booking_model.dart';
import '../../../models/court_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/booking_provider.dart';
import '../../../providers/court_provider.dart';
import '../../../services/firebase_bootstrap.dart';
import '../../../services/location_service.dart';
import '../../../widgets/courtmate_brand_mark.dart';
import '../../../widgets/courtmate_pressable.dart';
import '../../../widgets/courtmate_shell_chrome.dart';
import '../../../widgets/courtmate_skeleton.dart';
import '../../history/screens/booking_detail_screen.dart';
import '../../history/screens/booking_history_screen.dart';
import '../../invitation/screens/invitations_screen.dart';
import '../../profile/screens/profile_screen.dart';
import '../widgets/court_card.dart';
import '../widgets/sport_category_list.dart';

class HomeShellScreen extends StatefulWidget {
  const HomeShellScreen({super.key, this.initialTabIndex = 0});

  final int initialTabIndex;

  @override
  State<HomeShellScreen> createState() => _HomeShellScreenState();
}

class _HomeShellScreenState extends State<HomeShellScreen> {
  late int _selectedIndex;
  bool _didInitRouteTab = false;

  static const List<Widget> _pages = [
    ExploreTabView(showTitleHeader: false),
    BookingHistoryScreen(showTitleHeader: false),
    InvitationsScreen(showTitleHeader: false),
    ProfileScreen(),
  ];

  static const List<String> _tabTitles = [
    'Jelajah Lapangan',
    'Booking Saya',
    'Undangan Bermain',
    'Profil Saya',
  ];

  static const List<CourtMateNavItem> _navItems = [
    CourtMateNavItem(
      label: 'Eksplor',
      icon: Icons.explore_outlined,
      selectedIcon: Icons.explore,
    ),
    CourtMateNavItem(
      label: 'Booking',
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long,
    ),
    CourtMateNavItem(
      label: 'Undangan',
      icon: Icons.group_add_outlined,
      selectedIcon: Icons.group_add,
    ),
    CourtMateNavItem(
      label: 'Profil',
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialTabIndex.clamp(0, _pages.length - 1);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInitRouteTab) {
      _didInitRouteTab = true;
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is int && args >= 0 && args < _pages.length) {
        _selectedIndex = args;
      }
    }
  }

  int _safeUnreadNotificationCount(BuildContext context) {
    try {
      return context.watch<BookingProvider>().unreadNotificationCount;
    } on ProviderNotFoundException {
      return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final unreadCount = _safeUnreadNotificationCount(context);
    final userName = auth.currentUser?.name.trim() ?? '';
    final initial = userName.isNotEmpty ? userName[0].toUpperCase() : null;

    return Scaffold(
      appBar: CourtMateShellAppBar(
        eyebrow: 'CourtMate',
        title: _tabTitles[_selectedIndex],
        actions: [
          if (_selectedIndex == 0)
            CourtMateHeaderActionButton(
              tooltip: 'Buka Peta Lapangan',
              onTap: () => Navigator.pushNamed(context, AppRoutes.exploreMap),
              icon: Icons.map_outlined,
              iconColor: AppColors.primary,
            ),
          if (auth.isAdmin)
            CourtMateHeaderActionButton(
              tooltip: 'Panel Admin',
              onTap: () => Navigator.pushNamed(context, AppRoutes.admin),
              icon: Icons.admin_panel_settings_outlined,
              iconColor: AppColors.primary,
            ),
          CourtMateHeaderActionButton(
            tooltip: 'Notifikasi',
            onTap: () => Navigator.pushNamed(context, AppRoutes.notifications),
            icon: Icons.notifications_outlined,
            badgeCount: unreadCount,
          ),
          if (_selectedIndex != 3)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Tooltip(
                message: auth.isAuthenticated ? 'Profil' : 'Masuk',
                child: InkWell(
                  borderRadius: BorderRadius.circular(11),
                  onTap: () {
                    if (!auth.isAuthenticated) {
                      Navigator.pushNamed(context, AppRoutes.login);
                    } else {
                      setState(() => _selectedIndex = 3);
                    }
                  },
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: auth.isAuthenticated
                          ? AppColors.surfaceElevated
                          : AppColors.surface,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Center(
                      child: initial != null
                          ? Text(
                              initial,
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            )
                          : const Icon(
                              Icons.person_outline,
                              size: 19,
                              color: AppColors.textSecondary,
                            ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: CourtMateTabBody(
        index: _selectedIndex,
        child: _pages[_selectedIndex],
      ),
      bottomNavigationBar: CourtMateBottomNav(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        items: _navItems,
      ),
    );
  }
}

class ExploreTabView extends StatefulWidget {
  const ExploreTabView({
    super.key,
    this.autoInitialize = true,
    this.showTitleHeader = true,
  });

  final bool autoInitialize;
  final bool showTitleHeader;

  @override
  State<ExploreTabView> createState() => _ExploreTabViewState();
}

enum _ExploreSortOption {
  recommended('Default'),
  cheapest('Termurah'),
  expensive('Termahal'),
  nameAsc('Nama A–Z');

  const _ExploreSortOption(this.label);
  final String label;
}

class _ExploreTabViewState extends State<ExploreTabView> {
  final TextEditingController _searchController = TextEditingController();
  _ExploreSortOption _sortOption = _ExploreSortOption.recommended;

  @override
  void initState() {
    super.initState();
    if (widget.autoInitialize) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final provider = context.read<CourtProvider>();
        if (provider.verifiedCourts.isEmpty && !provider.isLoading) {
          provider.initializeDiscovery();
        }
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openCourtDetail(CourtModel court) {
    Navigator.pushNamed(context, AppRoutes.courtDetail, arguments: court);
  }

  String? _safeFirstName(BuildContext context) {
    try {
      final raw = context.watch<AuthProvider>().currentUser?.name.trim() ?? '';
      if (raw.isEmpty) return null;
      return raw.split(RegExp(r'\s+')).first;
    } on ProviderNotFoundException {
      return null;
    }
  }

  BookingModel? _safeNextUpcomingBooking(BuildContext context) {
    try {
      final auth = context.watch<AuthProvider>();
      if (!auth.isAuthenticated) return null;
      final bp = context.watch<BookingProvider>();
      final now = DateTime.now();
      final upcoming = bp.bookings
          .where(
            (b) =>
                (b.bookingStatus == BookingStatus.confirmed ||
                    b.bookingStatus == BookingStatus.pendingPayment) &&
                b.endAt.isAfter(now),
          )
          .toList()
        ..sort((a, b) => a.startAt.compareTo(b.startAt));
      return upcoming.isNotEmpty ? upcoming.first : null;
    } on ProviderNotFoundException {
      return null;
    }
  }

  List<CourtModel> _applySort(List<CourtModel> source) {
    if (_sortOption == _ExploreSortOption.recommended) return source;
    final list = List<CourtModel>.from(source);
    switch (_sortOption) {
      case _ExploreSortOption.recommended:
        return list;
      case _ExploreSortOption.cheapest:
        list.sort(
          (a, b) => (a.startingHourlyPrice ?? 999999999)
              .compareTo(b.startingHourlyPrice ?? 999999999),
        );
        return list;
      case _ExploreSortOption.expensive:
        list.sort(
          (a, b) => (b.startingHourlyPrice ?? 0)
              .compareTo(a.startingHourlyPrice ?? 0),
        );
        return list;
      case _ExploreSortOption.nameAsc:
        list.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
        return list;
    }
  }

  void _showSortBottomSheet() {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: AppColors.border),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Urutkan Lapangan',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                ..._ExploreSortOption.values.map((option) {
                  final selected = _sortOption == option;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _sortOption = option);
                        Navigator.pop(sheetCtx);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.surfaceElevated
                              : AppColors.background,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                option.label,
                                style: TextStyle(
                                  color: selected
                                      ? AppColors.primary
                                      : AppColors.textPrimary,
                                  fontSize: 14,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                            if (selected)
                              const Icon(
                                Icons.check_circle_rounded,
                                size: 18,
                                color: AppColors.primary,
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final courtProvider = context.watch<CourtProvider>();
    final courts = _applySort(courtProvider.courts);
    final hint = FirebaseBootstrap.configurationHint;
    final firstName = _safeFirstName(context);
    final verifiedCount = courtProvider.verifiedCourts.length;
    final nextBooking =
        widget.showTitleHeader ? null : _safeNextUpcomingBooking(context);

    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      onRefresh: () => courtProvider.initializeDiscovery(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          if (!widget.showTitleHeader) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    firstName != null
                        ? 'Siap main hari ini, $firstName?'
                        : 'Temukan lapangan favoritmu hari ini',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '$verifiedCount aktif',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (nextBooking != null) ...[
              _UpcomingBookingBanner(
                booking: nextBooking,
                onTap: () {
                  context
                      .read<BookingProvider>()
                      .setActiveBooking(nextBooking.id);
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          BookingDetailScreen(bookingId: nextBooking.id),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
            ],
          ],
          if (hint != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline,
                    size: 18,
                    color: AppColors.tertiary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      hint,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Header Stitch: hanya ditampilkan jika dipakai standalone di luar HomeShell
          if (widget.showTitleHeader) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    CourtMateBrandMark(size: 36),
                    SizedBox(width: 10),
                    Text(
                      'Jelajah',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                InkWell(
                  onTap: () => Navigator.pushNamed(context, AppRoutes.exploreMap),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.map_outlined,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Peta',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],

          // Search bar Stitch
          TextField(
            controller: _searchController,
            onChanged: courtProvider.setSearchQuery,
            onSubmitted: (_) => courtProvider.refreshPlaces(),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Cari lapangan, futsal, badminton...',
              prefixIcon: const Icon(
                Icons.search,
                color: AppColors.textSecondary,
              ),
              suffixIcon: courtProvider.searchQuery.isNotEmpty
                  ? IconButton(
                      tooltip: 'Hapus pencarian',
                      onPressed: () {
                        _searchController.clear();
                        courtProvider.setSearchQuery('');
                      },
                      icon: const Icon(
                        Icons.close,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 12),

          // Filter kategori olahraga
          SportCategoryList(
            selectedSport: courtProvider.selectedSport,
            onSelected: courtProvider.setSelectedSport,
          ),
          const SizedBox(height: 12),

          // Bar lokasi & filter jarak (C-04, C-05)
          _LocationFilterBar(provider: courtProvider),

          if (courtProvider.placesErrorMessage != null) ...[
            const SizedBox(height: 10),
            _PlacesFallbackBanner(
              message: courtProvider.placesErrorMessage!,
              onRetry: courtProvider.refreshPlaces,
            ),
          ],

          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  courtProvider.hasUserLocation
                      ? 'LAPANGAN TERDEKAT'
                      : 'DAFTAR LAPANGAN',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Text(
                '${courts.length} lokasi',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 10),
              InkWell(
                onTap: _showSortBottomSheet,
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _sortOption != _ExploreSortOption.recommended
                        ? AppColors.surfaceElevated
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: _sortOption != _ExploreSortOption.recommended
                          ? AppColors.primary
                          : AppColors.border,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.swap_vert_rounded,
                        size: 14,
                        color: _sortOption != _ExploreSortOption.recommended
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _sortOption == _ExploreSortOption.recommended
                            ? 'Urutkan'
                            : _sortOption.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _sortOption != _ExploreSortOption.recommended
                              ? AppColors.primary
                              : AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (courtProvider.isLoading && courts.isEmpty)
            const Column(
              children: [
                CourtCardSkeleton(),
                SizedBox(height: 14),
                CourtCardSkeleton(),
              ],
            )
          else if (courtProvider.errorMessage != null && courts.isEmpty)
            _ErrorStateBox(
              message: courtProvider.errorMessage!,
              onRetry: courtProvider.initializeDiscovery,
            )
          else if (courts.isEmpty)
            _EmptyStateBox(
              onResetFilter: () {
                _searchController.clear();
                courtProvider.setSearchQuery('');
                courtProvider.setSelectedSport(null);
                courtProvider.setMaxDistanceKm(null);
              },
            )
          else
            ...courts.map(
              (court) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: CourtCard(
                  court: court,
                  distanceKm: courtProvider.distanceKmFor(court),
                  onTap: () => _openCourtDetail(court),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _UpcomingBookingBanner extends StatelessWidget {
  const _UpcomingBookingBanner({
    required this.booking,
    required this.onTap,
  });

  final BookingModel booking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isConfirmed = booking.bookingStatus == BookingStatus.confirmed;
    final accent = isConfirmed ? AppColors.primary : AppColors.tertiary;
    final schedule =
        '${DateFormat('EEE, dd MMM').format(booking.startAt)} · '
        '${CurrencyFormatter.formatSlotTimeRange(booking.startAt, booking.endAt)}';

    return CourtMatePressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: accent),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Icon(
                          isConfirmed
                              ? Icons.qr_code_2_rounded
                              : Icons.timer_outlined,
                          size: 20,
                          color: accent,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isConfirmed
                                  ? 'JADWAL MAIN TERDEKAT'
                                  : 'MENUNGGU PEMBAYARAN',
                              style: TextStyle(
                                color: accent,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.6,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              booking.courtName ?? booking.courtId,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              schedule,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textSecondary,
                        size: 20,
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
  }
}

class _LocationFilterBar extends StatelessWidget {
  const _LocationFilterBar({required this.provider});

  final CourtProvider provider;

  @override
  Widget build(BuildContext context) {
    final denied =
        provider.locationStatus == LocationAccessStatus.denied ||
        provider.locationStatus == LocationAccessStatus.deniedForever ||
        provider.locationStatus == LocationAccessStatus.serviceDisabled;

    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: provider.isRequestingLocation
                ? null
                : provider.requestLocation,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Icon(
                    provider.hasUserLocation
                        ? Icons.my_location
                        : Icons.location_searching,
                    size: 16,
                    color: provider.hasUserLocation
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      provider.isRequestingLocation
                          ? 'Mencari lokasi...'
                          : provider.hasUserLocation
                          ? 'Lokasi aktif · Urut terdekat'
                          : denied
                          ? 'Izin lokasi ditolak · Pencarian teks aktif'
                          : 'Aktifkan lokasi untuk urutkan jarak',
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
            ),
          ),
        ),
        if (provider.hasUserLocation) ...[
          const SizedBox(width: 8),
          PopupMenuButton<double?>(
            tooltip: 'Filter jarak',
            onSelected: provider.setMaxDistanceKm,
            itemBuilder: (_) => const [
              PopupMenuItem<double?>(value: null, child: Text('Semua jarak')),
              PopupMenuItem<double?>(value: 3, child: Text('Dalam 3 km')),
              PopupMenuItem<double?>(value: 5, child: Text('Dalam 5 km')),
              PopupMenuItem<double?>(value: 10, child: Text('Dalam 10 km')),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: provider.maxDistanceKm != null
                    ? AppColors.primary.withValues(alpha: 0.15)
                    : AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: provider.maxDistanceKm != null
                      ? AppColors.primary
                      : AppColors.border,
                ),
              ),
              child: Text(
                provider.maxDistanceKm != null
                    ? '≤ ${provider.maxDistanceKm!.round()} km'
                    : 'Jarak',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: provider.maxDistanceKm != null
                      ? AppColors.primary
                      : AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _PlacesFallbackBanner extends StatelessWidget {
  const _PlacesFallbackBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            size: 18,
            color: AppColors.error,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Coba Lagi')),
        ],
      ),
    );
  }
}

class _ErrorStateBox extends StatelessWidget {
  const _ErrorStateBox({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline, size: 36, color: AppColors.error),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(onPressed: onRetry, child: const Text('Coba Lagi')),
        ],
      ),
    );
  }
}

class _EmptyStateBox extends StatelessWidget {
  const _EmptyStateBox({required this.onResetFilter});

  final VoidCallback onResetFilter;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.search_off,
            size: 36,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: 10),
          const Text(
            'Tidak ada lapangan yang sesuai pencarian',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Coba ubah kata kunci atau reset filter kategori olahraga.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 14),
          OutlinedButton(
            onPressed: onResetFilter,
            child: const Text('Reset Filter'),
          ),
        ],
      ),
    );
  }
}
