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
      // Reloj global: vive por encima del Navigator para permanecer visible en
      // todas las rutas (incluidos inicio de sesion y detalle de ticket).
      // - Web/pantallas anchas: flota sobre el area de contenido, fuera del
      //   menu lateral.
      // - Android/pantallas angostas: se reserva una franja inferior debajo de
      //   la barra de navegacion para que nunca tape tarjetas ni titulos.
      builder: (context, child) {
        final content = child ?? const SizedBox.shrink();
        final width = MediaQuery.sizeOf(context).width;

        if (width >= 900) {
          return Stack(
            alignment: Alignment.topLeft,
            fit: StackFit.expand,
            children: [content, const FloatingHondurasClock()],
          );
        }

        return Column(
          children: [
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeBottom: true,
                child: content,
              ),
            ),
            const HondurasClockFooter(),
          ],
        );
      },
    );
  }
}
