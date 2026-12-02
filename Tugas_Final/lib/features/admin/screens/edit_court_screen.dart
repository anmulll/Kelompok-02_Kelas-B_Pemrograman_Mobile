import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_error_mapper.dart';
import '../../../services/court_repository.dart';
import '../../../widgets/court_photo_view.dart';
import '../../../widgets/courtmate_pressable.dart';
import '../widgets/court_photo_picker_sheet.dart';
import 'court_location_picker_screen.dart';

class EditCourtScreen extends StatefulWidget {
  final Map<String, dynamic> court;

  const EditCourtScreen({super.key, required this.court});

  @override
  State<EditCourtScreen> createState() => _EditCourtScreenState();
}

class _EditCourtScreenState extends State<EditCourtScreen> {
  static const Color bg = AppColors.background;
  static const Color surface = AppColors.surface;
  static const Color elevated = AppColors.surfaceElevated;
  static const Color primary = AppColors.primary;
  static const Color border = AppColors.border;
  static const Color text = AppColors.textPrimary;
  static const Color secondary = AppColors.textSecondary;
  static const Color error = AppColors.error;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _addressController;
  late final TextEditingController _priceController;
  late final TextEditingController _descriptionController;

  final List<String> _sports = [
    'Futsal',
    'Badminton',
    'Basket',
    'Tenis',
    'Voli',
  ];

  final List<String> _facilities = [
    'Parkir',
    'Mushola',
    'Toilet',
    'Kantin',
    'Wi-Fi',
    'Ruang Ganti',
    'Tribun',
  ];

  late String _sport;
  late bool _isActive;
  late int _duration;
  late TimeOfDay _openTime;
  late TimeOfDay _closeTime;
  late Set<String> _selectedFacilities;
  bool _isSaving = false;
  String? _imageUrl;
  late double _latitude;
  late double _longitude;
  final CourtRepository _courtRepository = CourtRepository();

  @override
  void initState() {
    super.initState();

    final court = widget.court;
    _imageUrl = (court['imageUrl'] ?? court['image'])?.toString();
    _latitude = (court['latitude'] as num?)?.toDouble() ?? 0.0;
    _longitude = (court['longitude'] as num?)?.toDouble() ?? 0.0;

    final sportTypes = court['sportTypes'];
    final sport = sportTypes is List && sportTypes.isNotEmpty
        ? sportTypes.first.toString()
        : court['sport']?.toString() ?? 'Futsal';

    final address =
        court['addressDisplay']?.toString() ??
        court['address']?.toString() ??
        '';

    final priceRules = court['priceRules'];
    String price = '';
    if (priceRules is Map && priceRules.isNotEmpty) {
      final rawPrice =
          priceRules[sport] ?? priceRules['hourly'] ?? priceRules.values.first;
      price = rawPrice is num ? rawPrice.round().toString() : rawPrice.toString();
    } else if (court['price'] != null) {
      price = court['price'].toString();
    }

    final openingHours = court['openingHours'];
    final openTime = openingHours is Map
        ? openingHours['open']?.toString()
        : court['openTime']?.toString();
    final closeTime = openingHours is Map
        ? openingHours['close']?.toString()
        : court['closeTime']?.toString();

    _nameController = TextEditingController(
      text: court['name']?.toString() ?? '',
    );
    _addressController = TextEditingController(text: address);
    _priceController = TextEditingController(text: price);
    _descriptionController = TextEditingController(
      text: court['description']?.toString() ?? '',
    );

    _sport = _sports.contains(sport) ? sport : 'Futsal';
    _isActive = court['isActive'] == true || court['active'] == true;
    _duration = int.tryParse(court['slotDuration']?.toString() ?? '') ?? 60;

    _openTime = _parseTime(openTime?.toString(), '07:00');
    _closeTime = _parseTime(closeTime?.toString(), '23:00');

    final existingFacilities = court['facilities'];
    _selectedFacilities = existingFacilities is List
        ? existingFacilities.map((e) => e.toString()).toSet()
        : {'Parkir', 'Mushola', 'Toilet', 'Kantin', 'Wi-Fi'};
  }

  TimeOfDay _parseTime(String? value, String fallback) {
    final parts = (value ?? fallback).split(':');

    if (parts.length != 2) {
      return const TimeOfDay(hour: 7, minute: 0);
    }

    return TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 7,
      minute: int.tryParse(parts[1]) ?? 0,
    );
  }

  String _formatTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickTime(bool opening) async {
    final result = await showTimePicker(
      context: context,
      initialTime: opening ? _openTime : _closeTime,
      builder: (context, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(
            primary: primary,
            surface: surface,
            onPrimary: bg,
            onSurface: text,
          ),
        ),
        child: child!,
      ),
    );

    if (result == null) return;

    setState(() {
      if (opening) {
        _openTime = result;
      } else {
        _closeTime = result;
      }
    });
  }

  void _toggleFacility(String facility) {
    setState(() {
      if (_selectedFacilities.contains(facility)) {
        _selectedFacilities.remove(facility);
      } else {
        _selectedFacilities.add(facility);
      }
    });
  }

  InputDecoration _decoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: secondary),
      filled: true,
      fillColor: elevated,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primary),
      ),
    );
  }

  Widget _label(String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        value.toUpperCase(),
        style: const TextStyle(
          color: secondary,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.7,
        ),
      ),
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          validator: validator,
          style: const TextStyle(color: text, fontSize: 14),
          decoration: _decoration(hint),
        ),
      ],
    );
  }

  Widget _card(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surface,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [_label(title), const SizedBox(height: 16), ...children],
      ),
    );
  }

  static IconData _sportIcon(String sport) {
    switch (sport) {
      case 'Futsal':
        return Icons.sports_soccer;
      case 'Badminton':
        return Icons.sports_tennis;
      case 'Basket':
        return Icons.sports_basketball;
      case 'Tenis':
        return Icons.sports_baseball;
      case 'Voli':
        return Icons.sports_volleyball;
      default:
        return Icons.sports;
    }
  }

  static IconData _facilityIcon(String facility) {
    final lower = facility.toLowerCase();
    if (lower.contains('parkir')) return Icons.local_parking;
    if (lower.contains('mushola')) return Icons.mosque;
    if (lower.contains('toilet')) return Icons.wc;
    if (lower.contains('kantin')) return Icons.restaurant;
    if (lower.contains('wi-fi') || lower.contains('wifi')) return Icons.wifi;
    if (lower.contains('ruang ganti')) return Icons.checkroom_outlined;
    if (lower.contains('tribun')) return Icons.stadium_outlined;
    return Icons.check_circle_outline;
  }

  Future<void> _pickPhoto() async {
    final result = await CourtPhotoPickerSheet.show(
      context,
      hasExistingPhoto: _imageUrl != null && _imageUrl!.trim().isNotEmpty,
    );
    if (!mounted || result == null) return;

    setState(() {
      _imageUrl = result.cleared ? null : result.imageUrl;
    });

    if (result.cleared) {
      AppErrorMapper.showFeedback(context, 'Foto lapangan dihapus.');
    } else if (result.imageUrl != null) {
      AppErrorMapper.showFeedback(
        context,
        'Foto lapangan berhasil diperbarui.',
        isSuccess: true,
      );
    }
  }

  Future<void> _pickLocation() async {
    final picked = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute<LatLng>(
        builder: (_) => const CourtLocationPickerScreen(),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _latitude = picked.latitude;
      _longitude = picked.longitude;
    });
    AppErrorMapper.showFeedback(
      context,
      'Titik lokasi lapangan berhasil diperbarui.',
      isSuccess: true,
    );
  }

  Widget _sportChip(String value) {
    final selected = _sport == value;

    return CourtMatePressable(
      onTap: () => setState(() => _sport = value),
      borderRadius: BorderRadius.circular(999),
      pressedScale: 0.95,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? primary : elevated,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? primary : border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _sportIcon(value),
              size: 15,
              color: selected ? bg : secondary,
            ),
            const SizedBox(width: 6),
            Text(
              value,
              style: TextStyle(
                color: selected ? bg : secondary,
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _facilityChip(String value) {
    final selected = _selectedFacilities.contains(value);

    return CourtMatePressable(
      onTap: () => _toggleFacility(value),
      borderRadius: BorderRadius.circular(999),
      pressedScale: 0.95,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? primary : elevated,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? primary : border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _facilityIcon(value),
              size: 15,
              color: selected ? bg : secondary,
            ),
            const SizedBox(width: 6),
            Text(
              value,
              style: TextStyle(
                color: selected ? bg : secondary,
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _timeField(String label, TimeOfDay time, bool opening) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(label),
          InkWell(
            onTap: () => _pickTime(opening),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
              decoration: BoxDecoration(
                color: elevated,
                border: Border.all(color: border),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.access_time, color: primary, size: 17),
                  const SizedBox(width: 8),
                  Text(
                    _formatTime(time),
                    style: const TextStyle(color: text, fontSize: 14),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    if (_closeTime.hour < _openTime.hour ||
        (_closeTime.hour == _openTime.hour &&
            _closeTime.minute <= _openTime.minute)) {
      AppErrorMapper.showFeedback(
        context,
        'Jam tutup harus lebih besar dari jam buka.',
        isError: true,
      );
      return;
    }

    final courtId = widget.court['id']?.toString() ?? '';
    if (courtId.isEmpty) {
      AppErrorMapper.showFeedback(
        context,
        'ID lapangan tidak ditemukan.',
        isError: true,
      );
      return;
    }

    setState(() => _isSaving = true);

    final price = int.parse(
      _priceController.text.replaceAll(RegExp(r'[^0-9]'), ''),
    );

    final payload = {
      'name': _nameController.text.trim(),
      'sportTypes': [_sport],
      'addressDisplay': _addressController.text.trim(),
      'latitude': _latitude,
      'longitude': _longitude,
      'priceRules': {_sport: price},
      'facilities': _selectedFacilities.toList(),
      'openingHours': {
        'open': _formatTime(_openTime),
        'close': _formatTime(_closeTime),
        'days': (widget.court['openingHours'] is Map)
            ? List<String>.from(
                widget.court['openingHours']['days'] ??
                    [
                      'Senin',
                      'Selasa',
                      'Rabu',
                      'Kamis',
                      'Jumat',
                      'Sabtu',
                      'Minggu',
                    ],
              )
            : ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'],
      },
      'slotDuration': _duration,
      'description': _descriptionController.text.trim(),
      'verificationStatus':
          widget.court['verificationStatus']?.toString() ??
          'pending_verification',
      'isActive': _isActive,
      'imageUrl': _imageUrl ?? '',
    };

    try {
      await _courtRepository.updateCourt(courtId: courtId, payload: payload);

      if (!mounted) return;
      AppErrorMapper.showFeedback(
        context,
        'Perubahan lapangan berhasil disimpan.',
        isSuccess: true,
      );

      Navigator.pop(context, {...widget.court, ...payload, 'id': courtId});
    } catch (error) {
      if (!mounted) return;

      AppErrorMapper.showFeedback(
        context,
        'Gagal memperbarui lapangan: ${AppErrorMapper.toFriendlyMessage(error)}',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = _imageUrl ?? '';

    return Scaffold(
      backgroundColor: bg,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: Container(
          decoration: const BoxDecoration(
            color: bg,
            border: Border(bottom: BorderSide(color: border)),
          ),
          child: AppBar(
            backgroundColor: bg,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            toolbarHeight: 63,
            leadingWidth: 64,
            leading: Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Center(
                child: InkWell(
                  onTap: () => Navigator.pop(context),
                  borderRadius: BorderRadius.circular(11),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: border),
                    ),
                    child: const Icon(Icons.arrow_back, size: 19, color: text),
                  ),
                ),
              ),
            ),
            title: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Panel Pengelola',
                  style: TextStyle(
                    color: secondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                  ),
                ),
                Text(
                  'Edit Data Lapangan',
                  style: TextStyle(
                    color: text,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
            actions: [
              Center(
                child: Container(
                  margin: const EdgeInsets.only(right: 16),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: _isActive ? primary : secondary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _isActive ? 'Aktif' : 'Nonaktif',
                        style: TextStyle(
                          color: _isActive ? primary : secondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            // Operational status
            _card('Status Operasional', [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Aktifkan Lapangan untuk Reservasi',
                          style: TextStyle(
                            color: text,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Jika dinonaktifkan, mahasiswa tidak dapat melihat atau memesan slot baru.',
                          style: TextStyle(
                            color: secondary,
                            fontSize: 11,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _isActive,
                    activeThumbColor: bg,
                    activeTrackColor: primary,
                    inactiveThumbColor: secondary,
                    inactiveTrackColor: elevated,
                    onChanged: (value) => setState(() => _isActive = value),
                  ),
                ],
              ),
            ]),
            const SizedBox(height: 16),

            // Photo preview
            Container(
              decoration: BoxDecoration(
                color: surface,
                border: Border.all(color: border),
                borderRadius: BorderRadius.circular(20),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _pickPhoto,
                    child: SizedBox(
                      height: 150,
                      width: double.infinity,
                      child: CourtPhotoView(
                        imageUrl: imageUrl,
                        sportTypes: [_sport],
                        showBottomScrim: false,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Foto utama lapangan',
                            style: TextStyle(color: secondary, fontSize: 11),
                          ),
                        ),
                        TextButton(
                          onPressed: _pickPhoto,
                          child: const Text(
                            'Ganti',
                            style: TextStyle(color: text),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _imageUrl = null;
                            });
                          },
                          child: const Text(
                            'Hapus',
                            style: TextStyle(color: error),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Basic information
            _card('Informasi Dasar', [
              _field(
                label: 'Nama Lapangan',
                controller: _nameController,
                hint: 'Nama lapangan',
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama lapangan wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              _label('Jenis Olahraga'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _sports.map(_sportChip).toList(),
              ),
              const SizedBox(height: 16),
              _field(
                label: 'Alamat Lengkap',
                controller: _addressController,
                hint: 'Alamat lapangan',
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Alamat wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _pickLocation,
                style: OutlinedButton.styleFrom(
                  foregroundColor: text,
                  backgroundColor: elevated,
                  minimumSize: const Size(double.infinity, 48),
                  side: const BorderSide(color: border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.location_on_outlined, color: primary),
                    const SizedBox(width: 8),
                    const Expanded(child: Text('Ubah Titik Lokasi')),
                    Text(
                      '${_latitude.toStringAsFixed(4)}, ${_longitude.toStringAsFixed(4)}',
                      style: const TextStyle(
                        color: secondary,
                        fontSize: 11,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ]),
            const SizedBox(height: 16),

            // Operational details
            _card('Operasional & Fasilitas', [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _field(
                      label: 'Harga per Slot',
                      controller: _priceController,
                      hint: '120000',
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Harga wajib diisi';
                        }
                        if (int.tryParse(value) == null ||
                            int.parse(value) <= 0) {
                          return 'Harga tidak valid';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Durasi Slot'),
                        DropdownButtonFormField<int>(
                          initialValue: _duration,
                          dropdownColor: elevated,
                          style: const TextStyle(color: text, fontSize: 13),
                          decoration: _decoration('Durasi'),
                          items: const [
                            DropdownMenuItem(
                              value: 60,
                              child: Text('60 Menit'),
                            ),
                            DropdownMenuItem(
                              value: 90,
                              child: Text('90 Menit'),
                            ),
                            DropdownMenuItem(
                              value: 120,
                              child: Text('120 Menit'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _duration = value);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _timeField('Jam Buka', _openTime, true),
                  const SizedBox(width: 12),
                  _timeField('Jam Tutup', _closeTime, false),
                ],
              ),
              const SizedBox(height: 16),
              _label('Fasilitas Terpilih'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _facilities.map(_facilityChip).toList(),
              ),
              const SizedBox(height: 16),
              _field(
                label: 'Deskripsi Singkat',
                controller: _descriptionController,
                hint: 'Deskripsi fasilitas dan kondisi lapangan',
                maxLines: 4,
              ),
            ]),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            color: surface,
            border: Border(top: BorderSide(color: border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: text,
                    minimumSize: const Size(0, 48),
                    side: const BorderSide(color: border),
                  ),
                  child: const Text('Batalkan'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: bg,
                    minimumSize: const Size(0, 48),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text(
                          'Simpan Perubahan',
                          style: TextStyle(fontWeight: FontWeight.w700),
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
