import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_theme.dart';
import '../../../services/location_service.dart';

class CourtLocationPickerScreen extends StatefulWidget {
  const CourtLocationPickerScreen({super.key});

  @override
  State<CourtLocationPickerScreen> createState() =>
      _CourtLocationPickerScreenState();
}

class _CourtLocationPickerScreenState extends State<CourtLocationPickerScreen> {
  static const LatLng _fallbackCenter = LatLng(-5.1477, 119.4327);

  final MapController _mapController = MapController();
  LatLng? _selectedLocation;
  LatLng _cameraCenter = _fallbackCenter;
  bool _loadingLocation = true;
  bool _mapReady = false;
  String _locationMessage = 'Mencari lokasi perangkat...';

  @override
  void initState() {
    super.initState();
    _initializeLocation();
  }

  Future<void> _initializeLocation() async {
    final result = await LocationService().getLocationWithStatus();

    if (!mounted) return;

    if (result.hasCoordinates) {
      final position = LatLng(result.latitude!, result.longitude!);
      setState(() {
        _cameraCenter = position;
        _locationMessage = 'Peta dipusatkan pada lokasi perangkat. Tap peta untuk memilih titik lapangan.';
      });

      if (_mapReady) {
        _mapController.move(position, 15);
      }
    } else {
      setState(() {
        _locationMessage = 'Lokasi perangkat tidak tersedia. Geser peta ke lokasi lapangan lalu tap titiknya.';
      });
    }

    if (mounted) {
      setState(() => _loadingLocation = false);
    }
  }

  void _selectLocation(LatLng location) {
    setState(() => _selectedLocation = location);
  }

  Future<void> _centerOnUserLocation() async {
    final result = await LocationService().getLocationWithStatus();
    if (!mounted) return;

    if (!result.hasCoordinates) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lokasi perangkat tidak tersedia.')),
      );
      return;
    }

    final position = LatLng(result.latitude!, result.longitude!);
    _mapController.move(position, 15);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        title: const Text('Pilih Lokasi Lapangan'),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _cameraCenter,
              initialZoom: 14,
              onMapReady: () {
                _mapReady = true;
                if (_cameraCenter != _fallbackCenter) {
                  _mapController.move(_cameraCenter, 15);
                }
              },
              onTap: (_, location) => _selectLocation(location),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'id.courtmate.courtmate',
              ),
              if (_selectedLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _selectedLocation!,
                      width: 48,
                      height: 48,
                      child: const Icon(
                        Icons.location_pin,
                        color: AppColors.primary,
                        size: 48,
                      ),
                    ),
                  ],
                ),
              const RichAttributionWidget(
                alignment: AttributionAlignment.bottomRight,
                attributions: [
                  TextSourceAttribution('OpenStreetMap contributors'),
                ],
              ),
            ],
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Card(
                color: AppColors.surface,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.location_searching,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _loadingLocation
                              ? _locationMessage
                              : _locationMessage,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            right: 16,
            top: 100,
            child: FloatingActionButton.small(
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.primary,
              onPressed: _centerOnUserLocation,
              child: const Icon(Icons.my_location),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: SafeArea(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selectedLocation == null
                          ? 'Belum ada titik dipilih'
                          : 'Titik lokasi terpilih',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (_selectedLocation != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        '${_selectedLocation!.latitude.toStringAsFixed(6)}, '
                        '${_selectedLocation!.longitude.toStringAsFixed(6)}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _selectedLocation == null
                            ? null
                            : () => Navigator.pop(context, _selectedLocation),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.background,
                        ),
                        child: const Text('Gunakan Lokasi Ini'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
