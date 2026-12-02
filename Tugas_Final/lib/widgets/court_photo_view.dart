import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Menampilkan foto lapangan dari `imageUrl` (network URL, data URI base64,
/// atau asset lokal) dengan fallback otomatis ke foto bawaan berdasarkan
/// cabang olahraga dan overlay gelap solid opsional (tanpa gradient).
class CourtPhotoView extends StatelessWidget {
  const CourtPhotoView({
    super.key,
    required this.imageUrl,
    required this.sportTypes,
    this.showBottomScrim = true,
    this.scrimOpacity = 0.25,
  });

  final String? imageUrl;
  final List<String> sportTypes;
  final bool showBottomScrim;
  final double scrimOpacity;

  static final Map<String, Uint8List> _base64Cache = {};

  static Uint8List? decodeDataUri(String dataUri) {
    final cached = _base64Cache[dataUri];
    if (cached != null) return cached;

    final commaIndex = dataUri.indexOf(',');
    if (commaIndex == -1 || commaIndex >= dataUri.length - 1) return null;

    try {
      final bytes = base64Decode(dataUri.substring(commaIndex + 1));
      if (_base64Cache.length >= 24) {
        _base64Cache.remove(_base64Cache.keys.first);
      }
      _base64Cache[dataUri] = bytes;
      return bytes;
    } catch (_) {
      return null;
    }
  }

  static String fallbackAssetForSports(List<String> sports) {
    final normalized = sports.isNotEmpty ? sports.first.toLowerCase() : '';
    if (normalized.contains('badminton') || normalized.contains('bulutangkis')) {
      return 'assets/images/courts/badminton_nusantara.jpg';
    }
    if (normalized.contains('tenis') ||
        normalized.contains('tennis') ||
        normalized.contains('basket') ||
        normalized.contains('voli')) {
      return 'assets/images/courts/tenis_senayan.jpg';
    }
    return 'assets/images/courts/futsal_merdeka.jpg';
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = imageUrl?.trim() ?? '';
    final fallbackAsset = fallbackAssetForSports(sportTypes);

    Widget imageWidget;
    if (trimmed.startsWith('data:image/')) {
      final bytes = decodeDataUri(trimmed);
      if (bytes != null && bytes.isNotEmpty) {
        imageWidget = Image.memory(
          bytes,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => Image.asset(
            fallbackAsset,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _iconFallback(sportTypes),
          ),
        );
      } else {
        imageWidget = Image.asset(
          fallbackAsset,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _iconFallback(sportTypes),
        );
      }
    } else if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      imageWidget = Image.network(
        trimmed,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Image.asset(
          fallbackAsset,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _iconFallback(sportTypes),
        ),
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return ColoredBox(
            color: AppColors.surfaceElevated,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  fallbackAsset,
                  fit: BoxFit.cover,
                  color: Colors.black.withValues(alpha: 0.4),
                  colorBlendMode: BlendMode.darken,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
                const Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    } else {
      final assetPath = trimmed.isNotEmpty ? trimmed : fallbackAsset;
      imageWidget = Image.asset(
        assetPath,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Image.asset(
          fallbackAsset,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _iconFallback(sportTypes),
        ),
      );
    }

    if (!showBottomScrim) return imageWidget;

    return Stack(
      fit: StackFit.expand,
      children: [
        imageWidget,
        ColoredBox(
          color: AppColors.background.withValues(
            alpha: scrimOpacity.clamp(0.0, 0.45),
          ),
        ),
      ],
    );
  }

  Widget _iconFallback(List<String> sports) {
    final primary = sports.isNotEmpty ? sports.first.toLowerCase() : '';
    IconData icon = Icons.sports;
    if (primary.contains('futsal') || primary.contains('soccer')) {
      icon = Icons.sports_soccer;
    } else if (primary.contains('badminton')) {
      icon = Icons.sports_tennis;
    } else if (primary.contains('tenis') || primary.contains('tennis')) {
      icon = Icons.sports_tennis;
    } else if (primary.contains('basket')) {
      icon = Icons.sports_basketball;
    } else if (primary.contains('voli')) {
      icon = Icons.sports_volleyball;
    }
    return Container(
      color: AppColors.surfaceElevated,
      child: Center(
        child: Icon(
          icon,
          size: 40,
          color: AppColors.primary.withValues(alpha: 0.8),
        ),
      ),
    );
  }
}
