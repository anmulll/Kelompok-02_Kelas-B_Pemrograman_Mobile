import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../widgets/courtmate_pressable.dart';

class SportCategoryList extends StatelessWidget {
  const SportCategoryList({
    super.key,
    required this.selectedSport,
    required this.onSelected,
  });

  final String? selectedSport;
  final ValueChanged<String?> onSelected;

  static const List<String> categories = [
    'Semua',
    'Futsal',
    'Badminton',
    'Basket',
    'Tenis',
    'Mini Soccer',
  ];

  static IconData _iconFor(String category) {
    switch (category) {
      case 'Semua':
        return Icons.grid_view_rounded;
      case 'Futsal':
      case 'Mini Soccer':
        return Icons.sports_soccer;
      case 'Badminton':
        return Icons.sports_tennis;
      case 'Basket':
        return Icons.sports_basketball;
      case 'Tenis':
        return Icons.sports_baseball;
      default:
        return Icons.sports;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = category == 'Semua'
              ? (selectedSport == null || selectedSport!.isEmpty)
              : selectedSport == category;

          return CourtMatePressable(
            borderRadius: BorderRadius.circular(999),
            pressedScale: 0.95,
            onTap: () {
              if (category == 'Semua') {
                onSelected(null);
              } else {
                onSelected(isSelected ? null : category);
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.border,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _iconFor(category),
                    size: 15,
                    color: isSelected
                        ? AppColors.background
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    category,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? AppColors.background
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
