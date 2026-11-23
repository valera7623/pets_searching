import 'package:material_ui/material_ui.dart';
import 'package:searching_for_pets/core/backend/push_notifications.dart';
import 'package:searching_for_pets/core/router/app_router.dart';
import 'package:searching_for_pets/core/theme/app_colors.dart';
import 'package:searching_for_pets/core/theme/app_theme.dart';
import 'package:searching_for_pets/core/theme/theme_settings.dart';

class PetSearchApp extends StatefulWidget {
  const PetSearchApp({super.key});

  @override
  State<PetSearchApp> createState() => _PetSearchAppState();
}

class _PetSearchAppState extends State<PetSearchApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      PushNotifications.openInitialMessage();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeSettings,
      builder: (context, _) {
        final theme = buildAppTheme();
        return MaterialApp.router(
          title: 'Поиск животных',
          theme: theme,
          darkTheme: theme,
          themeMode: themeSettings.dark ? ThemeMode.dark : ThemeMode.light,
          routerConfig: appRouter,
          debugShowCheckedModeBanner: false,
          builder: (context, child) {
            return ListenableBuilder(
              listenable: themeSettings,
              builder: (context, _) {
                return Theme(
                  data: buildAppTheme(),
                  child: AppPaletteScope(
                    dark: themeSettings.dark,
                    child: child ?? const SizedBox.shrink(),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
