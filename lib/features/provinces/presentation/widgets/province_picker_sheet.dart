import 'dart:developer' as developer;

import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../../../../widgets/app_toast.dart';
import '../../domain/entities/province.dart';
import '../province_scope.dart';
import 'province_tile.dart';

/// Abre el selector de provincia y persiste la selección en el controller.
///
/// Devuelve la provincia seleccionada o `null` si el usuario cerró sin
/// elegir o si no se pudo guardar la preferencia.
Future<Province?> showProvincePicker(BuildContext context) async {
  final controller = ProvinceScope.of(context);
  final selected = await showModalBottomSheet<Province>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (_) => ProvincePickerSheet(
      provinces: controller.provinces,
      selectedProvinceId: controller.effectiveProvince.id,
    ),
  );
  if (selected == null) return null;
  try {
    await controller.selectProvince(selected);
    if (context.mounted) {
      AppToast.show(
        context,
        'Provincia preferida: ${selected.name}.',
        type: AppToastType.success,
      );
    }
    return selected;
  } catch (error, stackTrace) {
    developer.log(
      'No se pudo guardar la provincia preferida: $error',
      name: 'ElClave.Provinces',
      error: error,
      stackTrace: stackTrace,
    );
    if (context.mounted) {
      AppToast.show(
        context,
        'No se pudo guardar la provincia preferida.',
        type: AppToastType.error,
      );
    }
    return null;
  }
}

class ProvincePickerSheet extends StatefulWidget {
  const ProvincePickerSheet({
    super.key,
    required this.provinces,
    required this.selectedProvinceId,
  });

  final List<Province> provinces;
  final String selectedProvinceId;

  @override
  State<ProvincePickerSheet> createState() => _ProvincePickerSheetState();
}

class _ProvincePickerSheetState extends State<ProvincePickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Province> get _filteredProvinces {
    final query = _normalize(_query.trim());
    if (query.isEmpty) return widget.provinces;
    return widget.provinces
        .where((province) => _normalize(province.name).contains(query))
        .toList(growable: false);
  }

  static String _normalize(String value) => value
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u')
      .replaceAll('ü', 'u')
      .replaceAll('ñ', 'n');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filtered = _filteredProvinces;
    final mediaQuery = MediaQuery.of(context);
    final maxHeight = mediaQuery.size.height * 0.72;
    final sheetHeight =
        (maxHeight - mediaQuery.viewInsets.bottom).clamp(280.0, maxHeight);

    return Padding(
      padding: EdgeInsets.only(bottom: mediaQuery.viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: sheetHeight.toDouble(),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Elige tu provincia',
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cerrar',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: const InputDecoration(
                    hintText: 'Buscar provincia',
                    prefixIcon: Icon(Icons.search_rounded, size: 20),
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  textInputAction: TextInputAction.search,
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          widget.provinces.isEmpty
                              ? 'No hay provincias disponibles.'
                              : 'No encontramos esa provincia.',
                          style: const TextStyle(color: AppColors.gray),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 4),
                        itemBuilder: (context, index) {
                          final province = filtered[index];
                          return ProvinceTile(
                            province: province,
                            selected:
                                province.id == widget.selectedProvinceId,
                            onTap: () => Navigator.of(context).pop(province),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
