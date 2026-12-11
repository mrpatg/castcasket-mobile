import 'package:app_core/app_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'providers.dart';
import 'router.dart';

/// Brand colour; everything else is derived from it.
const brandSeed = Color(0xFF6B4E9B);

class CastCasketApp extends ConsumerWidget {
  const CastCasketApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider);
    return MaterialApp.router(
      title: config.appName,
      debugShowCheckedModeBanner: !config.isProd,
      theme: AppTheme.light(brandSeed),
      darkTheme: AppTheme.dark(brandSeed),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
