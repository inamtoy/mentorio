import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/auth/auth_controller.dart';
import 'core/glass/glass_mode.dart';
import 'core/l10n.dart';
import 'core/router/app_router.dart';
import 'core/settings/app_settings.dart';
import 'core/theme/app_theme.dart';

class MentorioApp extends ConsumerStatefulWidget {
  const MentorioApp({super.key});

  @override
  ConsumerState<MentorioApp> createState() => _MentorioAppState();
}

class _MentorioAppState extends ConsumerState<MentorioApp> {
  late final FrameBudgetMonitor _monitor = FrameBudgetMonitor(
    onSlow: () => ref.read(deviceGlassCapabilityProvider.notifier).demote(),
  );

  @override
  void dispose() {
    _monitor.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final capability = ref.watch(deviceGlassCapabilityProvider);
    final router = ref.watch(routerProvider);

    // A device that never picked a language starts in the account's own.
    ref.listen(authControllerProvider, (_, next) {
      if (next is SignedIn) ref.read(appSettingsProvider.notifier).adoptServerLanguage(next.user.language);
    });

    // Only "auto" + full glass is worth measuring.
    if (settings.glass == GlassPreference.auto && capability == GlassMode.full) {
      _monitor.start();
    } else {
      _monitor.stop();
    }

    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.themeMode,
      locale: settings.locale ?? const Locale('uz'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return GlassScope(
          mode: resolveGlassMode(
            preference: settings.glass,
            capability: capability,
            highContrast: media.highContrast,
          ),
          reduceMotion: media.disableAnimations,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
