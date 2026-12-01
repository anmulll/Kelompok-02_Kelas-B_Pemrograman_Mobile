import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

class MapsService {
  MapsService({String? geoapifyApiKey})
      : _geoapifyApiKey =
            geoapifyApiKey ?? const String.fromEnvironment('GEOAPIFY_API_KEY');

  static const LatLng defaultCenter = LatLng(-5.1343, 119.4882);
  static const double defaultZoom = 13.5;

  final String _geoapifyApiKey;

  bool get hasGeoapifyKey => _geoapifyApiKey.trim().isNotEmpty;

  /// Tile URL gelap Geoapify Dark Matter jika API key diisi,
  /// atau fallback ke OpenStreetMap standar jika key kosong.
  String get tileUrlTemplate {
    if (hasGeoapifyKey) {
      return 'https://maps.geoapify.com/v1/tile/dark-matter-dark-grey/{z}/{x}/{y}.png?apiKey=${_geoapifyApiKey.trim()}';
    }
    return 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  }

  LatLng initialCenter({double? latitude, double? longitude}) {
    if (latitude != null && longitude != null) {
      return LatLng(latitude, longitude);
    }
    return defaultCenter;
  }

  Future<bool> openInExternalMaps({
    required double latitude,
    required double longitude,
    required String label,
  }) async {
    final encodedLabel = Uri.encodeComponent(label);
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude($encodedLabel)',
    );
    if (await canLaunchUrl(uri)) {
      return launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    return false;
  }
}
