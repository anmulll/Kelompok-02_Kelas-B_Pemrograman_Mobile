import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/court_model.dart';
import '../../../models/slot_model.dart';
import '../../../services/court_repository.dart';
import 'edit_court_screen.dart';

class AdminScheduleScreen extends StatefulWidget {
  const AdminScheduleScreen({super.key, this.showTitleHeader = true});

  final bool showTitleHeader;

  @override
  State<AdminScheduleScreen> createState() => _AdminScheduleScreenState();
}

class _AdminScheduleScreenState extends State<AdminScheduleScreen> {
  final CourtRepository _repository = CourtRepository();

  static const Color background = AppColors.background;
  static const Color surface = AppColors.surface;
  static const Color elevated = AppColors.surfaceElevated;
  static const Color primary = AppColors.primary;
  static const Color secondary = AppColors.secondary;
  static const Color tertiary = AppColors.tertiary;
  static const Color error = AppColors.error;
  static const Color textPrimary = AppColors.textPrimary;
  static const Color textSecondary = AppColors.textSecondary;
  static const Color border = AppColors.border;

  DateTime _selectedDate = DateTime.now();
  String _selectedCourtId = '';
  late Stream<List<SlotModel>> _slotsStream;

  @override
  void initState() {
    super.initState();
    _refreshSlotsStream();
  }

  void _refreshSlotsStream() {
    if (_selectedCourtId.isEmpty) {
      _slotsStream = _repository.watchAllSlotsForDate(date: _selectedDate);
    } else {
      _slotsStream = _repository.watchCourtSlotsForDate(
        courtId: _selectedCourtId,
        date: _selectedDate,
      );
    }
  }

  void _selectDate(DateTime date) {
    setState(() {
      _selectedDate = DateTime(date.year, date.month, date.day);
      _refreshSlotsStream();
    });
  }

  void _selectCourt(String? courtId) {
    if (courtId == null) return;

    setState(() {
      _selectedCourtId = courtId;
      _refreshSlotsStream();
    });
  }

  String _twoDigits(int value) => value.toString().padLeft(2, '0');

  String _formatTime(DateTime date) {
    return '${_twoDigits(date.hour)}:${_twoDigits(date.minute)}';
  }

  String _formatPrice(int price) {
    final value = price.toString();
    final formatted = value.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    return 'Rp $formatted';
  }

  String _weekday(DateTime date) {
    const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    return days[date.weekday - 1];
  }

  Color _statusColor(SlotStatus status) {
    switch (status) {
      case SlotStatus.available:
        return primary;
      case SlotStatus.held:
        return tertiary;
      case SlotStatus.booked:
        return secondary;
      case SlotStatus.unavailable:
        return textSecondary;
    }
  }

  String _statusLabel(SlotStatus status) {
    switch (status) {
      case SlotStatus.available:
        return 'Tersedia';
      case SlotStatus.held:
        return 'Sedang Di-hold';
      case SlotStatus.booked:
        return 'Sudah Dibooking';
      case SlotStatus.unavailable:
        return 'Tidak Tersedia';
    }
  }

  List<DateTime> _visibleDates() {
    final start = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );

    return List.generate(7, (index) => start.add(Duration(days: index - 3)));
  }

  Map<String, dynamic> _toEditMap(CourtModel court) {
    return {
      'id': court.id,
      'name': court.name,
      'sportTypes': court.sportTypes,
      'addressDisplay': court.addressDisplay,
      'latitude': court.latitude,
      'longitude': court.longitude,
      'priceRules': court.priceRules,
      'facilities': court.facilities,
      'openingHours': court.openingHours,
      'ownerId': court.ownerId,
      'verificationStatus': court.verificationStatus.value,
      'isActive': court.isActive,
      'imageUrl': court.imageUrl,
      'description': court.description,
      'slotDuration': court.slotDuration,
      'createdAt': court.createdAt,
      'updatedAt': court.updatedAt,
    };
  }

  Future<void> _openCourtSettings(CourtModel court) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditCourtScreen(court: _toEditMap(court)),
      ),
    );

    if (!mounted) return;

    setState(() {
      _refreshSlotsStream();
    });
  }

  Widget _buildHeader(List<CourtModel> courts) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        widget.showTitleHeader ? 16 : 12,
        16,
        14,
      ),
      decoration: const BoxDecoration(
        color: background,
        border: Border(bottom: BorderSide(color: border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.showTitleHeader) ...[
            const Text(
              'Kelola Jadwal & Slot',
              style: TextStyle(
                color: textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 14),
          ],
          InkWell(
            onTap: () {
              if (_selectedCourtId.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Pilih satu lapangan terlebih dahulu.'),
                  ),
                );
                return;
              }

              CourtModel? selectedCourt;

              for (final court in courts) {
                if (court.id == _selectedCourtId) {
                  selectedCourt = court;
                  break;
                }
              }

              if (selectedCourt == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Data lapangan tidak ditemukan.'),
                  ),
                );
                return;
              }

              _openCourtSettings(selectedCourt);
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: double.infinity,
              height: 46,
              decoration: BoxDecoration(
                color: elevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: border),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.tune, color: primary, size: 18),
                  SizedBox(width: 8),
                  Text(
                    'Atur Jam Operasional & Harga',
                    style: TextStyle(
                      color: textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(width: 6),
                  Icon(Icons.arrow_forward_ios, color: textSecondary, size: 12),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCourtSelector(List<CourtModel> courts) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'PILIH LAPANGAN',
          style: TextStyle(
            color: textSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: elevated,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedCourtId,
              isExpanded: true,
              dropdownColor: elevated,
              icon: const Icon(Icons.keyboard_arrow_down, color: textSecondary),
              style: const TextStyle(color: textPrimary, fontSize: 13),
              items: [
                const DropdownMenuItem(
                  value: '',
                  child: Text('Semua Lapangan'),
                ),
                ...courts.map(
                  (court) => DropdownMenuItem(
                    value: court.id,
                    child: Text(court.name, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
              onChanged: _selectCourt,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDateSelector() {
    final dates = _visibleDates();

    return SizedBox(
      height: 62,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: dates.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final date = dates[index];
          final isSelected =
              date.year == _selectedDate.year &&
              date.month == _selectedDate.month &&
              date.day == _selectedDate.day;

          return InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => _selectDate(date),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 54,
              decoration: BoxDecoration(
                color: isSelected ? primary : surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: isSelected ? primary : border),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _weekday(date),
                    style: TextStyle(
                      color: isSelected ? background : textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    date.day.toString(),
                    style: TextStyle(
                      color: isSelected ? background : textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSlotCard(SlotModel slot, String courtName) {
    final color = _statusColor(slot.status);

    String subtitle = _statusLabel(slot.status);

    if (slot.status == SlotStatus.available) {
      subtitle = 'Tersedia · ${_formatPrice(slot.price)}';
    } else if (slot.status == SlotStatus.booked && slot.bookingId != null) {
      subtitle = 'Dibooking · ${slot.bookingId}';
    } else if (slot.status == SlotStatus.held && slot.holdExpiresAt != null) {
      subtitle = 'Di-hold · sampai ${_formatTime(slot.holdExpiresAt!)}';
    }

    final isLocked =
        slot.status == SlotStatus.booked || slot.status == SlotStatus.held;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isLocked ? color.withValues(alpha: 0.65) : border,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_formatTime(slot.startAt)}–${_formatTime(slot.endAt)}',
                  style: const TextStyle(
                    color: textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    fontFeatures: [],
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (_selectedCourtId.isEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    courtName,
                    style: const TextStyle(color: textSecondary, fontSize: 10),
                  ),
                ],
              ],
            ),
          ),
          if (isLocked)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: elevated,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: color.withValues(alpha: 0.6)),
              ),
              child: Text(
                slot.status == SlotStatus.booked ? 'Dibooking' : 'Di-hold',
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else
            Icon(
              slot.status == SlotStatus.available
                  ? Icons.check_circle_outline
                  : Icons.block_outlined,
              color: color,
              size: 20,
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 38),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: const Column(
        children: [
          Icon(Icons.calendar_month_outlined, color: textSecondary, size: 36),
          SizedBox(height: 12),
          Text(
            'Belum ada jadwal',
            style: TextStyle(
              color: textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Tidak ditemukan slot pada tanggal dan lapangan ini.',
            textAlign: TextAlign.center,
            style: TextStyle(color: textSecondary, fontSize: 11, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(List<CourtModel> courts, List<SlotModel> slots) {
    final courtNames = {for (final court in courts) court.id: court.name};

    final sortedSlots = [...slots]
      ..sort((a, b) => a.startAt.compareTo(b.startAt));

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        _buildCourtSelector(courts),
        const SizedBox(height: 18),
        _buildDateSelector(),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'SLOT WAKTU',
              style: TextStyle(
                color: textSecondary,
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
              ),
            ),
            Text(
              '${sortedSlots.length} slot',
              style: const TextStyle(color: textSecondary, fontSize: 10),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (sortedSlots.isEmpty)
          _buildEmptyState()
        else
          ...sortedSlots.map(
            (slot) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _buildSlotCard(
                slot,
                courtNames[slot.courtId] ?? slot.courtId,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildErrorState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, color: error, size: 40),
            SizedBox(height: 12),
            Text(
              'Gagal memuat jadwal.',
              style: TextStyle(color: textPrimary, fontSize: 14),
            ),
            SizedBox(height: 6),
            Text(
              'Periksa koneksi dan akses Firestore.',
              textAlign: TextAlign.center,
              style: TextStyle(color: textSecondary, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: background,
      child: StreamBuilder<List<CourtModel>>(
        stream: _repository.watchAllCourtsForAdmin(),
        builder: (context, courtSnapshot) {
          if (courtSnapshot.hasError) {
            return _buildErrorState();
          }

          if (!courtSnapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: primary),
            );
          }

          final courts = courtSnapshot.data!;

          return Column(
            children: [
              _buildHeader(courts),
              Expanded(
                child: StreamBuilder<List<SlotModel>>(
                  stream: _slotsStream,
                  builder: (context, slotSnapshot) {
                    if (slotSnapshot.hasError) {
                      return _buildErrorState();
                    }

                    if (!slotSnapshot.hasData) {
                      return const Center(
                        child: CircularProgressIndicator(color: primary),
                      );
                    }

                    return _buildContent(courts, slotSnapshot.data!);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
