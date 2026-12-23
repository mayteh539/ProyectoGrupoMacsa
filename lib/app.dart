import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_config.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/honduras_clock.dart';
import 'features/auth/presentation/providers/auth_provider.dart';

class MacsaTicketsApp extends ConsumerStatefulWidget {
  const MacsaTicketsApp({super.key});

  @override
  ConsumerState<MacsaTicketsApp> createState() => _MacsaTicketsAppState();
}

class _MacsaTicketsAppState extends ConsumerState<MacsaTicketsApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(authProvider.notifier).bootstrap();
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: const Locale('es'),
      supportedLocales: const [Locale('es'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
      // Barra superior global con la hora oficial de Honduras (UTC-6).
      // Ocupa espacio real en el layout, por lo que nunca se superpone con el
      // menu lateral, los titulos ni las tarjetas de ninguna ruta.
      builder: (context, child) {
        final content = child ?? const SizedBox.shrink();

        return Column(
          children: [
            const Material(
              color: AppTheme.scaffoldBackground,
              child: HondurasClockHeader(),
            ),
            Expanded(
              // El encabezado ya respetó el safe area superior: se evita
              // duplicar el margen de la barra de estado en las páginas.
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: content,
              ),
            ),
          ],
        );
      },
    );
  }
}
