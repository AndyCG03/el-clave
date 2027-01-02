import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../../../../theme/theme_controller.dart';
import '../../../../widgets/brand_logo.dart';
import '../../domain/entities/home_section.dart';
import 'home_section_ui.dart';

/// Barra lateral de navegación para la versión web.
///
/// En anchos reducidos se colapsa a una barra de iconos para dejar espacio
/// al mapa y a la lista de lugares.
class WebSidebar extends StatelessWidget {
  const WebSidebar({
    super.key,
    required this.current,
    required this.onSelected,
  });

  final HomeSection current;
  final ValueChanged<HomeSection> onSelected;

  static const double expandedWidth = 248;
  static const double compactWidth = 76;
  static const double compactBreakpoint = 1024;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final compact = MediaQuery.sizeOf(context).width < compactBreakpoint;

    return Container(
      width: compact ? compactWidth : expandedWidth,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          right: BorderSide(color: theme.dividerColor),
        ),
      ),
      child: SafeArea(
        right: false,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 12 : 16,
            vertical: 20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(compact ? 0 : 8, 4, 0, 28),
                child: Align(
                  alignment:
                      compact ? Alignment.center : Alignment.centerLeft,
                  child: compact
                      ? const BrandLogo(
                          variant: BrandLogoVariant.icon,
                          height: 34,
                        )
                      : const BrandLogo(height: 28),
                ),
              ),
              for (final section in HomeSection.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: _SidebarItem(
                    section: section,
                    selected: section == current,
                    compact: compact,
                    isDark: isDark,
                    onTap: () => onSelected(section),
                  ),
                ),
              const Spacer(),
              Divider(color: theme.dividerColor, height: 24),
              const _ThemeToggle(),
              if (!compact)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 16, 8, 4),
                  child: Text(
                    'Donde se resuelve.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.gray,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.section,
    required this.selected,
    required this.compact,
    required this.isDark,
    required this.onTap,
  });

  final HomeSection section;
  final bool selected;
  final bool compact;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedBackground =
        isDark ? AppColors.limeGreen : AppColors.electricPurple;
    final selectedForeground =
        isDark ? AppColors.charcoal : Colors.white;
    final selectedIcon =
        isDark ? AppColors.charcoal : AppColors.limeGreen;

    final item = Material(
      color: selected ? selectedBackground : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        hoverColor: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : Colors.black.withValues(alpha: 0.04),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 0 : 14,
            vertical: 12,
          ),
          child: Row(
            mainAxisAlignment:
                compact ? MainAxisAlignment.center : MainAxisAlignment.start,
            children: [
              Icon(
                selected ? section.activeIcon : section.icon,
                size: 20,
                color: selected ? selectedIcon : AppColors.gray,
              ),
              if (!compact) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    section.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontSize: 14,
                      fontWeight:
                          selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected
                          ? selectedForeground
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    if (!compact) return item;
    return Tooltip(message: section.label, child: item);
  }
}

class _ThemeToggle extends StatelessWidget {
  const _ThemeToggle();

  @override
  Widget build(BuildContext context) {
    final controller = ThemeControllerScope.of(context);
    final compact = MediaQuery.sizeOf(context).width < WebSidebar.compactBreakpoint;

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: controller,
      builder: (context, mode, _) {
        final isDark = mode == ThemeMode.dark;
        void toggle(value) => controller.setMode(
              value ? ThemeMode.dark : ThemeMode.light,
            );

        if (compact) {
          return IconButton(
            tooltip: isDark ? 'Modo claro' : 'Modo oscuro',
            onPressed: () => toggle(!isDark),
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              color: AppColors.gray,
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              Icon(
                isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                size: 18,
                color: AppColors.gray,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Modo oscuro',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              Switch(
                value: isDark,
                onChanged: toggle,
                activeThumbColor: AppColors.charcoal,
                activeTrackColor: AppColors.limeGreen,
              ),
            ],
          ),
        );
      },
    );
  }
}
