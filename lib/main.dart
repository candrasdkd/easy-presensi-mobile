import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/supabase_client.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Rotasi frame kamera dihitung untuk posisi potret.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await initSupabase();
  runApp(const ProviderScope(child: AbsensiApp()));
}
