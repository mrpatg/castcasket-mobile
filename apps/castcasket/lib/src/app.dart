import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'features/splash/intro_overlay.dart';
import 'providers.dart';
import 'router.dart';
import 'theme.dart';

class CastCasketApp extends ConsumerWidget {
  const CastCasketApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider);
    return MaterialApp.router(
      title: config.appName,
      debugShowCheckedModeBanner: !config.isProd,
      theme: siteTheme(Brightness.light),
      darkTheme: siteTheme(Brightness.dark),
      routerConfig: ref.watch(routerProvider),
      builder: (_, child) => IntroOverlay(child: child!),
    );
  }
}
