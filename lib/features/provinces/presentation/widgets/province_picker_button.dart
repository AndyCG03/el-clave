import 'package:flutter/material.dart';

import '../../domain/entities/province.dart';
import '../province_scope.dart';
import 'province_picker_sheet.dart';

/// Botón compacto para abrir el selector de provincia.
class ProvincePickerButton extends StatelessWidget {
  const ProvincePickerButton({super.key, this.onSelected});

  final ValueChanged<Province>? onSelected;

  @override
  Widget build(BuildContext context) {
    final controller = ProvinceScope.of(context);
    final province = controller.effectiveProvince;
    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(14),
      elevation: 3,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () async {
          final selected = await showProvincePicker(context);
          if (selected != null) onSelected?.call(selected);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.location_on_outlined, size: 18),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  province.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.expand_more_rounded, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}
