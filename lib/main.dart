import 'dart:async';
import 'dart:developer' as developer;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';
import 'screens/home_shell.dart';
import 'data/supabase_client.dart';
import 'data/places_service.dart';
import 'data/deep_link_service.dart';
import 'features/provinces/data/datasources/province_asset_datasource.dart';
import 'features/provinces/data/datasources/province_preference_datasource.dart';
import 'features/provinces/data/repositories/province_repository_impl.dart';
import 'features/provinces/domain/usecases/get_preferred_province.dart';
import 'features/provinces/domain/usecases/get_provinces.dart';
import 'features/provinces/domain/usecases/save_preferred_province.dart';
import 'features/provinces/presentation/controllers/province_controller.dart';
import 'features/provinces/presentation/province_scope.dart';
import 'screens/onboarding_screen.dart';
import 'screens/auth_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await SupabaseConfig.initialize();
  } catch (error) {
    runApp(ConfigErrorApp(message: '$error'));
    return;
  }
  if (!kIsWeb) {
    final deepLinkService = DeepLinkService();
    await deepLinkService.start();
  }
  if (SupabaseConfig.isConfigured) {
    SupabaseConfig.client.auth.onAuthStateChange.listen((state) {
      developer.log('Auth state: ${state.event.name}', name: 'supabase.auth');
    });
  }
  final preferences = await SharedPreferences.getInstance();
  final themeController = ThemeController(preferences);
  final provinceRepository = ProvinceRepositoryImpl(
    assetDatasource: ProvinceAssetDatasource(),
    preferenceDatasource: ProvincePreferenceDatasource(preferences),
  );
  final provinceController = ProvinceController(
    getProvinces: GetProvinces(provinceRepository),
    getPreferredProvince: GetPreferredProvince(provinceRepository),
    savePreferredProvince: SavePreferredProvince(provinceRepository),
  );
  await provinceController.load();
  final completed = preferences.getBool('onboarding_completed') ?? false;
  runApp(ElClaveApp(
    themeController: themeController,
    provinceController: provinceController,
    initialHome: completed ? const AuthAwareHome() : const OnboardingScreen(),
  ));
  unawaited(_runSupabaseConnectivityProbe());
}

class ConfigErrorApp extends StatelessWidget {
  final String message;
  const ConfigErrorApp({super.key, required this.message});
  @override Widget build(BuildContext context) => MaterialApp(home: Scaffold(body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(message, textAlign: TextAlign.center)))));
}

Future<void> _runSupabaseConnectivityProbe() async {
  if (!SupabaseConfig.isConfigured) {
    developer.log('Supabase probe skipped: missing SUPABASE_URL or SUPABASE_ANON_KEY.', name: 'supabase');
    return;
  }
  try {
    final places = await SupabasePlacesService().getAllPlaces();
    developer.log(
      'Supabase probe succeeded: ${places.length} nearby places${places.isEmpty ? ' (the query worked but no seed rows matched Havana)' : ': ${places.map((place) => place.name).join(', ')}'}',
      name: 'supabase',
    );
  } catch (error, stackTrace) {
    developer.log('Supabase probe failed: $error', name: 'supabase', error: error, stackTrace: stackTrace);
  }
}

class ElClaveApp extends StatelessWidget {
  final Widget initialHome;
  final ThemeController themeController;
  final ProvinceController provinceController;
  const ElClaveApp({
    super.key,
    this.initialHome = const AuthAwareHome(),
    required this.themeController,
    required this.provinceController,
  });

  @override
  Widget build(BuildContext context) {
    return ThemeControllerScope(
      controller: themeController,
      child: ProvinceScope(
        controller: provinceController,
        child: ValueListenableBuilder<ThemeMode>(
          valueListenable: themeController,
          builder: (context, mode, _) {
            return MaterialApp(
              title: 'El Clave',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: mode,
              home: initialHome,
            );
          },
        ),
      ),
    );
  }
}

class AuthAwareHome extends StatelessWidget {
  const AuthAwareHome({super.key});
  @override Widget build(BuildContext context) {
    final guest = SharedPreferences.getInstance();
    return FutureBuilder<SharedPreferences>(future: guest, builder: (context, snapshot) {
      if (!snapshot.hasData) return const Scaffold(body: Center(child: CircularProgressIndicator()));
      final isGuest = snapshot.data!.getBool('guest_mode') ?? false;
      return SupabaseConfig.client.auth.currentSession == null && !isGuest ? const AuthScreen() : const HomeShell();
    });
  }
}
