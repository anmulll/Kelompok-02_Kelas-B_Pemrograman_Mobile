import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/court_model.dart';
import '../../../providers/court_provider.dart';
import '../../../services/maps_service.dart';

class MapViewScreen extends StatefulWidget {
  const MapViewScreen({super.key, this.useMapPlaceholder = false});

  /// Digunakan saat widget testing tanpa network tile / platform view.
  final bool useMapPlaceholder;

  @override
  State<MapViewScreen> createState() => _MapViewScreenState();
}

class _MapViewScreenState extends State<MapViewScreen> {
  final MapsService _mapsService = MapsService();
  final TextEditingController _searchController = TextEditingController();
  final MapController _mapController = MapController();
  CourtModel? _selectedCourt;

  static final NumberFormat _rupiahFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<CourtProvider>();
      if (provider.courts.isNotEmpty && _selectedCourt == null) {
        setState(() => _selectedCourt = provider.courts.first);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  List<Marker> _buildMarkers(
    List<CourtModel> courts,
    CourtProvider provider,
    CourtModel? selected,
  ) {
    final markers = courts.map((court) {
      final isVerified = court.canBeBooked;
      final isSelected = selected?.id == court.id;
      final pinColor = isVerified ? AppColors.primary : AppColors.secondary;

      return Marker(
        point: LatLng(court.latitude, court.longitude),
        width: isSelected ? 46 : 38,
        height: isSelected ? 46 : 38,
        child: GestureDetector(
          onTap: () => setState(() => _selectedCourt = court),
          child: Container(
            decoration: BoxDecoration(
              color: pinColor,
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? Colors.white : AppColors.background,
                width: isSelected ? 2.5 : 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: pinColor.withValues(alpha: 0.4),
                  blurRadius: isSelected ? 10 : 6,
                ),
              ],
            ),
            child: Icon(
              isVerified ? Icons.sports_soccer : Icons.location_on,
              size: isSelected ? 22 : 18,
              color: AppColors.background,
            ),
          ),
        ),
      );
    }).toList();

    if (provider.hasUserLocation) {
      markers.add(
        Marker(
          point: LatLng(provider.userLatitude!, provider.userLongitude!),
          width: 22,
          height: 22,
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF38BDF8),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF38BDF8).withValues(alpha: 0.45),
                  blurRadius: 8,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return markers;
  }

  Future<void> _centerOnUserLocation() async {
    final provider = context.read<CourtProvider>();
    await provider.requestLocation();
    if (!mounted) return;

    if (provider.hasUserLocation) {
      if (!widget.useMapPlaceholder) {
        _mapController.move(
          LatLng(provider.userLatitude!, provider.userLongitude!),
          14.5,
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Izin lokasi belum aktif. Menampilkan pencarian teks sebagai fallback.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CourtProvider>();
    final courts = provider.courts;
    final selected = _selectedCourt != null &&
            courts.any((c) => c.id == _selectedCourt!.id)
        ? _selectedCourt
        : (courts.isNotEmpty ? courts.first : null);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: widget.useMapPlaceholder
                ? Container(
                    color: AppColors.background,
                    child: const Center(
                      child: Icon(
                        Icons.map,
                        size: 64,
                        color: AppColors.textMuted,
                      ),
                    ),
                  )
                : FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _mapsService.initialCenter(
                        latitude: provider.userLatitude ?? selected?.latitude,
                        longitude: provider.userLongitude ?? selected?.longitude,
                      ),
                      initialZoom: MapsService.defaultZoom,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: _mapsService.tileUrlTemplate,
                        userAgentPackageName: 'id.courtmate.courtmate',
                      ),
                      MarkerLayer(
                        markers: _buildMarkers(courts, provider, selected),
                      ),
                      RichAttributionWidget(
                        alignment: AttributionAlignment.bottomLeft,
                        attributions: [
                          const TextSourceAttribution(
                            '© OpenStreetMap contributors',
                          ),
                          if (_mapsService.hasGeoapifyKey)
                            const TextSourceAttribution(
                              'Powered by Geoapify',
                            ),
                        ],
                      ),
                    ],
                  ),
          ),

          // Floating Top Search Bar + Legend
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      InkWell(
                        onTap: () => Navigator.pop(context),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Icon(
                            Icons.arrow_back,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          onChanged: provider.setSearchQuery,
                          decoration: const InputDecoration(
                            hintText: 'Cari di area peta ini...',
                            prefixIcon: Icon(
                              Icons.search,
                              color: AppColors.textSecondary,
                            ),
                            fillColor: AppColors.surface,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Wrap(
                    spacing: 8,
                    children: [
                      _LegendPill(
                        color: AppColors.primary,
                        label: 'Terdaftar CourtMate',
                        textColor: AppColors.textPrimary,
                      ),
                      _LegendPill(
                        color: AppColors.secondary,
                        label: 'Umum (Maps)',
                        textColor: AppColors.textSecondary,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Tombol Lokasi Saya + Preview Bottom Sheet
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap: _centerOnUserLocation,
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.my_location,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Lokasi Saya',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (selected != null) ...[
                  const SizedBox(height: 12),
                  _SelectedVenueSheet(
                    court: selected,
                    distanceKm: provider.distanceKmFor(selected),
                    rupiahFormat: _rupiahFormat,
                    onOpenDetail: () {
                      Navigator.pushNamed(
                        context,
                        AppRoutes.courtDetail,
                        arguments: selected,
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendPill extends StatelessWidget {
  const _LegendPill({
    required this.color,
    required this.label,
    required this.textColor,
  });

  final Color color;
  final String label;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectedVenueSheet extends StatelessWidget {
  const _SelectedVenueSheet({
    required this.court,
    required this.distanceKm,
    required this.rupiahFormat,
    required this.onOpenDetail,
  });

  final CourtModel court;
  final double? distanceKm;
  final NumberFormat rupiahFormat;
  final VoidCallback onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final isVerified = court.canBeBooked;
    final sport = court.sportTypes.isNotEmpty ? court.sportTypes.first : 'Olahraga';
    final dist = distanceKm != null
        ? ' · ${distanceKm!.toStringAsFixed(1).replaceAll('.', ',')} km'
        : '';
    final price = court.startingHourlyPrice;
    final priceText = isVerified && price != null
        ? ' · Mulai ${rupiahFormat.format(price)}/jam'
        : ' · Informasi lapangan';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.borderHover,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: _buildThumbnail(isVerified),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isVerified
                            ? AppColors.primary.withValues(alpha: 0.15)
                            : AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: isVerified
                              ? Colors.transparent
                              : AppColors.border,
                        ),
                      ),
                      child: Text(
                        isVerified ? 'Terdaftar CourtMate' : 'Info Google Maps',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: isVerified
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      court.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$sport$dist$priceText',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onOpenDetail,
              child: const Text('Lihat Detail'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThumbnail(bool isVerified) {
    final fallback = Icon(
      Icons.sports_soccer,
      color: isVerified ? AppColors.primary : AppColors.secondary,
      size: 30,
    );
    final url = court.imageUrl?.trim();
    if (url == null || url.isEmpty) {
      return fallback;
    }
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      );
    }
    return Image.asset(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}
