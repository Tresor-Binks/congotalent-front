import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/theme.dart';
import '../shared/providers/providers.dart';
import 'connection_gate.dart';
import 'router.dart';

class CongoTalentApp extends ConsumerWidget {
  const CongoTalentApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
        title: 'CongoTalent',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: ref.watch(themeModeProvider),
        routerConfig: ref.watch(routerProvider),
        locale: const Locale('fr'),
        supportedLocales: const [Locale('fr')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        // Respecte la taille de texte du système tout en évitant les débordements.
        builder: (context, child) =>
            MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.35, child: ConnectionGate(child: child!)),
      );
}
