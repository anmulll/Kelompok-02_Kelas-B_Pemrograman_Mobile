import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Memetakan exception teknis (Pigeon / Firebase / jaringan) menjadi pesan
/// Bahasa Indonesia yang ringkas dan ramah pengguna tanpa stack trace mentah.
class AppErrorMapper {
  AppErrorMapper._();

  static String toFriendlyMessage(
    Object error, {
    String fallback = 'Terjadi kendala. Silakan coba lagi.',
  }) {
    if (error is FirebaseFunctionsException) {
      final serverMessage = error.message?.trim();
      if (serverMessage != null && serverMessage.isNotEmpty) {
        return serverMessage;
      }
      return switch (error.code) {
        'permission-denied' =>
          'Akses ditolak. Pastikan Anda menggunakan akun yang berwenang.',
        'unauthenticated' =>
          'Sesi berakhir. Silakan login kembali untuk melanjutkan.',
        'invalid-argument' => 'Data yang dimasukkan tidak valid.',
        'failed-precondition' =>
          'Aksi tidak dapat dilakukan pada status data saat ini.',
        'not-found' => 'Data yang diminta tidak ditemukan.',
        'already-exists' => 'Data sudah tersedia sebelumnya.',
        'unavailable' || 'deadline-exceeded' =>
          'Server sedang sibuk atau koneksi terputus. Coba sesaat lagi.',
        _ => fallback,
      };
    }

    if (error is FirebaseAuthException) {
      return switch (error.code) {
        'user-not-found' || 'wrong-password' || 'invalid-credential' =>
          'Email atau kata sandi tidak sesuai.',
        'email-already-in-use' => 'Email sudah terdaftar.',
        'weak-password' => 'Kata sandi minimal 6 karakter.',
        'invalid-email' => 'Format email tidak valid.',
        'too-many-requests' =>
          'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.',
        'network-request-failed' =>
          'Koneksi internet bermasalah. Periksa jaringan Anda.',
        _ => error.message?.trim().isNotEmpty == true ? error.message!.trim() : fallback,
      };
    }

    final raw = error.toString().trim();
    if (raw.isEmpty) return fallback;

    // Potong stack trace / prefix Pigeon atau PlatformException
    final firstLine = raw.split('\n').first.trim();
    final cleaned = firstLine
        .replaceFirst(RegExp(r'^Exception:\s*'), '')
        .replaceFirst(RegExp(r'^\[firebase_functions/[^\]]+\]\s*'), '')
        .replaceFirst(RegExp(r'^\[firebase_auth/[^\]]+\]\s*'), '')
        .trim();

    if (cleaned.isEmpty ||
        cleaned.contains('#0 ') ||
        cleaned.contains('package:') ||
        cleaned.length > 180) {
      return fallback;
    }

    return cleaned;
  }

  /// Menampilkan SnackBar melayang bergaya Stitch dengan kontras tinggi.
  static void showFeedback(
    BuildContext context,
    String message, {
    bool isError = false,
    bool isSuccess = false,
    Duration duration = const Duration(seconds: 3),
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    final Color accentColor;
    final IconData icon;
    if (isError) {
      accentColor = AppColors.error;
      icon = Icons.error_outline;
    } else if (isSuccess) {
      accentColor = AppColors.primary;
      icon = Icons.check_circle_outline;
    } else {
      accentColor = AppColors.tertiary;
      icon = Icons.info_outline;
    }

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: duration,
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.surfaceElevated,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: accentColor.withValues(alpha: 0.7)),
          ),
          content: Row(
            children: [
              Icon(icon, size: 20, color: accentColor),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }
}
