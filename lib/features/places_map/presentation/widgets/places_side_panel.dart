import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../../../../widgets/availability_badge.dart';
import '../../../../widgets/branded_loader.dart';
import '../../domain/entities/map_place.dart';
import '../mappers/map_place_ui.dart';

/// Panel lateral con búsqueda, filtros por actividad y lista de lugares.
class PlacesSidePanel extends StatefulWidget {
  const PlacesSidePanel({
    super.key,
    required this.places,
    required this.totalCount,
    required this.loading,
    required this.error,
    required this.refreshing,
    required this.query,
    required this.selectedActivities,
    required this.selectedPlace,
    required this.onQueryChanged,
    required this.onToggleActivity,
    required this.onSelectPlace,
    required this.onOpenDetail,
    required this.onDirections,
    required this.onReload,
    required this.onRefresh,
  });

  final List<MapPlace> places;
  final int totalCount;
  final bool loading;
  final Object? error;
  final bool refreshing;
  final String query;
  final Set<MapPlaceActivity> selectedActivities;
  final MapPlace? selectedPlace;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<MapPlaceActivity> onToggleActivity;
  final ValueChanged<MapPlace> onSelectPlace;
  final ValueChanged<MapPlace> onOpenDetail;
  final ValueChanged<MapPlace> onDirections;
  final VoidCallback onReload;
  final VoidCallback onRefresh;

  static const double tileHeight = 100;
  static const double tileSpacing = 8;

  @override
  State<PlacesSidePanel> createState() => _PlacesSidePanelState();
}

class _PlacesSidePanelState extends State<PlacesSidePanel> {
  late final TextEditingController _searchController;
  final ScrollController _listController = ScrollController();

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.query);
  }

  @override
  void didUpdateWidget(covariant PlacesSidePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.query != _searchController.text) {
      _searchController.text = widget.query;
    }
    if (oldWidget.selectedPlace?.id != widget.selectedPlace?.id &&
        widget.selectedPlace != null) {
      _scrollToSelected();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _listController.dispose();
    super.dispose();
  }

  void _scrollToSelected() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_listController.hasClients) return;
      final index = widget.places.indexWhere(
        (place) => place.id == widget.selectedPlace?.id,
      );
      if (index < 0) return;
      final position = _listController.position;
      const extent =
          PlacesSidePanel.tileHeight + PlacesSidePanel.tileSpacing;
      final target = ((index - 1) * extent)
          .clamp(0.0, position.maxScrollExtent)
          .toDouble();
      _listController.animateTo(
        target,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    });
  }

  String get _subtitle {
    if (widget.loading) return 'Cargando lugares…';
    if (widget.error != null && widget.places.isEmpty) {
      return 'No se pudieron cargar';
    }
    if (widget.totalCount == 0) return 'Sin lugares publicados';
    final filtering =
        widget.query.trim().isNotEmpty || widget.selectedActivities.isNotEmpty;
    if (filtering && widget.places.length != widget.totalCount) {
      return '${widget.places.length} de ${widget.totalCount} lugares';
    }
    return widget.totalCount == 1
        ? '1 lugar'
        : '${widget.totalCount} lugares';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final panelColor = theme.cardTheme.color ?? theme.colorScheme.surface;
    final filtering =
        widget.query.trim().isNotEmpty || widget.selectedActivities.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: panelColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.dividerColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Lugares', style: theme.textTheme.titleLarge),
                      const SizedBox(height: 2),
                      Text(
                        _subtitle,
                        style: theme.textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Actualizar lugares',
                  onPressed: widget.refreshing ? null : widget.onRefresh,
                  icon: widget.refreshing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.limeGreen,
                          ),
                        )
                      : const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: TextField(
              controller: _searchController,
              onChanged: widget.onQueryChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Buscar lugar, actividad o precio',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: widget.query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Limpiar búsqueda',
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          widget.onQueryChanged('');
                        },
                      ),
                filled: true,
                fillColor: isDark
                    ? const Color(0xFF222222)
                    : AppColors.warmWhite,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 13),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: theme.dividerColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: isDark ? AppColors.limeGreen : AppColors.charcoal,
                    width: 1.4,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 54,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: MapPlaceActivity.values.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final activity = MapPlaceActivity.values[index];
                return SizedBox(
                  height: 42,
                  child: FilterChip(
                    label: Text(activity.label),
                    avatar: Icon(activity.icon, size: 16),
                    selected: widget.selectedActivities.contains(activity),
                    showCheckmark: false,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onSelected: (_) => widget.onToggleActivity(activity),
                  ),
                );
              },
            ),
          ),
          Expanded(child: _buildList(context, isDark, filtering)),
          if (widget.selectedPlace != null)
            _SelectedPlaceFooter(
              place: widget.selectedPlace!,
              onDirections: () => widget.onDirections(widget.selectedPlace!),
              onOpenDetail: () => widget.onOpenDetail(widget.selectedPlace!),
            ),
        ],
      ),
    );
  }

  Widget _buildList(BuildContext context, bool isDark, bool filtering) {
    if (widget.loading) {
      return const Center(child: BrandedLoader());
    }
    if (widget.error != null && widget.places.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded,
                  size: 32, color: AppColors.gray),
              const SizedBox(height: 10),
              const Text(
                'No se pudieron cargar los lugares.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: widget.onReload,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }
    if (widget.places.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.search_off_rounded,
                  size: 32, color: AppColors.gray),
              const SizedBox(height: 10),
              Text(
                filtering
                    ? 'No hay lugares que coincidan con tu búsqueda.'
                    : 'Todavía no hay lugares publicados.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.gray),
              ),
            ],
          ),
        ),
      );
    }
    return ListView.separated(
      controller: _listController,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      itemCount: widget.places.length,
      separatorBuilder: (_, __) =>
          const SizedBox(height: PlacesSidePanel.tileSpacing),
      itemBuilder: (context, index) {
        final place = widget.places[index];
        return SizedBox(
          height: PlacesSidePanel.tileHeight,
          child: _PlaceListTile(
            place: place,
            selected: widget.selectedPlace?.id == place.id,
            isDark: isDark,
            onTap: () => widget.onSelectPlace(place),
            onOpenDetail: () => widget.onOpenDetail(place),
          ),
        );
      },
    );
  }
}

class _PlaceListTile extends StatelessWidget {
  const _PlaceListTile({
    required this.place,
    required this.selected,
    required this.isDark,
    required this.onTap,
    required this.onOpenDetail,
  });

  final MapPlace place;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;
  final VoidCallback onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final background = selected
        ? (isDark
            ? AppColors.limeGreen.withValues(alpha: 0.14)
            : AppColors.electricPurple.withValues(alpha: 0.06))
        : (isDark ? const Color(0xFF202020) : AppColors.warmWhite);

    return Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? AppColors.limeGreen : theme.dividerColor,
          width: selected ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Color(place.placeholderColorValue),
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.storefront_rounded,
                  size: 26,
                  color: AppColors.electricPurple.withValues(alpha: 0.45),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            place.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontSize: 15),
                          ),
                        ),
                        if (place.priceLabel.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Text(
                            place.priceLabel,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.gray,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Flexible(
                          child: AvailabilityBadge(
                            availability: place.availability.legacyValue,
                            compact: true,
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (place.hasWifi)
                          const _MiniConditionIcon(Icons.wifi_rounded),
                        if (place.hasPower)
                          const _MiniConditionIcon(Icons.power_rounded),
                        if (place.hasAc)
                          const _MiniConditionIcon(Icons.ac_unit_rounded),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(Icons.place_outlined,
                            size: 13, color: AppColors.gray),
                        const SizedBox(width: 2),
                        Text(
                          place.distanceLabel,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.gray,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Icon(Icons.star_rounded,
                            size: 14, color: AppColors.limeGreen),
                        const SizedBox(width: 2),
                        Text(
                          place.rating.toStringAsFixed(1),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Ver detalle',
                onPressed: onOpenDetail,
                icon: const Icon(Icons.chevron_right_rounded,
                    color: AppColors.gray),
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 32,
                  height: 32,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniConditionIcon extends StatelessWidget {
  const _MiniConditionIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Icon(icon, size: 14, color: AppColors.gray),
    );
  }
}

class _SelectedPlaceFooter extends StatelessWidget {
  const _SelectedPlaceFooter({
    required this.place,
    required this.onDirections,
    required this.onOpenDetail,
  });

  final MapPlace place;
  final VoidCallback onDirections;
  final VoidCallback onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        border: Border(top: BorderSide(color: theme.dividerColor)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.place_rounded,
                size: 18,
                color: place.availability.color,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  place.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                place.distanceLabel,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onDirections,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 13,
                    ),
                  ),
                  icon: const Icon(Icons.navigation_rounded, size: 17),
                  label: const Text(
                    'Cómo llegar',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onOpenDetail,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 13,
                    ),
                  ),
                  icon: const Icon(Icons.open_in_new_rounded, size: 17),
                  label: const Text(
                    'Ver detalle',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
