import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/court_model.dart';
import 'maps_service.dart';

class PlacesServiceException implements Exception {
  const PlacesServiceException(this.message);
  final String message;

  @override
  String toString() => message;
}

class PlacesService {
  PlacesService({
    http.Client? httpClient,
    String? apiKey,
  }) : _httpClient = httpClient ?? http.Client(),
       _apiKey =
           apiKey ?? const String.fromEnvironment('GEOAPIFY_API_KEY');

  final http.Client _httpClient;
  final String _apiKey;

  bool get hasGeoapifyKey => _apiKey.trim().isNotEmpty;

  /// Selalu siap digunakan: memakai Geoapify jika key diisi,
  /// atau fallback ke OpenStreetMap Nominatim jika key kosong.
  bool get isConfigured => true;

  /// Mencari fasilitas olahraga umum (FR-004, C-03).
  /// - Jika `GEOAPIFY_API_KEY` terisi: panggil Geoapify Places API.
  /// - Jika kosong: fallback ke OpenStreetMap Nominatim.
  /// Semua hasil tempat umum selalu berstatus `canBeBooked == false` (FR-006).
  Future<List<CourtModel>> searchSportsPlaces({
    required String query,
    double? latitude,
    double? longitude,
    int radiusMeters = 5000,
  }) async {
    final targetLat = latitude ?? MapsService.defaultCenter.latitude;
    final targetLng = longitude ?? MapsService.defaultCenter.longitude;

    if (hasGeoapifyKey) {
      return _searchViaGeoapify(
        query: query,
        latitude: targetLat,
        longitude: targetLng,
        radiusMeters: radiusMeters,
      );
    }

    return _searchViaNominatim(
      query: query,
      latitude: targetLat,
      longitude: targetLng,
    );
  }

  Future<List<CourtModel>> _searchViaGeoapify({
    required String query,
    required double latitude,
    required double longitude,
    required int radiusMeters,
  }) async {
    final params = <String, String>{
      'categories': 'sport.sports_centre,sport.pitch,sport.stadium',
      'filter': 'circle:$longitude,$latitude,$radiusMeters',
      'bias': 'proximity:$longitude,$latitude',
      'limit': '20',
      'apiKey': _apiKey.trim(),
    };

    final trimmed = query.trim();
    if (trimmed.isNotEmpty) {
      params['name'] = trimmed;
    }

    final uri = Uri.https('api.geoapify.com', '/v2/places', params);
    final response = await _httpClient.get(uri);

    if (response.statusCode != 200) {
      throw PlacesServiceException(
        'Gagal menghubungi Geoapify Places (HTTP ${response.statusCode}).',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const PlacesServiceException(
        'Format respons Geoapify tidak valid.',
      );
    }

    final features = (decoded['features'] as List?) ?? const [];
    final now = DateTime.now();

    return features.whereType<Map<String, dynamic>>().map((feature) {
      final props = (feature['properties'] as Map<String, dynamic>?) ?? const {};
      final geometry =
          (feature['geometry'] as Map<String, dynamic>?) ?? const {};
      final coords = (geometry['coordinates'] as List?) ?? const [];

      final lng = ((props['lon'] as num?) ??
              (coords.isNotEmpty ? coords[0] as num? : null) ??
              0)
          .toDouble();
      final lat = ((props['lat'] as num?) ??
              (coords.length > 1 ? coords[1] as num? : null) ??
              0)
          .toDouble();

      final rawPlaceId = '${props['place_id'] ?? ''}'.trim();
      final fallbackId = '${lat.toStringAsFixed(5)}_${lng.toStringAsFixed(5)}';
      final placeId = rawPlaceId.isNotEmpty ? rawPlaceId : 'geo_$fallbackId';

      final name = (props['name'] as String?)?.trim().isNotEmpty == true
          ? (props['name'] as String).trim()
          : (props['address_line1'] as String?)?.trim().isNotEmpty == true
              ? (props['address_line1'] as String).trim()
              : 'Tempat Olahraga';

      final address = (props['formatted'] as String?)?.trim().isNotEmpty == true
          ? (props['formatted'] as String).trim()
          : (props['address_line2'] as String?) ?? '';

      final categories = ((props['categories'] as List?) ?? const [])
          .map((e) => e.toString())
          .join(' ');
      final inferredSports = _inferSportTypes('$name $categories', trimmed);

      return CourtModel(
        id: 'places_$placeId',
        name: name,
        placeId: placeId,
        sportTypes: inferredSports,
        addressDisplay: address,
        latitude: lat,
        longitude: lng,
        ownerId: '',
        verificationStatus: CourtVerificationStatus.pendingVerification,
        isActive: false,
        createdAt: now,
        updatedAt: now,
      );
    }).toList();
  }

  Future<List<CourtModel>> _searchViaNominatim({
    required String query,
    required double latitude,
    required double longitude,
  }) async {
    final trimmed = query.trim();
    final effectiveQuery = trimmed.isEmpty
        ? 'lapangan olahraga'
        : 'lapangan $trimmed';

    final left = (longitude - 0.12).toStringAsFixed(4);
    final top = (latitude + 0.12).toStringAsFixed(4);
    final right = (longitude + 0.12).toStringAsFixed(4);
    final bottom = (latitude - 0.12).toStringAsFixed(4);

    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'q': effectiveQuery,
      'format': 'jsonv2',
      'limit': '15',
      'addressdetails': '1',
      'viewbox': '$left,$top,$right,$bottom',
      'bounded': '0',
    });

    final response = await _httpClient.get(
      uri,
      headers: const {
        'User-Agent': 'CourtMate/1.0 (id.courtmate.courtmate)',
        'Accept': 'application/json',
      },
    );

    if (response.statusCode != 200) {
      throw PlacesServiceException(
        'Gagal menghubungi OpenStreetMap Nominatim (HTTP ${response.statusCode}).',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw const PlacesServiceException(
        'Format respons Nominatim tidak valid.',
      );
    }

    final now = DateTime.now();

    return decoded.whereType<Map<String, dynamic>>().map((item) {
      final lat = double.tryParse('${item['lat']}') ?? 0.0;
      final lng = double.tryParse('${item['lon']}') ?? 0.0;
      final rawPlaceId = '${item['place_id'] ?? ''}'.trim();
      final placeId = rawPlaceId.isNotEmpty
          ? 'osm_$rawPlaceId'
          : 'osm_${lat.toStringAsFixed(5)}_${lng.toStringAsFixed(5)}';

      final displayName = (item['display_name'] as String?) ?? '';
      final rawName = (item['name'] as String?)?.trim();
      final name = (rawName != null && rawName.isNotEmpty)
          ? rawName
          : (displayName.isNotEmpty
              ? displayName.split(',').first.trim()
              : 'Tempat Olahraga');

      final inferredSports = _inferSportTypes('$name $displayName', trimmed);

      return CourtModel(
        id: 'places_$placeId',
        name: name,
        placeId: placeId,
        sportTypes: inferredSports,
        addressDisplay: displayName,
        latitude: lat,
        longitude: lng,
        ownerId: '',
        verificationStatus: CourtVerificationStatus.pendingVerification,
        isActive: false,
        createdAt: now,
        updatedAt: now,
      );
    }).toList();
  }

  List<String> _inferSportTypes(String name, String query) {
    final combined = '${name.toLowerCase()} ${query.toLowerCase()}';
    final matched = <String>[];
    if (combined.contains('futsal')) matched.add('Futsal');
    if (combined.contains('badminton') || combined.contains('bulutangkis')) {
      matched.add('Badminton');
    }
    if (combined.contains('basket')) matched.add('Basket');
    if (combined.contains('tenis') || combined.contains('tennis')) {
      matched.add('Tenis');
    }
    if (combined.contains('mini soccer')) matched.add('Mini Soccer');
    if (matched.isEmpty) matched.add('Olahraga');
    return matched;
  }
}
