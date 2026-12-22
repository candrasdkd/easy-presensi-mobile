import 'package:supabase_flutter/supabase_flutter.dart';

/// Diisi saat build/run, tidak ditulis di kode:
///   flutter run --dart-define-from-file=env.json
/// Yang boleh masuk APK hanya URL dan publishable key (aman karena RLS).
/// Jangan pernah memasukkan secret / service_role key.
abstract final class SupabaseConfig {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  static bool get siap => url.isNotEmpty && publishableKey.isNotEmpty;
}

Future<void> initSupabase() async {
  if (!SupabaseConfig.siap) return;
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );
}

SupabaseClient get supabase => Supabase.instance.client;
