import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_theme.dart';
import 'courtmate_brand_mark.dart';

/// Item navigasi terpadu untuk `CourtMateBottomNav` (dipakai Customer & Admin).
class CourtMateNavItem {
  const CourtMateNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// AppBar terpadu untuk Shell Customer & Admin agar bahasa desain,
/// tipografi, emblem brand, dan garis pemisah 100% konsisten.
class CourtMateShellAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const CourtMateShellAppBar({
    super.key,
    required this.eyebrow,
    required this.title,
    this.actions = const [],
  });

  final String eyebrow;
  final String title;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        toolbarHeight: 63,
        titleSpacing: 16,
        title: Row(
          children: [
            const CourtMateBrandMark(size: 38),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    eyebrow,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          ...actions,
          const SizedBox(width: 12),
        ],
      ),
    );
  }
}

/// Tombol aksi solid berbentuk kotak-bulat 38x38 untuk header Customer & Admin.
class CourtMateHeaderActionButton extends StatelessWidget {
  const CourtMateHeaderActionButton({
    super.key,
    required this.tooltip,
    required this.onTap,
    required this.icon,
    this.iconColor = AppColors.textPrimary,
    this.badgeCount = 0,
  });

  final String tooltip;
  final VoidCallback onTap;
  final IconData icon;
  final Color iconColor;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          borderRadius: BorderRadius.circular(11),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: AppColors.border),
            ),
            child: Center(
              child: badgeCount > 0
                  ? Badge.count(
                      count: badgeCount,
                      backgroundColor: AppColors.primary,
                      textColor: AppColors.background,
                      child: Icon(icon, size: 19, color: iconColor),
                    )
                  : Icon(icon, size: 19, color: iconColor),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom navigation bar solid melayang (floating pill dock) yang digunakan
/// seragam baik di sisi Customer maupun sisi Admin.
class CourtMateBottomNav extends StatelessWidget {
  const CourtMateBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.items,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<CourtMateNavItem> items;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(23),
              child: NavigationBar(
                height: 64,
                backgroundColor: AppColors.surface,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                indicatorColor: AppColors.primary,
                selectedIndex: selectedIndex,
                onDestinationSelected: (index) {
                  if (index != selectedIndex) {
                    HapticFeedback.selectionClick();
                  }
                  onDestinationSelected(index);
                },
                destinations: items
                    .map(
                      (item) => NavigationDestination(
                        icon: Icon(item.icon),
                        selectedIcon: Icon(item.selectedIcon),
                        label: item.label,
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Transisi perpindahan tab yang cair (fade + slight vertical slide).
class CourtMateTabBody extends StatelessWidget {
  const CourtMateTabBody({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        final slide = Tween<Offset>(
          begin: const Offset(0, 0.025),
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: slide, child: child),
        );
      },
      child: KeyedSubtree(
        key: ValueKey(index),
        child: child,
      ),
    );
  }
}
