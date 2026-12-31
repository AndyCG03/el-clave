import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static const _dartDefineUrl = String.fromEnvironment('SUPABASE_URL');
  static const _dartDefineAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static String _loadedUrl = '';
  static String _loadedAnonKey = '';

  static String get rawUrl => _dartDefineUrl.trim().isNotEmpty ? _dartDefineUrl.trim() : _loadedUrl;
  static String get anonKey => _dartDefineAnonKey.trim().isNotEmpty ? _dartDefineAnonKey.trim() : _loadedAnonKey;

  static String get url {
    final parsed = Uri.tryParse(rawUrl.trim());
    if (parsed == null || parsed.host.isEmpty || parsed.scheme != 'https') return '';
    var path = parsed.path.replaceFirst(RegExp(r'/+$'), '');
    if (path.endsWith('/rest/v1')) path = path.substring(0, path.length - 8);
    return Uri(scheme: parsed.scheme, host: parsed.host, port: parsed.hasPort ? parsed.port : null, path: path).toString().replaceFirst(RegExp(r'/$'), '');
  }

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;

  static Future<void> initialize() async {
    try {
      await dotenv.load(fileName: '.env', isOptional: true);
    } catch (_) {
      // --dart-define remains usable when the asset is unavailable.
    }
    _loadedUrl = dotenv.env['SUPABASE_URL']?.trim() ?? '';
    _loadedAnonKey = dotenv.env['SUPABASE_ANON_KEY']?.trim() ?? '';
    if (!isConfigured) {
      throw StateError('Supabase no está configurado. Revisa .env o usa --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...');
    }
    await Supabase.initialize(url: url, publishableKey: anonKey);
  }

  static SupabaseClient get client => Supabase.instance.client;
}
