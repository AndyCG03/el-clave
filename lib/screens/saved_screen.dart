import 'package:flutter/material.dart';

import '../data/supabase_client.dart';
import '../data/user_data_service.dart';
import '../models/place.dart';
import '../theme/app_theme.dart';
import '../widgets/availability_badge.dart';
import '../widgets/branded_loader.dart';
import 'auth_screen.dart';
import 'place_detail_screen.dart';

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  final _service = UserDataService();
  late Future<List<Place>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Place>> _load() async {
    if (SupabaseConfig.client.auth.currentUser == null) {
      throw StateError('AUTH_REQUIRED');
    }
    return _service.getFavorites();
  }

  Future<void> _refreshFavorites() async {
    final request = _load();
    if (!mounted) return;
    setState(() => _future = request);
    await request;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _refreshFavorites,
        color: AppColors.charcoal,
        backgroundColor: Theme.of(context).colorScheme.surface,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            const Row(
              children: [
                Icon(Icons.favorite_rounded, color: AppColors.electricPurple, size: 22),
                SizedBox(width: 8),
                Text('Mis lugares', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 16),
            FutureBuilder<List<Place>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const SizedBox(height: 400, child: Center(child: BrandedLoader()));
                }
                if (snapshot.hasError && snapshot.error.toString().contains('AUTH_REQUIRED')) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Inicia sesión para ver tus lugares.'),
                        TextButton(
                          onPressed: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const AuthScreen()),
                            );
                            if (mounted) setState(() => _future = _load());
                          },
                          child: const Text('Iniciar sesión'),
                        ),
                      ],
                    ),
                  );
                }
                if (snapshot.hasError) {
                  return const SizedBox(height: 300, child: Center(child: Text('No se pudieron cargar tus lugares guardados.')));
                }
                final places = snapshot.data ?? const <Place>[];
                if (places.isEmpty) {
                  return const SizedBox(height: 400, child: Center(child: Text('Aún no has guardado lugares.')));
                }
                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: places.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final place = places[index];
                    return ListTile(
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PlaceDetailScreen(place: place))),
                      tileColor: Theme.of(context).colorScheme.surface,
                      leading: const Icon(Icons.storefront_rounded, color: AppColors.electricPurple),
                      title: Text(place.name),
                      subtitle: AvailabilityBadge(availability: place.availability, compact: true),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
