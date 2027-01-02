import 'package:flutter/material.dart';
import '../data/supabase_client.dart';
import '../features/provinces/presentation/province_scope.dart';
import '../features/provinces/presentation/widgets/province_picker_sheet.dart';
import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';
import 'auth_screen.dart';
import 'owner_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/app_toast.dart';
import '../data/places_service.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final themeController = ThemeControllerScope.of(context);
    final provinceController = ProvinceScope.of(context);
    final user = SupabaseConfig.client.auth.currentUser;
    final name = user?.userMetadata?['display_name']?.toString() ??
        user?.email ??
        'Invitado';
    return SafeArea(
        child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
          Text('Perfil', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 20),
          ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                  backgroundColor: AppColors.electricPurple,
                  child: Text(name.substring(0, 1).toUpperCase(),
                      style: const TextStyle(color: Colors.white))),
              title: Text(name),
              subtitle:
                  Text(user == null ? 'Modo invitado' : 'Cuenta conectada')),
          _MenuTile(
              icon: Icons.store_mall_directory_rounded,
              label: 'Publicar un lugar',
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const OwnerScreen()))),
          ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.location_on_outlined),
              title: const Text('Provincia preferida'),
              subtitle: Text(provinceController.effectiveProvince.name),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => showProvincePicker(context)),
          _MenuTile(
              icon: Icons.delete_sweep_outlined,
              label: 'Borrar caché local',
              onTap: () => _confirmClearCache(context)),
          if (user == null)
            _MenuTile(
                icon: Icons.login_rounded,
                label: 'Iniciar sesión o registrarme',
                onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AuthScreen())))
          else
            _MenuTile(
                icon: Icons.logout_rounded,
                label: 'Cerrar sesión',
                onTap: () => _confirmLogout(context)),
          ValueListenableBuilder<ThemeMode>(
              valueListenable: themeController,
              builder: (context, mode, _) => SwitchListTile.adaptive(
                  title: const Text('Modo oscuro'),
                  value: mode == ThemeMode.dark,
                  onChanged: (value) => themeController.setMode(
                      value ? ThemeMode.dark : ThemeMode.light))),
        ]));
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
                    icon: const Icon(Icons.logout_rounded),
                    title: const Text('¿Cerrar sesión?'),
                    content: const Text(
                        'Tendrás que iniciar sesión de nuevo para usar tus guardados.'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancelar')),
                      FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Cerrar sesión'))
                    ])) ??
        false;
    if (!confirmed) return;
    await SupabaseConfig.client.auth.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('guest_mode');
    if (context.mounted) {
      AppToast.show(context, 'Sesión cerrada correctamente.',
          type: AppToastType.success);
      Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const AuthScreen()),
          (route) => false);
    }
  }

  Future<void> _confirmClearCache(BuildContext context) async {
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            icon: const Icon(Icons.delete_sweep_outlined),
            title: const Text('¿Borrar caché local?'),
            content: const Text(
                'Se eliminarán los lugares guardados temporalmente. La próxima carga consultará Supabase.'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancelar')),
              FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('Borrar')),
            ],
          ),
        ) ??
        false;
    if (!confirmed) return;
    await SupabasePlacesService.clearLocalCache();
    if (context.mounted) {
      AppToast.show(context, 'Caché local borrada.',
          type: AppToastType.success);
    }
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _MenuTile(
      {required this.icon, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) => ListTile(
      leading: Icon(icon),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap);
}
