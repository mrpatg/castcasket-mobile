import 'package:app_core/app_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'brand.dart';
import 'providers.dart';
import 'router.dart';

class CastCasketApp extends ConsumerWidget {
  const CastCasketApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider);
    return MaterialApp.router(
      title: config.appName,
      debugShowCheckedModeBanner: !config.isProd,
      theme: AppTheme.light(Brand.seed),
      darkTheme: AppTheme.dark(Brand.seed),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
