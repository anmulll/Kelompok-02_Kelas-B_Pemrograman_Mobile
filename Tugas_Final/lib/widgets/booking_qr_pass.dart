import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_theme.dart';
import 'courtmate_pressable.dart';

/// Komponen QR Check-in visual deterministik berbasis `bookingId`
/// (tanpa dependency eksternal) dengan tampilan ringkas yang dapat diketuk
/// untuk memperbesar QR saat check-in di lapangan.
class BookingQrPass extends StatelessWidget {
  const BookingQrPass({
    super.key,
    required this.bookingId,
    this.size = 64,
  });

  final String bookingId;
  final double size;

  void _openEnlargedQr(BuildContext context) {
    HapticFeedback.selectionClick();
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.88),
      builder: (dialogCtx) {
        return Dialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: AppColors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'PASS CHECK-IN LAPANGAN',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  bookingId.toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.textPrimary,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: SizedBox(
                    width: 210,
                    height: 210,
                    child: CustomPaint(
                      painter: _DeterministicQrPainter(seed: bookingId),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Tunjukkan QR ini ke pengelola lapangan saat tiba.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(dialogCtx),
                    child: const Text('Tutup'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return CourtMatePressable(
      onTap: () => _openEnlargedQr(context),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.textPrimary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: SizedBox(
                width: size,
                height: size,
                child: CustomPaint(
                  painter: _DeterministicQrPainter(seed: bookingId),
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PASS CHECK-IN QR',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Ketuk untuk perbesar QR saat tiba di lapangan.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11.5,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.open_in_full_rounded,
              size: 16,
              color: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }
}

class _DeterministicQrPainter extends CustomPainter {
  const _DeterministicQrPainter({required this.seed});

  final String seed;

  static const int _modules = 21;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / _modules;
    final darkPaint = Paint()..color = AppColors.background;

    void drawFinder(int originRow, int originCol) {
      for (int r = 0; r < 7; r++) {
        for (int c = 0; c < 7; c++) {
          final isOuter = r == 0 || r == 6 || c == 0 || c == 6;
          final isInner = r >= 2 && r <= 4 && c >= 2 && c <= 4;
          if (isOuter || isInner) {
            canvas.drawRect(
              Rect.fromLTWH(
                (originCol + c) * cell,
                (originRow + r) * cell,
                cell + 0.3,
                cell + 0.3,
              ),
              darkPaint,
            );
          }
        }
      }
    }

    bool isReserved(int r, int c) {
      if (r < 8 && c < 8) return true;
      if (r < 8 && c >= _modules - 8) return true;
      if (r >= _modules - 8 && c < 8) return true;
      return false;
    }

    drawFinder(0, 0);
    drawFinder(0, _modules - 7);
    drawFinder(_modules - 7, 0);

    int hash = 2166136261;
    for (final code in seed.codeUnits) {
      hash ^= code;
      hash = (hash * 16777619) & 0x7fffffff;
    }

    for (int r = 0; r < _modules; r++) {
      for (int c = 0; c < _modules; c++) {
        if (isReserved(r, c)) continue;
        if (r == 6 || c == 6) {
          if ((r + c).isEven) {
            canvas.drawRect(
              Rect.fromLTWH(c * cell, r * cell, cell + 0.3, cell + 0.3),
              darkPaint,
            );
          }
          continue;
        }
        final mix = ((hash ^ (r * 73856093) ^ (c * 19349663)) & 0x7fffffff);
        if (mix % 11 < 5) {
          canvas.drawRect(
            Rect.fromLTWH(c * cell, r * cell, cell + 0.3, cell + 0.3),
            darkPaint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DeterministicQrPainter oldDelegate) =>
      oldDelegate.seed != seed;
}
