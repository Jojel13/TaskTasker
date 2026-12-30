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
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  // N-07: Todas as fontes dos 12 temas são empacotadas localmente em google_fonts/
  GoogleFonts.config.allowRuntimeFetching = false;

  await initializeDateFormatting('pt_BR', null);

  // 1. Banco de dados é crítico: erro aqui NUNCA é silenciado, mas nunca trava na splash.
  try {
    await IsarService.initialize();
  } catch (e, st) {
    debugPrint('CRITICAL IsarService initialization error: $e\n$st');
    FlutterNativeSplash.remove();
    runApp(DatabaseErrorRecoveryApp(errorMessage: e.toString()));
    return;
  }

  // 2. Notificações, alarmes e reconciliação são isolados: uma falha ou falta de
  // permissão de alarme exato degrada apenas avisos, sem impedir o uso do app.
  bool notificationsDegraded = false;
  bool exactFallback = false;
  final warnings = <String>[];

  try {
    await NotificationService.instance.initialize();
  } catch (e) {
    notificationsDegraded = true;
    warnings.add('Notificações em segundo plano: $e');
    debugPrint('Boot NotificationService warning: $e');
  }

  try {
    await AlarmService.initialize();
  } catch (e) {
    notificationsDegraded = true;
    warnings.add('Serviço de alarmes: $e');
    debugPrint('Boot AlarmService warning: $e');
  }

  // Reconciliação inicial executada de forma assíncrona após o primeiro frame
  // para evitar travar o cold start na Splash Screen com centenas de chamadas de MethodChannel.
  final bootState = BootInitializationState(
    notificationsDegraded: notificationsDegraded,
    exactAlarmsFallbackActive: exactFallback,
    warningMessage: warnings.isEmpty ? null : warnings.join('\n'),
  );

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF070B14),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final container = ProviderContainer(
    overrides: [
      bootStateProvider.overrideWith((ref) => bootState),
    ],
  );

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const TaskTaskerApp(),
    ),
  );

  // Dispara reconciliação inicial em segundo plano sem bloquear a Splash Screen
  Future<void>.microtask(() async {
    try {
      final report = await AlarmReconciler.reconcile(IsarService.instance);
      if (report.usedInexactFallback) {
        final cur = container.read(bootStateProvider);
        final extra = 'Permissão de alarmes exatos indisponível: lembretes estão em modo aproximado.';
        container.read(bootStateProvider.notifier).state = BootInitializationState(
          notificationsDegraded: cur.notificationsDegraded,
          exactAlarmsFallbackActive: true,
          warningMessage: cur.warningMessage == null ? extra : '${cur.warningMessage}\n$extra',
        );
      }
    } catch (e) {
      debugPrint('Post-boot AlarmReconciler warning: $e');
    }
  });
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

/// Tela de segurança exibida quando o banco Isar falha ao abrir,
/// evitando congelamento na Splash Screen e sem apagar/sobrescrever dados reais.
class DatabaseErrorRecoveryApp extends StatelessWidget {
  final String errorMessage;

  const DatabaseErrorRecoveryApp({super.key, required this.errorMessage});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TaskTasker — Recuperação',
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFF070B14),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.storage_rounded, color: Color(0xFFFF5252), size: 56),
                const SizedBox(height: 16),
                const Text(
                  'Não foi possível abrir o banco de dados local',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Seus dados existentes NÃO foram apagados. Reinicie o aplicativo ou verifique o espaço livre no aparelho.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF131A2B),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF28334D)),
                  ),
                  child: SelectableText(
                    errorMessage,
                    style: const TextStyle(color: Color(0xFFFF8A80), fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
