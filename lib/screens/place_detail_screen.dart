import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/place.dart';
import '../data/supabase_client.dart';
import '../data/user_data_service.dart';
import '../services/location_service.dart';
import '../theme/app_theme.dart';
import '../widgets/availability_badge.dart';
import '../widgets/app_toast.dart';
import '../widgets/branded_loader.dart';

class PlaceDetailScreen extends StatefulWidget {
  final Place place;
  const PlaceDetailScreen({super.key, required this.place});

  @override
  State<PlaceDetailScreen> createState() => _PlaceDetailScreenState();
}

class _PlaceDetailScreenState extends State<PlaceDetailScreen> {
  bool _saved = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadSavedState();
  }

  Future<void> _loadSavedState() async {
    try {
      final saved = await UserDataService().isFavorite(widget.place.id);
      if (mounted) setState(() => _saved = saved);
    } catch (_) {}
  }

  Future<void> _openDirections() async {
    double? originLat;
    double? originLng;
    try {
      final result = await LocationService().getCurrentLocation();
      originLat = result.point.latitude;
      originLng = result.point.longitude;
    } on LocationFailure {
      // Google Maps can still open with the destination only.
    }
    final destination = '${widget.place.lat},${widget.place.lng}';
    final uri = originLat == null || originLng == null
        ? Uri.parse('https://www.google.com/maps/search/?api=1&query=$destination')
        : Uri.parse(
            'https://www.google.com/maps/dir/?api=1'
            '&origin=$originLat,$originLng'
            '&destination=$destination'
            '&travelmode=driving',
          );
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && mounted) {
      AppToast.show(context, 'No se pudo abrir Google Maps.', type: AppToastType.error);
    }
  }

  Future<void> _sharePlace() async {
    final place = widget.place;
    final text = '${place.name} — ${place.distanceLabel}\n'
        'https://www.google.com/maps/search/?api=1&query=${place.lat},${place.lng}';
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      AppToast.show(
        context,
        'Enlace del lugar copiado para compartir.',
        type: AppToastType.success,
      );
    }
  }

  Future<void> _toggleSaved() async {
    if (SupabaseConfig.client.auth.currentUser == null) {
      AppToast.show(context, 'Inicia sesión para guardar lugares.', type: AppToastType.info);
      return;
    }
    if (_saving) return;
    setState(() => _saving = true);
    try {
      if (_saved) {
        await UserDataService().removeFavorite(widget.place.id);
      } else {
        await UserDataService().addFavorite(widget.place.id);
      }
      if (!mounted) return;
      setState(() => _saved = !_saved);
      AppToast.show(
        context,
        _saved ? 'Lugar guardado.' : 'Lugar eliminado de guardados.',
        type: AppToastType.success,
      );
    } catch (error) {
      if (mounted) AppToast.show(context, 'No se pudo actualizar Guardados.', type: AppToastType.error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final place = widget.place;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            backgroundColor: place.placeholderColor,
            leading: Padding(
              padding: const EdgeInsets.all(8.0),
              child: _CircleIcon(
                icon: Icons.arrow_back_rounded,
                onTap: () => Navigator.of(context).pop(),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: _CircleIcon(
                  icon: Icons.ios_share_rounded,
                  onTap: _sharePlace,
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                color: place.placeholderColor,
                alignment: Alignment.center,
                child: Icon(Icons.storefront_rounded,
                    size: 64, color: AppColors.electricPurple.withValues(alpha: 0.4)),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(place.name, style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      AvailabilityBadge(availability: place.availability),
                      const SizedBox(width: 10),
                      const Icon(Icons.place_outlined, size: 15, color: AppColors.gray),
                      const SizedBox(width: 2),
                      Text(place.distanceLabel,
                          style: const TextStyle(color: AppColors.gray, fontSize: 13)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, size: 18, color: AppColors.limeGreen),
                      const SizedBox(width: 4),
                      Text('${place.rating}', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(width: 6),
                      Text('· ${place.priceLabel}',
                          style: const TextStyle(color: AppColors.gray, fontSize: 13)),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Text('Condiciones', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  _ConditionRow(icon: Icons.wifi_rounded, label: 'Wi-Fi',
                      value: place.hasWifi ? 'Excelente' : 'No disponible'),
                  _ConditionRow(icon: Icons.power_rounded, label: 'Electricidad',
                      value: place.hasPower ? 'Disponible' : 'No disponible'),
                  _ConditionRow(icon: Icons.ac_unit_rounded, label: 'Aire acondicionado',
                      value: place.hasAc ? 'Disponible' : 'No disponible'),
                  _ConditionRow(icon: Icons.volume_down_rounded, label: 'Ruido',
                      value: place.noise.label),
                  _ConditionRow(icon: Icons.chair_alt_rounded, label: 'Espacio',
                      value: place.hasSeating ? 'Disponible' : 'Limitado'),
                  _ConditionRow(icon: Icons.groups_rounded, label: 'Capacidad',
                      value: '${place.capacity} personas'),
                  const SizedBox(height: 28),
                  Text('Bueno para', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: place.goodFor
                        .map((tag) => Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: AppColors.electricPurple.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(100),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(tag.icon, size: 16, color: AppColors.electricPurple),
                                  const SizedBox(width: 6),
                                  Text(tag.label,
                                      style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.electricPurple)),
                                ],
                              ),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      const Icon(Icons.access_time_rounded, size: 14, color: AppColors.gray),
                      const SizedBox(width: 6),
                      Text('Actualizado ${place.updatedLabel}',
                          style: const TextStyle(color: AppColors.gray, fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: _openDirections,
                  icon: const Icon(Icons.navigation_rounded, size: 18),
                  label: const Text('Cómo llegar'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _saving ? null : _toggleSaved,
                  icon: _saving
                      ? const BrandedLoader(size: 18)
                      : Icon(_saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      size: 18, color: _saved ? AppColors.electricPurple : null),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(_saved ? 'Guardado' : 'Guardar', maxLines: 1, softWrap: false),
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

class _ConditionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _ConditionRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: Theme.of(context).colorScheme.onSurface),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label, style: TextStyle(fontSize: 14, color: Theme.of(context).colorScheme.onSurface)),
          ),
          Text(value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.gray)),
        ],
      ),
    );
  }
}

class _CircleIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CircleIcon({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.9),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 18, color: Theme.of(context).colorScheme.onSurface),
      ),
    );
  }
}
