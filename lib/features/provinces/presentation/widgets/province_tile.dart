import 'package:flutter/material.dart';

import '../../domain/entities/province.dart';
import '../../../../theme/app_theme.dart';

class ProvinceTile extends StatelessWidget {
  const ProvinceTile({
    super.key,
    required this.province,
    required this.selected,
    required this.onTap,
  });

  final Province province;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: selected
          ? AppColors.limeGreen.withValues(alpha: 0.22)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        leading: Icon(
          selected
              ? Icons.location_on_rounded
              : Icons.location_on_outlined,
          color: selected
              ? theme.colorScheme.onSurface
              : theme.colorScheme.onSurfaceVariant,
        ),
        title: Text(
          province.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: province.cities.isEmpty
            ? null
            : Text(
                '${province.cities.length} '
                '${province.cities.length == 1 ? 'municipio' : 'municipios'}',
              ),
        trailing: selected
            ? Icon(
                Icons.check_circle_rounded,
                color: theme.colorScheme.onSurface,
              )
            : const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}
