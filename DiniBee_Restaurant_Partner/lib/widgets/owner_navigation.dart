import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../core/owner_navigation_config.dart';
import '../features/session/state/owner_session_provider.dart';

class OwnerBottomNavigation extends StatelessWidget {
  const OwnerBottomNavigation({
    required this.items,
    required this.currentIndex,
    required this.onSelected,
    super.key,
  });

  final List<OwnerNavigationItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final navBg = isDark ? AppColors.darkSurface : Colors.white;
    final navBorder = isDark ? AppColors.darkBorder : AppColors.border;
    final unselectedColor = isDark ? AppColors.darkMuted : AppColors.body;

    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Container(
            height: 72,
            margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            decoration: BoxDecoration(
              color: navBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: navBorder),
              boxShadow: [
                BoxShadow(
                  color: isDark ? Colors.black45 : const Color(0x100B1220),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: List.generate(items.length, (index) {
                final item = items[index];
                final selected = index == currentIndex;
                return Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => onSelected(index),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          selected ? item.selectedIcon : item.icon,
                          color: selected ? AppColors.primary : unselectedColor,
                          size: 22,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: selected ? AppColors.primary : unselectedColor,
                            fontSize: item.label.length > 11 ? 7.5 : 9,
                            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class DetailPageScaffold extends StatelessWidget {
  const DetailPageScaffold({
    required this.body,
    this.currentIndex = 0,
    this.currentModule,
    required this.onRootSelected,
    this.backgroundColor,
    this.resizeToAvoidBottomInset = true,
    super.key,
  });

  final Widget body;
  final int currentIndex;
  final OwnerModule? currentModule;
  final ValueChanged<int> onRootSelected;
  final Color? backgroundColor;
  final bool resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) {
    final items = ownerNavigationItems(
      context.watch<OwnerSessionProvider>().services,
    );
    final activeModule = currentModule ?? ownerModuleFromLegacyIndex(currentIndex);
    final dynamicCurrentIndex = items.indexWhere(
      (item) => item.module == activeModule,
    );
    final safeCurrentIndex = dynamicCurrentIndex < 0 ? 0 : dynamicCurrentIndex;

    return Scaffold(
      backgroundColor: backgroundColor ?? Theme.of(context).scaffoldBackgroundColor,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      body: SafeArea(child: body),
      bottomNavigationBar: OwnerBottomNavigation(
        items: items,
        currentIndex: safeCurrentIndex,
        onSelected: (index) {
          if (index == safeCurrentIndex) {
            Navigator.maybePop(context);
            return;
          }
          onRootSelected(index);
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
      ),
    );
  }
}
