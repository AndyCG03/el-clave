import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/supabase_client.dart';
import '../data/user_data_service.dart';
import '../models/place.dart';
import '../services/location_service.dart';
import '../theme/app_theme.dart';
import '../widgets/branded_loader.dart';
import '../widgets/app_toast.dart';
import 'auth_screen.dart';
import 'home_shell.dart';

class OwnerScreen extends StatefulWidget {
  const OwnerScreen({super.key});

  @override
  State<OwnerScreen> createState() => _OwnerScreenState();
}

class _OwnerScreenState extends State<OwnerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _municipality = TextEditingController();
  final _description = TextEditingController();
  final _phone = TextEditingController();
  final _whatsapp = TextEditingController();
  final _service = UserDataService();
  final _locationService = LocationService();
  final _mapController = MapController();

  LatLng _point = const LatLng(23.1136, -82.3666);
  String? _price;
  String _noise = 'moderate';
  final Set<ActivityTag> _activities = {};
  bool _wifi = false;
  bool _power = false;
  bool _ac = false;
  bool _seating = true;
  bool _restroom = false;
  bool _printer = false;
  bool _projector = false;
  bool _saving = false;
  bool _locating = false;

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _municipality.dispose();
    _description.dispose();
    _phone.dispose();
    _whatsapp.dispose();
    super.dispose();
  }

  Future<void> _requireAccount() async {
    if (SupabaseConfig.client.auth.currentUser != null) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline_rounded, size: 36),
              const SizedBox(height: 12),
              Text('Necesitas una cuenta para publicar', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              const Text('Crea una cuenta o inicia sesión para publicar un lugar.', textAlign: TextAlign.center),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AuthScreen(initialMode: AuthMode.login),
                          ),
                        );
                        if (sheetContext.mounted) Navigator.pop(sheetContext);
                      },
                      child: const Text('Iniciar sesión'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AuthScreen(initialMode: AuthMode.register),
                          ),
                        );
                        if (sheetContext.mounted) Navigator.pop(sheetContext);
                      },
                      child: const Text('Crear cuenta'),
                    ),
                  ),
                ],
              ),
              TextButton(onPressed: () => Navigator.pop(sheetContext), child: const Text('Continuar como invitado')),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool> _confirm() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Revisa tu lugar'),
        content: SingleChildScrollView(
          child: Text(
            '${_name.text.trim()}\n${_address.text.trim()}\n\n${_description.text.trim()}',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Volver a editar')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Publicar')),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _useCurrentLocation() async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      final result = await _locationService.getCurrentLocation();
      if (!mounted) return;
      setState(() => _point = result.point);
      _mapController.move(result.point, 16);
      AppToast.show(context, 'Ubicación actual seleccionada.', type: AppToastType.success);
    } on LocationFailure catch (error) {
      if (!mounted) return;
      final message = switch (error.code) {
        'service-disabled' => 'Activa la ubicación del dispositivo.',
        'permission-denied-forever' => 'Activa el permiso de ubicación en los ajustes de la app.',
        'permission-denied' => 'Se necesita permiso para usar tu ubicación.',
        'timeout' => 'No se pudo obtener tu ubicación a tiempo.',
        _ => 'No se pudo obtener tu ubicación.',
      };
      AppToast.show(context, message, type: AppToastType.warning);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _submit() async {
    await _requireAccount();
    if (!mounted || SupabaseConfig.client.auth.currentUser == null) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!await _confirm() || !mounted) return;
    setState(() => _saving = true);
    try {
      await _service.createPlace(
        name: _name.text,
        address: _address.text,
        municipality: _municipality.text,
        description: _description.text,
        phone: _phone.text,
        whatsapp: _whatsapp.text,
        priceLabel: _price ?? '',
        noiseLevel: _noise,
        lat: _point.latitude,
        lng: _point.longitude,
        wifi: _wifi,
        power: _power,
        ac: _ac,
        seating: _seating,
        restroom: _restroom,
        printer: _printer,
        projector: _projector,
        activities: _activities.map((item) => item.name).toList(),
      );
      if (!mounted) return;
      AppToast.show(context, 'Tu lugar se publicó correctamente.', type: AppToastType.success);
      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const HomeShell()), (route) => false);
    } catch (error, stackTrace) {
      debugPrint('[EL_CLAVE][PUBLISH][UI] $error');
      debugPrintStack(label: '[EL_CLAVE][PUBLISH][UI_STACK]', stackTrace: stackTrace);
      if (!mounted) return;
      final text = error.toString().toLowerCase();
      final code = error is PostgrestException ? error.code : '';
      debugPrint('[EL_CLAVE][PUBLISH][CODE] $code');
      if (code == '42501' || text.contains('row-level security')) {
        AppToast.show(context, 'Supabase bloqueó la publicación por permisos RLS.', type: AppToastType.error);
        return;
      }
      if (code == '23503') {
        AppToast.show(context, 'Tu perfil no está sincronizado. Cierra sesión e inicia nuevamente.', type: AppToastType.error);
        return;
      }
      final message = text.contains('socket') || text.contains('network')
          ? 'No se pudo publicar. Comprueba tu conexión a internet.'
          : text.contains('jwt') || text.contains('auth')
              ? 'Tu sesión expiró. Inicia sesión de nuevo.'
              : 'Ocurrió un error. Inténtalo más tarde.';
      AppToast.show(context, message, type: AppToastType.error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _sectionTitle(String title) => Padding(padding: const EdgeInsets.only(top: 22, bottom: 10), child: Text(title, style: Theme.of(context).textTheme.titleMedium));
  InputDecoration _decoration(String label, IconData icon) => InputDecoration(labelText: label, prefixIcon: Icon(icon), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Publicar un lugar')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            _sectionTitle('Información básica'),
            TextFormField(controller: _name, decoration: _decoration('Nombre del lugar *', Icons.storefront_outlined), validator: (value) => value == null || value.trim().isEmpty ? 'El nombre es obligatorio' : null),
            const SizedBox(height: 12),
            TextFormField(controller: _description, maxLines: 3, decoration: _decoration('Descripción', Icons.notes_outlined)),
            _sectionTitle('Ubicación'),
            TextFormField(controller: _address, decoration: _decoration('Dirección *', Icons.place_outlined), validator: (value) => value == null || value.trim().isEmpty ? 'La dirección es obligatoria' : null),
            const SizedBox(height: 12),
            TextFormField(controller: _municipality, decoration: _decoration('Municipio', Icons.location_city_outlined)),
            const SizedBox(height: 12),
            SizedBox(
              height: 250,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(initialCenter: _point, initialZoom: 14, onTap: (_, point) { setState(() => _point = point); _mapController.move(point, 14); }),
                  children: [
                    TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'com.devisisoft.elclave'),
                    MarkerLayer(markers: [Marker(point: _point, width: 48, height: 48, child: const Icon(Icons.location_pin, color: AppColors.electricPurple, size: 46))]),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _locating ? null : _useCurrentLocation,
              icon: _locating
                  ? const BrandedLoader(size: 20)
                  : const Icon(Icons.my_location_rounded),
              label: Text(_locating ? 'Buscando ubicación…' : 'Usar mi ubicación'),
            ),
            const SizedBox(height: 6),
            const Text('Toca el mapa para colocar el pin exacto.'),
            _sectionTitle('Contacto y condiciones'),
            TextFormField(controller: _phone, keyboardType: TextInputType.phone, decoration: _decoration('Teléfono', Icons.phone_outlined)),
            const SizedBox(height: 12),
            TextFormField(controller: _whatsapp, keyboardType: TextInputType.phone, decoration: _decoration('WhatsApp', Icons.chat_outlined)),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(initialValue: _price, decoration: _decoration('Rango de precio', Icons.payments_outlined), items: const [DropdownMenuItem(value: 'Gratis', child: Text('Gratis')), DropdownMenuItem(value: '\$', child: Text('\$')), DropdownMenuItem(value: '\$\$', child: Text('\$\$')), DropdownMenuItem(value: '\$\$\$', child: Text('\$\$\$'))], onChanged: (value) => setState(() => _price = value)),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _noise,
              isExpanded: true,
              decoration: _decoration('Ambiente', Icons.volume_down_outlined).copyWith(
                contentPadding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
              ),
              items: const [
                DropdownMenuItem(value: 'silent', child: Text('Silencioso')),
                DropdownMenuItem(value: 'low', child: Text('Tranquilo')),
                DropdownMenuItem(value: 'moderate', child: Text('Moderado')),
                DropdownMenuItem(value: 'music', child: Text('Con música')),
              ],
              onChanged: (value) => setState(() => _noise = value ?? 'moderate'),
            ),
            _sectionTitle('Actividades y filtros'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ActivityTag.values.map((tag) {
                return FilterChip(
                  label: Text(tag.label),
                  selected: _activities.contains(tag),
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _activities.add(tag);
                      } else {
                        _activities.remove(tag);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            SwitchListTile.adaptive(title: const Text('Wi‑Fi'), value: _wifi, onChanged: (value) => setState(() => _wifi = value)),
            SwitchListTile.adaptive(title: const Text('Electricidad'), value: _power, onChanged: (value) => setState(() => _power = value)),
            SwitchListTile.adaptive(title: const Text('Aire acondicionado'), value: _ac, onChanged: (value) => setState(() => _ac = value)),
            SwitchListTile.adaptive(title: const Text('Asientos'), value: _seating, onChanged: (value) => setState(() => _seating = value)),
            SwitchListTile.adaptive(title: const Text('Baño'), value: _restroom, onChanged: (value) => setState(() => _restroom = value)),
            SwitchListTile.adaptive(title: const Text('Impresora'), value: _printer, onChanged: (value) => setState(() => _printer = value)),
            SwitchListTile.adaptive(title: const Text('Proyector'), value: _projector, onChanged: (value) => setState(() => _projector = value)),
            const SizedBox(height: 18),
            FilledButton.icon(onPressed: _saving ? null : _submit, icon: _saving ? const BrandedLoader(size: 22) : const Icon(Icons.publish_rounded), label: Text(_saving ? 'Publicando…' : 'Publicar lugar')),
          ],
        ),
      ),
    );
  }
}
