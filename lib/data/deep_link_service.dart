import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'supabase_client.dart';

/// Completes Supabase magic-link/password-reset callbacks on Android and iOS.
class DeepLinkService {
  final AppLinks _appLinks;
  StreamSubscription<Uri>? _subscription;

  DeepLinkService({AppLinks? appLinks}) : _appLinks = appLinks ?? AppLinks();

  Future<void> start() async {
    if (!SupabaseConfig.isConfigured) return;
    try {
      final initial = await _appLinks.getInitialLink();
      if (initial != null) await _handle(initial);
    } catch (error) {
      debugPrint('Initial auth deep link error: $error');
    }
    _subscription = _appLinks.uriLinkStream.listen(
      (uri) => unawaited(_handle(uri)),
      onError: (Object error) => debugPrint('Auth deep link stream error: $error'),
    );
  }

  Future<void> _handle(Uri uri) async {
    if (uri.scheme != 'elclave') return;
    try {
      await SupabaseConfig.client.auth.getSessionFromUrl(uri);
    } catch (error) {
      debugPrint('Supabase auth callback error: $error');
    }
  }

  Future<void> dispose() async => _subscription?.cancel();
}
