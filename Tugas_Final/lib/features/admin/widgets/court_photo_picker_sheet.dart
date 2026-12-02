import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_error_mapper.dart';

class CourtPhotoPickResult {
  const CourtPhotoPickResult({this.imageUrl, this.cleared = false});

  final String? imageUrl;
  final bool cleared;
}

class _CourtPresetPhoto {
  const _CourtPresetPhoto({required this.label, required this.assetPath});

  final String label;
  final String assetPath;
}

/// Bottom sheet pemilih foto lapangan untuk Admin (Tambah & Edit Lapangan).
/// Mendukung Galeri, Kamera (dikompresi ke data URI base64 agar tersinkron
/// langsung ke Firestore di seluruh perangkat), serta Foto Preset bawaan.
class CourtPhotoPickerSheet {
  static const int maxEncodedBytes = 450 * 1024;

  static const List<_CourtPresetPhoto> _presets = [
    _CourtPresetPhoto(
      label: 'Futsal',
      assetPath: 'assets/images/courts/futsal_merdeka.jpg',
    ),
    _CourtPresetPhoto(
      label: 'Badminton',
      assetPath: 'assets/images/courts/badminton_nusantara.jpg',
    ),
    _CourtPresetPhoto(
      label: 'Tenis / Outdoor',
      assetPath: 'assets/images/courts/tenis_senayan.jpg',
    ),
  ];

  static Future<CourtPhotoPickResult?> show(
    BuildContext context, {
    required bool hasExistingPhoto,
    ImagePicker? imagePicker,
  }) async {
    final picker = imagePicker ?? ImagePicker();

    return showModalBottomSheet<CourtPhotoPickResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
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
                const SizedBox(height: 18),
                const Text(
                  'Pilih Foto Lapangan',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Gunakan foto asli dari perangkat atau pilih preset lapangan.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _sourceTile(
                        icon: Icons.photo_library_outlined,
                        title: 'Galeri',
                        subtitle: 'Pilih dari HP',
                        onTap: () => _pickFromSource(
                          sheetContext: sheetContext,
                          picker: picker,
                          source: ImageSource.gallery,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _sourceTile(
                        icon: Icons.photo_camera_outlined,
                        title: 'Kamera',
                        subtitle: 'Foto langsung',
                        onTap: () => _pickFromSource(
                          sheetContext: sheetContext,
                          picker: picker,
                          source: ImageSource.camera,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'FOTO PRESET BAWAAN',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: _presets.map((preset) {
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: preset == _presets.last ? 0 : 10,
                        ),
                        child: InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            Navigator.pop(
                              sheetContext,
                              CourtPhotoPickResult(imageUrl: preset.assetPath),
                            );
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.border),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SizedBox(
                                  height: 68,
                                  child: Image.asset(
                                    preset.assetPath,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 7,
                                  ),
                                  child: Text(
                                    preset.label,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                if (hasExistingPhoto) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        Navigator.pop(
                          sheetContext,
                          const CourtPhotoPickResult(cleared: true),
                        );
                      },
                      icon: const Icon(
                        Icons.delete_outline,
                        size: 18,
                        color: AppColors.error,
                      ),
                      label: const Text(
                        'Hapus Foto Terpilih',
                        style: TextStyle(color: AppColors.error),
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 44),
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  static Future<void> _pickFromSource({
    required BuildContext sheetContext,
    required ImagePicker picker,
    required ImageSource source,
  }) async {
    HapticFeedback.selectionClick();
    try {
      final XFile? file = await picker.pickImage(
        source: source,
        maxWidth: 960,
        maxHeight: 720,
        imageQuality: 70,
      );

      if (file == null) return;

      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        if (sheetContext.mounted) {
          AppErrorMapper.showFeedback(
            sheetContext,
            'File foto kosong atau tidak dapat dibaca.',
            isError: true,
          );
        }
        return;
      }

      if (bytes.length > maxEncodedBytes) {
        if (sheetContext.mounted) {
          AppErrorMapper.showFeedback(
            sheetContext,
            'Ukuran foto terlalu besar setelah kompresi. Pilih foto lain yang lebih ringan.',
            isError: true,
          );
        }
        return;
      }

      final mimeType = _inferMimeType(file.name);
      final dataUri = 'data:$mimeType;base64,${base64Encode(bytes)}';

      if (sheetContext.mounted) {
        Navigator.pop(sheetContext, CourtPhotoPickResult(imageUrl: dataUri));
      }
    } catch (error) {
      if (sheetContext.mounted) {
        AppErrorMapper.showFeedback(
          sheetContext,
          'Gagal membuka ${source == ImageSource.camera ? 'kamera' : 'galeri'}: '
          '${AppErrorMapper.toFriendlyMessage(error)}',
          isError: true,
        );
      }
    }
  }

  static String _inferMimeType(String filename) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  static Widget _sourceTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Icon(icon, color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
