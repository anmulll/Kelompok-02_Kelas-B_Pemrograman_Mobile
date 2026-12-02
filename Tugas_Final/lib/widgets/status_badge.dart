import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/booking_model.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final BookingStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      BookingStatus.pendingPayment => ('Menunggu Pembayaran', AppColors.tertiary),
      BookingStatus.confirmed => ('Terkonfirmasi', AppColors.primary),
      BookingStatus.paymentFailed => ('Pembayaran Gagal', AppColors.error),
      BookingStatus.expired => ('Kedaluwarsa', AppColors.textSecondary),
      BookingStatus.cancelled => ('Dibatalkan', AppColors.error),
      BookingStatus.completed => ('Selesai', AppColors.secondary),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
