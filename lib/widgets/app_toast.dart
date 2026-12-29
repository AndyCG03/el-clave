import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum AppToastType { success, error, info, warning }

class AppToast {
  const AppToast._();

  static void show(
    BuildContext context,
    String message, {
    AppToastType type = AppToastType.info,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    final icon = switch (type) {
      AppToastType.success => Icons.check_circle_rounded,
      AppToastType.error => Icons.error_rounded,
      AppToastType.warning => Icons.warning_amber_rounded,
      AppToastType.info => Icons.info_rounded,
    };
    final accent = switch (type) {
      AppToastType.success => AppColors.limeGreen,
      AppToastType.error => AppColors.unavailable,
      AppToastType.warning => AppColors.partial,
      AppToastType.info => Colors.white,
    };

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          elevation: 8,
          duration: const Duration(milliseconds: 3600),
          backgroundColor: AppColors.charcoal,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 18),
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          content: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: accent, width: 4)),
            ),
            child: Row(
              children: [
                Icon(icon, color: accent, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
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
