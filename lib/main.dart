import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pocketflow/core/theme/app_theme.dart';
import 'package:pocketflow/providers/settings_provider.dart';
import 'package:pocketflow/routes/app_router.dart';
import 'package:pocketflow/services/ad_service.dart';
import 'package:pocketflow/services/hive_service.dart';
import 'package:pocketflow/services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Everything is stored locally — Hive must be ready before the first frame.
  await HiveService.init();

  // Non-blocking: ads and notifications warm up in the background.
  NotificationService.instance.init();
  AdService.instance.init();

  runApp(const ProviderScope(child: PocketFlowApp()));
}

/// Root widget: wires theme mode, dynamic colors and routing.
class PocketFlowApp extends ConsumerWidget {
  const PocketFlowApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final router = ref.watch(appRouterProvider);
    final accent =
        settings.accentColor == null ? null : Color(settings.accentColor!);

    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) {
        return MaterialApp.router(
          title: 'PocketFlow',
          debugShowCheckedModeBanner: false,
          themeMode: settings.themeMode,
          theme: AppTheme.light(dynamicScheme: lightDynamic, accent: accent),
          darkTheme: AppTheme.dark(dynamicScheme: darkDynamic, accent: accent),
          routerConfig: router,
        );
      },
    );
  }
}
