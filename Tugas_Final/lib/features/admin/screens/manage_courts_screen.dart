import 'package:flutter/material.dart';

import '../../../models/court_model.dart';
import '../../../services/court_repository.dart';
import 'add_court_screen.dart';
import 'edit_court_screen.dart';

class ManageCourtsScreen extends StatefulWidget {
  const ManageCourtsScreen({super.key});

  @override
  State<ManageCourtsScreen> createState() => _ManageCourtsScreenState();
}

class _ManageCourtsScreenState extends State<ManageCourtsScreen> {
  static const Color backgroundColor = Color(0xFF0B0B0C);
  static const Color surfaceColor = Color(0xFF141516);
  static const Color elevatedColor = Color(0xFF1C1D1F);
  static const Color primaryColor = Color(0xFFC3F53C);
  static const Color textColor = Color(0xFFF2F3F0);
  static const Color secondaryColor = Color(0xFF8B8D88);
  static const Color borderColor = Color(0xFF232528);
  static const Color orangeColor = Color(0xFFF5A65B);
  static const Color redColor = Color(0xFFFF6B6B);

  final CourtRepository _courtRepository = CourtRepository();
  final Set<String> _processingCourts = {};

  String _formatPrice(int price) {
    final digits = price.toString();
    final result = StringBuffer();

    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        result.write('.');
      }
      result.write(digits[i]);
    }

    return 'Rp $result';
  }

  Future<void> _toggleCourt(CourtModel court) async {
    if (_processingCourts.contains(court.id)) return;

    final nextStatus = !court.isActive;

    setState(() => _processingCourts.add(court.id));

    try {
      await _courtRepository.setCourtActive(court: court, isActive: nextStatus);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nextStatus
                ? 'Lapangan berhasil diaktifkan.'
                : 'Lapangan berhasil dinonaktifkan.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengubah status lapangan: $error'),
          backgroundColor: redColor,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _processingCourts.remove(court.id));
      }
    }
  }

  Future<void> _addCourt() async {
    await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => const AddCourtScreen()),
    );
  }

  Map<String, dynamic> _toEditMap(CourtModel court) {
    return {
      'id': court.id,
      'name': court.name,
      'sportTypes': court.sportTypes,
      'addressDisplay': court.addressDisplay,
      'latitude': court.latitude,
      'longitude': court.longitude,
      'priceRules': court.priceRules,
      'facilities': court.facilities,
      'openingHours': court.openingHours,
      'ownerId': court.ownerId,
      'verificationStatus': court.verificationStatus.value,
      'isActive': court.isActive,
      'imageUrl': court.imageUrl,
      'description': court.description,
      'slotDuration': court.slotDuration,
      'createdAt': court.createdAt,
      'updatedAt': court.updatedAt,
    };
  }

  Future<void> _editCourt(CourtModel court) async {
    await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => EditCourtScreen(court: _toEditMap(court)),
      ),
    );
  }

  Widget _buildStatusBadge(CourtModel court) {
    final verified =
        court.verificationStatus == CourtVerificationStatus.verified;
    final rejected =
        court.verificationStatus == CourtVerificationStatus.rejected;

    final label = rejected
        ? 'Ditolak'
        : verified
        ? (court.isActive ? 'Aktif' : 'Nonaktif')
        : 'Menunggu Verifikasi';

    final color = rejected
        ? redColor
        : verified
        ? (court.isActive ? primaryColor : secondaryColor)
        : orangeColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: elevatedColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.7)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildCourtCard(CourtModel court) {
    final verified =
        court.verificationStatus == CourtVerificationStatus.verified;
    final active = court.isActive;
    final sport = court.sportTypes.isNotEmpty
        ? court.sportTypes.join(' � ')
        : 'Olahraga';
    final price = court.startingHourlyPrice ?? 0;
    final image = court.imageUrl ?? '';
    final processing = _processingCourts.contains(court.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 140,
            width: double.infinity,
            child: image.isNotEmpty
                ? Image.network(
                    image,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _buildImageFallback(sport),
                  )
                : _buildImageFallback(sport),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        sport.toUpperCase(),
                        style: const TextStyle(
                          color: secondaryColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    _buildStatusBadge(court),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  court.name,
                  style: const TextStyle(
                    color: textColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (court.addressDisplay.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    court.addressDisplay,
                    style: const TextStyle(color: secondaryColor, fontSize: 12),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 16),
                const Divider(color: borderColor, height: 1),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Tarif sewa',
                            style: TextStyle(
                              color: secondaryColor,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            price > 0
                                ? '${_formatPrice(price)}/jam'
                                : 'Belum tersedia',
                            style: TextStyle(
                              color: active ? textColor : secondaryColor,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (verified) ...[
                      if (processing)
                        const SizedBox(
                          width: 36,
                          height: 36,
                          child: Padding(
                            padding: EdgeInsets.all(8),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: primaryColor,
                            ),
                          ),
                        )
                      else
                        GestureDetector(
                          onTap: () => _toggleCourt(court),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 44,
                            height: 24,
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: active ? primaryColor : elevatedColor,
                              borderRadius: BorderRadius.circular(999),
                              border: active
                                  ? null
                                  : Border.all(color: borderColor),
                            ),
                            child: AnimatedAlign(
                              duration: const Duration(milliseconds: 180),
                              alignment: active
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  color: active
                                      ? backgroundColor
                                      : secondaryColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(width: 10),
                    ],
                    OutlinedButton.icon(
                      onPressed: () => _editCourt(court),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Edit'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: textColor,
                        backgroundColor: elevatedColor,
                        side: const BorderSide(color: borderColor),
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageFallback(String sport) {
    IconData icon;

    switch (sport) {
      case 'Badminton':
      case 'Tenis':
        icon = Icons.sports_tennis;
        break;
      case 'Basket':
        icon = Icons.sports_basketball;
        break;
      case 'Voli':
        icon = Icons.sports_volleyball;
        break;
      default:
        icon = Icons.sports_soccer;
    }

    return Container(
      color: elevatedColor,
      child: Center(
        child: Icon(icon, color: primaryColor.withValues(alpha: 0.6), size: 48),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
      ),
      child: const Column(
        children: [
          Icon(Icons.sports, color: secondaryColor, size: 48),
          SizedBox(height: 16),
          Text(
            'Belum ada lapangan',
            style: TextStyle(
              color: textColor,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Tambahkan lapangan pertama untuk mulai mengelola data.',
            textAlign: TextAlign.center,
            style: TextStyle(color: secondaryColor, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(Object error) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline, color: redColor, size: 40),
          const SizedBox(height: 12),
          const Text(
            'Gagal memuat data lapangan',
            style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            error.toString(),
            style: const TextStyle(color: secondaryColor, fontSize: 12),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => setState(() {}),
            icon: const Icon(Icons.refresh),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 80),
      child: Center(child: CircularProgressIndicator(color: primaryColor)),
    );
  }

  Widget _buildContent(List<CourtModel> courts) {
    final activeCount = courts.where((court) => court.isActive).length;
    final pendingCount = courts
        .where(
          (court) =>
              court.verificationStatus ==
              CourtVerificationStatus.pendingVerification,
        )
        .length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${courts.length} lapangan dikelola',
                style: const TextStyle(color: secondaryColor, fontSize: 12),
              ),
            ),
            Text(
              '$activeCount aktif',
              style: const TextStyle(
                color: primaryColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        if (pendingCount > 0) ...[
          const SizedBox(height: 8),
          Text(
            '$pendingCount menunggu verifikasi',
            style: const TextStyle(
              color: orangeColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 16),
        if (courts.isEmpty)
          _buildEmptyState()
        else
          ...courts.map(_buildCourtCard),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: StreamBuilder<List<CourtModel>>(
        stream: _courtRepository.watchAllCourtsForAdmin(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _buildErrorState(snapshot.error!);
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return _buildLoadingState();
          }

          return _buildContent(snapshot.data ?? const []);
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addCourt,
        backgroundColor: primaryColor,
        foregroundColor: backgroundColor,
        icon: const Icon(Icons.add),
        label: const Text(
          'Tambah Lapangan',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
