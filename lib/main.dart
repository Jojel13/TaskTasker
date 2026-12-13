import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

import 'core/theme/app_theme.dart';
import 'core/database/isar_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/alarm_reconciler.dart';
import 'core/services/alarm_service.dart';
import 'core/providers/core_providers.dart';
import 'features/splash/splash_screen.dart';

void main() async {
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  // N-07: Todas as fontes dos 12 temas são empacotadas localmente em google_fonts/
  // (licença SIL OFL / Apache 2.0), garantindo renderização 100% offline no APK release.
  GoogleFonts.config.allowRuntimeFetching = false;

  // Locale pt_BR global
  await initializeDateFormatting('pt_BR', null);

  // Inicializa banco de dados e serviços para evitar Bad State nos providers
  await IsarService.initialize();
  await NotificationService.instance.initialize();
  await AlarmService.initialize();
  await AlarmReconciler.reconcile(IsarService.instance);

  // Força orientação portrait
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Status bar transparente (imersivo)
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF070B14),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(
    const ProviderScope(
      child: TaskTaskerApp(),
    ),
  );
}

class TaskTaskerApp extends ConsumerWidget {
  const TaskTaskerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentTheme = ref.watch(currentThemeProvider);

    return MaterialApp(
      title: 'TaskTasker',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.createTheme(currentTheme),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const SplashScreen(),
    );
  }
}
