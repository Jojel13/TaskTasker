import 'package:calendar_bridge/calendar_bridge.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/providers/core_providers.dart';
import '../../core/theme/theme_config.dart';
import '../../core/theme/app_text_styles.dart';
import '../../shared/mascot/mascot_settings.dart';
import '../../shared/models/user_profile.dart';
import '../../shared/models/routine.dart';
import '../../shared/models/routine_day.dart';
import '../../shared/models/enums.dart';
import '../../core/services/backup_service.dart';
import '../../core/services/calendar/calendar_ui_helper.dart';
import '../../core/services/calendar/chatgpt_prompt_template.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/alarm_reconciler.dart';
import '../../core/services/permission_service.dart';
import '../../core/services/routine/calendar_sync_delegate.dart';
import '../analytics/analytics_provider.dart';
import '../debug/mascot_debug_lab_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final GlobalKey<FormState> _formKey;
  
  late TextEditingController _routineNameCtrl;
  late TextEditingController _morningCtrl;
  late TextEditingController _afternoonCtrl;
  late TextEditingController _nightCtrl;
  late TextEditingController _tomorrowCtrl;
  
  double _notificationFrequency = 6;
  bool _isBackupLoading = false;
  AppThemeType _selectedTheme = AppThemeType.cyberpunkDark;
  bool _notifEnabled = true;
  bool _alarmSoundEnabled = true;
  bool _useBrightnessOverride = false;
  bool _brightnessOverride = false;
  bool _planningReminderEnabled = true;
  TimeOfDay _planningReminderTime = const TimeOfDay(hour: 8, minute: 0);
  List<int> _planningReminderDays = [1, 2, 3, 4, 5, 6, 7];
  bool _planningReminderSound = true;
  bool _eveningReviewEnabled = false;
  TimeOfDay _eveningReviewTime = const TimeOfDay(hour: 21, minute: 0);
  bool _quietHoursEnabled = false;
  int _quietStartHour = 22;
  int _quietEndHour = 7;
  int _defaultSnoozeMinutes = 15;
  PermissionStatusReport? _permissionReport;

  // Ponte ChatGPT Plus ↔ Google Agenda
  bool _calendarBridgeEnabled = false;
  bool _calendarPermissionGranted = false;
  bool _isLoadingCalendars = false;
  List<DeviceCalendarInfo> _availableCalendars = const [];
  String? _linkedCalendarId;
  String? _linkedCalendarName;
  String? _linkedCalendarAccount;
  String? _linkedCalendarAccountType;
  String? _linkedCalendarOwnerAccount;
  DateTime? _lastCalendarSyncAt;

  @override
  void initState() {
    super.initState();
    _formKey = GlobalKey<FormState>();
    _routineNameCtrl = TextEditingController();
    _morningCtrl = TextEditingController();
    _afternoonCtrl = TextEditingController();
    _nightCtrl = TextEditingController();
    _tomorrowCtrl = TextEditingController();

    // AVISO-04: usar addPostFrameCallback para garantir que o userProfileProvider
    // já emitiu um valor antes de popular os campos de texto
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (mounted) {
        await _loadProfileData();
        _checkAlarmHealth();
        _refreshCalendarBridgeStatus();
      }
    });
  }

  Future<void> _checkAlarmHealth() async {
    final report = await PermissionService.checkAll();
    if (mounted) {
      setState(() => _permissionReport = report);
    }
  }
  
  Future<void> _loadProfileData() async {
    final profile = ref.read(userProfileProvider).valueOrNull ??
        await ref.read(isarProvider).userProfiles.get(1);
    if (!mounted || profile == null) return;
      _routineNameCtrl.text = profile.routineName;
      _morningCtrl.text = profile.divisionMorningName;
      _afternoonCtrl.text = profile.divisionAfternoonName;
      _nightCtrl.text = profile.divisionNightName;
      _tomorrowCtrl.text = profile.divisionTomorrowName;
      _notificationFrequency = profile.notificationFrequencyHours.toDouble();
      _selectedTheme = profile.appTheme;
      _notifEnabled = profile.notifEnabled;
      _alarmSoundEnabled = profile.alarmSoundEnabled;
      _useBrightnessOverride = profile.useBrightnessOverride;
      _brightnessOverride = profile.brightnessOverride;
      _planningReminderEnabled = profile.planningReminderEnabled;
      _planningReminderTime = TimeOfDay(
        hour: profile.planningReminderHour,
        minute: profile.planningReminderMinute,
      );
      _planningReminderDays = List<int>.from(profile.planningReminderDays);
      _planningReminderSound = profile.planningReminderSound;
      _eveningReviewEnabled = profile.eveningReviewEnabled;
      _eveningReviewTime = TimeOfDay(
        hour: profile.eveningReviewHour,
        minute: profile.eveningReviewMinute,
      );
      _quietHoursEnabled = profile.quietHoursEnabled;
      _quietStartHour = profile.quietHoursStartHour;
      _quietEndHour = profile.quietHoursEndHour;
      _defaultSnoozeMinutes = profile.defaultSnoozeMinutes;
      _calendarBridgeEnabled = profile.calendarBridgeEnabled;
      _linkedCalendarId = profile.linkedCalendarId;
      _linkedCalendarName = profile.linkedCalendarName;
      _linkedCalendarAccount = profile.linkedCalendarAccount;
      _linkedCalendarAccountType = profile.linkedCalendarAccountType;
      _linkedCalendarOwnerAccount = profile.linkedCalendarOwnerAccount;
      _lastCalendarSyncAt = profile.lastCalendarSyncAt;
      if (mounted) setState(() {});
  }

  Future<void> _refreshCalendarBridgeStatus({bool requestIfDenied = false}) async {
    final bridge = MethodChannelCalendarBridge.instance;
    if (mounted) setState(() => _isLoadingCalendars = true);
    try {
      bool granted = await bridge.checkPermission();
      if (!granted && requestIfDenied) {
        granted = await bridge.requestPermission();
      }
      List<DeviceCalendarInfo> calendars = const [];
      if (granted) {
        calendars = await bridge.listCalendars();
      }
      if (!mounted) return;
      setState(() {
        _calendarPermissionGranted = granted;
        _availableCalendars = calendars;
      });

      // Auto-seleciona a agenda secundária "TaskTasker" quando disponível e ainda sem seleção
      if (granted && (_linkedCalendarId == null || _linkedCalendarId!.isEmpty)) {
        DeviceCalendarInfo? recommended;
        for (final c in calendars) {
          if (c.isRecommendedTaskTaskerCalendar) {
            recommended = c;
            break;
          }
        }
        if (recommended != null) {
          await _selectSecondaryCalendar(recommended);
        }
      }
    } finally {
      if (mounted) setState(() => _isLoadingCalendars = false);
    }
  }

  Future<void> _selectSecondaryCalendar(DeviceCalendarInfo cal) async {
    if (cal.isPrimary) return;
    setState(() {
      _linkedCalendarId = cal.id;
      _linkedCalendarName = cal.displayName;
      _linkedCalendarAccount = cal.accountName;
      _linkedCalendarAccountType = cal.accountType;
      _linkedCalendarOwnerAccount = cal.ownerAccount;
    });
    await _persistCalendarBridgeSettings();
  }

  Future<void> _persistCalendarBridgeSettings() async {
    final isar = ref.read(isarProvider);
    await isar.writeTxn(() async {
      final profile = await isar.userProfiles.get(1);
      if (profile == null) return;
      profile.calendarBridgeEnabled = _calendarBridgeEnabled;
      profile.linkedCalendarId = _linkedCalendarId;
      profile.linkedCalendarName = _linkedCalendarName;
      profile.linkedCalendarAccount = _linkedCalendarAccount;
      profile.linkedCalendarAccountType = _linkedCalendarAccountType;
      profile.linkedCalendarOwnerAccount = _linkedCalendarOwnerAccount;
      await isar.userProfiles.put(profile);
    });
    ref.invalidate(userProfileProvider);
  }

  @override
  void dispose() {
    _routineNameCtrl.dispose();
    _morningCtrl.dispose();
    _afternoonCtrl.dispose();
    _nightCtrl.dispose();
    _tomorrowCtrl.dispose();
    super.dispose();
  }

  void _saveSettings() async {
    if (_formKey.currentState!.validate()) {
      final isar = ref.read(isarProvider);
      final profile = await isar.userProfiles.get(1);

      if (profile == null) {
        if (mounted) {
          final theme = ref.read(currentThemeProvider);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Erro: perfil não encontrado. Reinicie o app.', style: theme.fontStyleBase(const TextStyle(color: Colors.white))),
              backgroundColor: theme.taskRed,
            ),
          );
        }
        return;
      }
      profile.routineName = _routineNameCtrl.text;
      profile.divisionMorningName = _morningCtrl.text;
      profile.divisionAfternoonName = _afternoonCtrl.text;
      profile.divisionNightName = _nightCtrl.text;
      profile.divisionTomorrowName = _tomorrowCtrl.text;
      profile.notificationFrequencyHours = _notificationFrequency.toInt();
      profile.appTheme = _selectedTheme;
      profile.notifEnabled = _notifEnabled;
      profile.alarmSoundEnabled = _alarmSoundEnabled;
      profile.useBrightnessOverride = _useBrightnessOverride;
      profile.brightnessOverride = _brightnessOverride;
      profile.planningReminderEnabled = _planningReminderEnabled;
      profile.planningReminderHour = _planningReminderTime.hour;
      profile.planningReminderMinute = _planningReminderTime.minute;
      profile.planningReminderDays = List<int>.from(_planningReminderDays);
      profile.planningReminderSound = _planningReminderSound;
      profile.eveningReviewEnabled = _eveningReviewEnabled;
      profile.eveningReviewHour = _eveningReviewTime.hour;
      profile.eveningReviewMinute = _eveningReviewTime.minute;
      profile.quietHoursEnabled = _quietHoursEnabled;
      profile.quietHoursStartHour = _quietStartHour;
      profile.quietHoursEndHour = _quietEndHour;
      profile.defaultSnoozeMinutes = _defaultSnoozeMinutes;
      profile.calendarBridgeEnabled = _calendarBridgeEnabled;
      profile.linkedCalendarId = _linkedCalendarId;
      profile.linkedCalendarName = _linkedCalendarName;
      profile.linkedCalendarAccount = _linkedCalendarAccount;
      profile.linkedCalendarAccountType = _linkedCalendarAccountType;
      profile.linkedCalendarOwnerAccount = _linkedCalendarOwnerAccount;
      await isar.writeTxn(() async {
        await isar.userProfiles.put(profile);

        // Sincronizar nome da rotina (N-17) e nomes customizados das divisões na rotina de hoje
        final todayRoutine = await ref.read(routineServiceProvider).findTodayRoutine();
        if (todayRoutine != null) {
          todayRoutine.name = profile.routineName;
          await isar.routines.put(todayRoutine);
          await todayRoutine.days.load();
          for (final day in todayRoutine.days) {
            switch (day.division) {
              case DivisionType.morning:
                day.customName = profile.divisionMorningName;
                break;
              case DivisionType.afternoon:
                day.customName = profile.divisionAfternoonName;
                break;
              case DivisionType.night:
                day.customName = profile.divisionNightName;
                break;
              case DivisionType.tomorrow:
                day.customName = profile.divisionTomorrowName;
                break;
            }
            await isar.routineDays.put(day);
          }
        }
      });

      // Reconciliar todos os alarmes e lembretes (TT-02, revisão noturna, silêncio, hábitos)
      await AlarmReconciler.reconcile(isar);

      NotificationService.instance.updatePeriodicChecks(_notificationFrequency.toInt());

      ref.invalidate(userProfileProvider);
      ref.invalidate(allRoutinesProvider);
      ref.invalidate(todayRoutineProvider);
      ref.invalidate(routineDaysProvider);

      if (mounted) {
        final theme = ref.read(currentThemeProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Configurações salvas com sucesso!', style: theme.fontStyleBase(const TextStyle(color: Colors.white))),
            backgroundColor: theme.primary,
          ),
        );
        Navigator.pop(context);
      }
    }
  }

  void _testNotification() async {
    final theme = ref.read(currentThemeProvider);
    await NotificationService.instance.requestPermissions();
    await NotificationService.instance.showTestNotification(
      id: 999,
      title: '⏰ Teste de Notificação',
      body: 'Este é um teste de notificação pelo canal de Lembretes de Rotina.',
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Notificação de teste disparada!', style: theme.fontStyleBase(const TextStyle(color: Colors.white))),
          backgroundColor: theme.primary,
        ),
      );
    }
  }

  void _exportBackupFile() async {
    setState(() => _isBackupLoading = true);
    final success = await ref.read(backupServiceProvider).shareBackupFile();
    if (!mounted) return;
    setState(() => _isBackupLoading = false);

    final theme = ref.read(currentThemeProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success ? 'Backup leve (.json) compartilhado!' : 'Exportação cancelada ou falhou.',
          style: theme.fontStyleBase(TextStyle(color: theme.onColor(success ? theme.accent : theme.taskRed))),
        ),
        backgroundColor: success ? theme.accent : theme.taskRed,
      ),
    );
  }

  void _exportCompleteBackupFile() async {
    setState(() => _isBackupLoading = true);
    final success = await ref.read(backupServiceProvider).shareCompleteBackupFile();
    if (!mounted) return;
    setState(() => _isBackupLoading = false);

    final theme = ref.read(currentThemeProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Backup completo (.zip com fotos) compartilhado!'
              : 'Exportação do backup completo cancelada ou falhou.',
          style: theme.fontStyleBase(TextStyle(color: theme.onColor(success ? theme.accent : theme.taskRed))),
        ),
        backgroundColor: success ? theme.accent : theme.taskRed,
      ),
    );
  }

  void _importBackupFile() async {
    final theme = ref.read(currentThemeProvider);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.modalSurface,
        title: Text('Confirmar Importação', style: theme.fontStyleBase(TextStyle(color: theme.taskRed))),
        content: Text(
          'A importação aceita backups completos (.zip com fotos) e leves (.json), e substituirá todos os seus dados atuais pelos dados do backup. Deseja continuar?',
          style: theme.fontStyleBase(TextStyle(color: theme.textPrimary)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancelar', style: theme.fontStyleBase(TextStyle(color: theme.textMuted))),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Importar', style: theme.fontStyleBase(TextStyle(color: theme.taskRed))),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    setState(() => _isBackupLoading = true);
    final res = await ref.read(backupServiceProvider).importBackupFromFileDetailed();
    if (!mounted) return;
    setState(() => _isBackupLoading = false);

    if (res.status == BackupOperationStatus.cancelled) return;

    if (res.isSuccess) {
      invalidateAllCoreDataProviders(ref.invalidate);
      ref.invalidate(analyticsProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res.message,
            style: theme.fontStyleBase(TextStyle(color: theme.onColor(theme.accent))),
          ),
          backgroundColor: theme.accent,
        ),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res.message,
            style: theme.fontStyleBase(TextStyle(color: theme.onColor(theme.taskRed))),
          ),
          backgroundColor: theme.taskRed,
        ),
      );
    }
  }

  void _exportBackupClipboard() async {
    final theme = ref.read(currentThemeProvider);
    try {
      final data = await ref.read(backupServiceProvider).exportBackupData();
      await Clipboard.setData(ClipboardData(text: data));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Código JSON de backup copiado!', style: theme.fontStyleBase(const TextStyle(color: Colors.white))),
            backgroundColor: theme.accent,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao exportar para a área de transferência.', style: theme.fontStyleBase(const TextStyle(color: Colors.white))),
            backgroundColor: theme.taskRed,
          ),
        );
      }
    }
  }

  void _importBackupClipboard() async {
    final theme = ref.read(currentThemeProvider);
    final jsonText = await showDialog<String>(
      context: context,
      builder: (ctx) => _ImportJsonDialog(theme: theme),
    );

    if (jsonText == null || jsonText.isEmpty) return;
    if (!mounted) return;

    setState(() => _isBackupLoading = true);
    try {
      await ref.read(backupServiceProvider).importBackupData(jsonText);
      invalidateAllCoreDataProviders(ref.invalidate);
      ref.invalidate(analyticsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Backup restaurado com sucesso!', style: theme.fontStyleBase(const TextStyle(color: Colors.white))),
            backgroundColor: theme.accent,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Falha ao decodificar JSON. Formato inválido.', style: theme.fontStyleBase(const TextStyle(color: Colors.white))),
            backgroundColor: theme.taskRed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isBackupLoading = false);
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(currentThemeProvider);

    return Scaffold(
      backgroundColor: theme.background,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: Text('Configurações', style: theme.fontStyleBase(AppTextStyles.titleMedium).copyWith(color: theme.textPrimary)),
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded, color: theme.primary, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                _buildAccordion(
                  theme: theme,
                  title: 'Personalização de Nomes',
                  icon: Icons.edit_note_rounded,
                  children: [
                    _buildTextField(theme, 'Nome da Rotina', _routineNameCtrl),
                    const SizedBox(height: 16),
                    Text('DIVISÕES DO DIA', style: theme.fontStyleBase(AppTextStyles.labelSmall).copyWith(color: theme.primary)),
                    const SizedBox(height: 12),
                    _buildTextField(theme, 'Manhã', _morningCtrl),
                    const SizedBox(height: 12),
                    _buildTextField(theme, 'Tarde', _afternoonCtrl),
                    const SizedBox(height: 12),
                    _buildTextField(theme, 'Noite', _nightCtrl),
                    const SizedBox(height: 12),
                    _buildTextField(theme, 'Para Amanhã', _tomorrowCtrl),
                  ],
                ),
                
                const SizedBox(height: 16),

                _buildAccordion(
                  theme: theme,
                  title: 'Temas e Estilos',
                  icon: Icons.palette_outlined,
                  initiallyExpanded: true,
                  children: [
                    Text(
                      'Escolha uma das 12 estéticas exclusivas:',
                      style: theme.fontStyleBase(TextStyle(color: theme.textSecondary, fontSize: 13)),
                    ),
                    const SizedBox(height: 16),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.8,
                      ),
                      itemCount: AppThemeType.values.length,
                      itemBuilder: (context, index) {
                        final themeType = AppThemeType.values[index];
                        final themeData = AppThemeData.fromType(themeType);
                        final isSelected = _selectedTheme == themeType;

                        return GestureDetector(
                          onTap: () {
                            setState(() => _selectedTheme = themeType);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? themeData.primary
                                    : themeData.border.withValues(alpha: 0.5),
                                width: isSelected ? 2.0 : 1.0,
                              ),
                              boxShadow: (isSelected && themeData.useGlowBorder)
                                  ? themeData.glowShadow(themeData.primary, intensity: 0.3)
                                  : null,
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [themeData.background, themeData.surface, themeData.primary],
                                    stops: const [0.0, 0.5, 1.0],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                ),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      themeData.name,
                                      style: themeData.fontStyleBase(TextStyle(
                                        color: themeData.textPrimary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        shadows: [
                                          Shadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 4),
                                        ],
                                      )),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'ESTÉTICA',
                                          style: themeData.fontStyleMono(TextStyle(
                                            color: themeData.textPrimary.withValues(alpha: 0.5),
                                            fontSize: 8,
                                            letterSpacing: 0.5,
                                          )),
                                        ),
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            color: themeData.secondary,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                    Divider(color: theme.divider, height: 1),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Forçar Luminosidade Manual', style: theme.fontStyleBase(TextStyle(color: theme.textPrimary, fontSize: 14))),
                      subtitle: Text('Ignorar o modo padrão (claro/escuro) do tema selecionado', style: theme.fontStyleBase(TextStyle(color: theme.textSecondary, fontSize: 11))),
                      value: _useBrightnessOverride,
                      activeThumbColor: theme.primary,
                      onChanged: (val) {
                        setState(() => _useBrightnessOverride = val);
                      },
                    ),
                    if (_useBrightnessOverride) ...[
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text('Forçar Modo Escuro', style: theme.fontStyleBase(TextStyle(color: theme.textPrimary, fontSize: 14))),
                        subtitle: Text('Ativar para forçar modo escuro, desativar para modo claro', style: theme.fontStyleBase(TextStyle(color: theme.textSecondary, fontSize: 11))),
                        value: _brightnessOverride,
                        activeThumbColor: theme.primary,
                        secondary: Icon(
                          _brightnessOverride ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                          color: theme.primary,
                        ),
                        onChanged: (val) {
                          setState(() => _brightnessOverride = val);
                        },
                      ),
                    ],
                  ],
                ),

                const SizedBox(height: 16),
                
                 _buildAccordion(
                  theme: theme,
                  title: 'Notificações (Background)',
                  icon: Icons.notifications_active_outlined,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Notificações Diárias', style: theme.fontStyleBase(TextStyle(color: theme.textPrimary, fontSize: 14))),
                      subtitle: Text('Lembretes periódicos sobre suas tarefas do dia', style: theme.fontStyleBase(TextStyle(color: theme.textSecondary, fontSize: 11))),
                      value: _notifEnabled,
                      activeThumbColor: theme.primary,
                      onChanged: (val) {
                        setState(() => _notifEnabled = val);
                      },
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Som do Alarme de Task', style: theme.fontStyleBase(TextStyle(color: theme.textPrimary, fontSize: 14))),
                      subtitle: Text('Tocar som personalizado para alarmes de tarefas', style: theme.fontStyleBase(TextStyle(color: theme.textSecondary, fontSize: 11))),
                      value: _alarmSoundEnabled,
                      activeThumbColor: theme.primary,
                      onChanged: (val) {
                        setState(() => _alarmSoundEnabled = val);
                      },
                    ),
                    const Divider(height: 16),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Lembrete de Planejamento Diário', style: theme.fontStyleBase(TextStyle(color: theme.textPrimary, fontSize: 14))),
                      subtitle: Text('Avisa para abrir ou iniciar sua rotina mesmo sem rotina criada', style: theme.fontStyleBase(TextStyle(color: theme.textSecondary, fontSize: 11))),
                      value: _planningReminderEnabled,
                      activeThumbColor: theme.primary,
                      onChanged: (val) => setState(() => _planningReminderEnabled = val),
                    ),
                    if (_planningReminderEnabled)
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text('Som do lembrete de planejamento', style: theme.fontStyleBase(TextStyle(color: theme.textPrimary, fontSize: 13))),
                        value: _planningReminderSound,
                        activeThumbColor: theme.primary,
                        onChanged: (val) => setState(() => _planningReminderSound = val),
                      ),
                    if (_planningReminderEnabled) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Horário do lembrete', style: theme.fontStyleBase(TextStyle(color: theme.textSecondary, fontSize: 12))),
                          TextButton.icon(
                            icon: Icon(Icons.access_time_rounded, size: 16, color: theme.primary),
                            label: Text(
                              '${_planningReminderTime.hour.toString().padLeft(2, '0')}:${_planningReminderTime.minute.toString().padLeft(2, '0')}',
                              style: theme.fontStyleMono(TextStyle(color: theme.primary, fontWeight: FontWeight.bold)),
                            ),
                            onPressed: () async {
                              final picked = await showTimePicker(context: context, initialTime: _planningReminderTime);
                              if (picked != null) setState(() => _planningReminderTime = picked);
                            },
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 6,
                        children: [
                          for (final entry in const [(1, 'S'), (2, 'T'), (3, 'Q'), (4, 'Q'), (5, 'S'), (6, 'S'), (7, 'D')])
                            FilterChip(
                              label: Text(entry.$2, style: const TextStyle(fontSize: 11)),
                              selected: _planningReminderDays.contains(entry.$1),
                              selectedColor: theme.primary.withValues(alpha: 0.25),
                              onSelected: (sel) {
                                setState(() {
                                  if (sel && !_planningReminderDays.contains(entry.$1)) {
                                    _planningReminderDays.add(entry.$1);
                                  } else if (!sel && _planningReminderDays.length > 1) {
                                    _planningReminderDays.remove(entry.$1);
                                  }
                                });
                              },
                            ),
                        ],
                      ),
                    ],
                    const Divider(height: 16),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Revisão Noturna Opcional', style: theme.fontStyleBase(TextStyle(color: theme.textPrimary, fontSize: 14))),
                      subtitle: Text('Resumo leve das pendências no fim do dia', style: theme.fontStyleBase(TextStyle(color: theme.textSecondary, fontSize: 11))),
                      value: _eveningReviewEnabled,
                      activeThumbColor: theme.primary,
                      onChanged: (val) => setState(() => _eveningReviewEnabled = val),
                    ),
                    if (_eveningReviewEnabled)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Horário da revisão', style: theme.fontStyleBase(TextStyle(color: theme.textSecondary, fontSize: 12))),
                          TextButton.icon(
                            icon: Icon(Icons.nightlight_round, size: 16, color: theme.accent),
                            label: Text(
                              '${_eveningReviewTime.hour.toString().padLeft(2, '0')}:${_eveningReviewTime.minute.toString().padLeft(2, '0')}',
                              style: theme.fontStyleMono(TextStyle(color: theme.accent, fontWeight: FontWeight.bold)),
                            ),
                            onPressed: () async {
                              final picked = await showTimePicker(context: context, initialTime: _eveningReviewTime);
                              if (picked != null) setState(() => _eveningReviewTime = picked);
                            },
                          ),
                        ],
                      ),
                    const Divider(height: 16),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Horário de Silêncio', style: theme.fontStyleBase(TextStyle(color: theme.textPrimary, fontSize: 14))),
                      subtitle: Text('Silencia lembretes comuns entre ${_quietStartHour.toString().padLeft(2, '0')}h e ${_quietEndHour.toString().padLeft(2, '0')}h (alarmes críticos continuam)', style: theme.fontStyleBase(TextStyle(color: theme.textSecondary, fontSize: 11))),
                      value: _quietHoursEnabled,
                      activeThumbColor: theme.primary,
                      onChanged: (val) => setState(() => _quietHoursEnabled = val),
                    ),
                    if (_quietHoursEnabled)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TextButton.icon(
                            icon: Icon(Icons.bedtime_rounded, size: 15, color: theme.secondary),
                            label: Text(
                              'Início: ${_quietStartHour.toString().padLeft(2, '0')}:00',
                              style: theme.fontStyleMono(TextStyle(color: theme.secondary, fontSize: 12)),
                            ),
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: TimeOfDay(hour: _quietStartHour, minute: 0),
                              );
                              if (picked != null) setState(() => _quietStartHour = picked.hour);
                            },
                          ),
                          TextButton.icon(
                            icon: Icon(Icons.wb_sunny_outlined, size: 15, color: theme.primary),
                            label: Text(
                              'Fim: ${_quietEndHour.toString().padLeft(2, '0')}:00',
                              style: theme.fontStyleMono(TextStyle(color: theme.primary, fontSize: 12)),
                            ),
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: TimeOfDay(hour: _quietEndHour, minute: 0),
                              );
                              if (picked != null) setState(() => _quietEndHour = picked.hour);
                            },
                          ),
                        ],
                      ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Soneca padrão (Adiar)', style: theme.fontStyleBase(TextStyle(color: theme.textSecondary, fontSize: 12))),
                        DropdownButton<int>(
                          value: [5, 10, 15, 30].contains(_defaultSnoozeMinutes) ? _defaultSnoozeMinutes : 15,
                          dropdownColor: theme.surfaceVariant,
                          items: const [5, 10, 15, 30]
                              .map((m) => DropdownMenuItem(value: m, child: Text('$m min')))
                              .toList(),
                          onChanged: (val) {
                            if (val != null) setState(() => _defaultSnoozeMinutes = val);
                          },
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.surfaceVariant.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _permissionReport?.allGranted == true 
                              ? theme.primary.withValues(alpha: 0.3) 
                              : theme.taskRed.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                _permissionReport?.allGranted == true ? Icons.check_circle_rounded : Icons.warning_amber_rounded,
                                size: 18,
                                color: _permissionReport?.allGranted == true ? theme.primary : theme.taskRed,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Saúde dos Alarmes',
                                style: theme.fontStyleBase(TextStyle(
                                  color: theme.textPrimary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                )),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          _buildPermissionRow(
                            theme,
                            'Permissão de Notificações',
                            _permissionReport?.notifications ?? true,
                            onRequest: () async {
                              await PermissionService.requestNotifications();
                              _checkAlarmHealth();
                            },
                          ),
                          const SizedBox(height: 8),
                          _buildPermissionRow(
                            theme,
                            'Alarmes Exatos (Disparo pontual)',
                            _permissionReport?.exactAlarms ?? true,
                            onRequest: () async {
                              await PermissionService.requestExactAlarms();
                              _checkAlarmHealth();
                            },
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: TextButton.icon(
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                alignment: Alignment.centerLeft,
                              ),
                              icon: Icon(Icons.fullscreen_rounded, size: 16, color: theme.accent),
                              label: Text(
                                'Ajustar Alarme em Tela Cheia (Android 14+)',
                                style: theme.fontStyleBase(TextStyle(color: theme.accent, fontSize: 11)),
                              ),
                              onPressed: () async {
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    backgroundColor: theme.surface,
                                    title: Text('Atenção: Alarmes em Tela Cheia', style: theme.fontStyleBase(TextStyle(color: theme.accent, fontWeight: FontWeight.bold))),
                                    content: Text(
                                      'A partir do Android 14, o sistema bloqueia alarmes pulando na tela por padrão.\n\n'
                                      'Na próxima tela do sistema, procure o TaskTasker e ative a opção "Permitir" ou "Aparecer sobre outros aplicativos" para que os alarmes funcionem com o celular bloqueado.',
                                      style: theme.fontStyleBase(TextStyle(color: theme.textPrimary)),
                                    ),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancelar', style: theme.fontStyleBase(TextStyle(color: theme.textMuted)))),
                                      TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('Entendi', style: theme.fontStyleBase(TextStyle(color: theme.accent, fontWeight: FontWeight.bold)))),
                                    ],
                                  ),
                                );
                                if (confirm == true) {
                                  await PermissionService.requestFullScreenIntent();
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 24),
                    Text(
                      'Frequência de lembretes automáticos:',
                      style: theme.fontStyleBase(TextStyle(color: theme.textSecondary, fontSize: 13)),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text('A cada ${_notificationFrequency.toInt()}h', 
                          style: theme.fontStyleMono(TextStyle(color: theme.primary, fontWeight: FontWeight.bold, fontSize: 16))),
                        Expanded(
                          child: Slider(
                            value: _notificationFrequency,
                            min: 1,
                            max: 24,
                            divisions: 23,
                            activeColor: theme.primary,
                            inactiveColor: theme.surface,
                            onChanged: _notifEnabled ? (val) {
                              setState(() => _notificationFrequency = val);
                            } : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: theme.accent.withValues(alpha: 0.12),
                          foregroundColor: theme.accent,
                          side: BorderSide(color: theme.accent, width: 1.2),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        icon: const Icon(Icons.notifications_active_rounded, size: 18),
                        label: Text('Testar Notificação', style: theme.fontStyleBase(const TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
                        onPressed: _testNotification,
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 16),

                _buildCalendarBridgeAccordion(theme),

                const SizedBox(height: 16),
                
                _buildAccordion(
                  theme: theme,
                  title: 'Backup e Restauração',
                  icon: Icons.backup_rounded,
                  children: [
                    if (_isBackupLoading)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: CircularProgressIndicator(color: theme.primary),
                        ),
                      )
                    else ...[
                      Text(
                        'Use o Backup Completo (.ZIP) para preservar dados, configurações e todas as fotos anexadas com verificação SHA-256. O backup leve (.JSON) não inclui fotos físicas.',
                        style: theme.fontStyleBase(TextStyle(color: theme.textSecondary, fontSize: 13)),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.primary,
                            foregroundColor: theme.onColor(theme.primary),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          icon: const Icon(Icons.folder_zip_rounded, size: 18),
                          label: Text(
                            'Backup Completo (.ZIP com fotos)',
                            style: theme.fontStyleBase(const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                          ),
                          onPressed: _exportCompleteBackupFile,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.primary.withValues(alpha: 0.15),
                                foregroundColor: theme.primary,
                                side: BorderSide(color: theme.primary, width: 1.0),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              icon: const Icon(Icons.share_rounded, size: 18),
                              label: Text('Leve (.JSON)', style: theme.fontStyleBase(const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                              onPressed: _exportBackupFile,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.accent.withValues(alpha: 0.15),
                                foregroundColor: theme.accent,
                                side: BorderSide(color: theme.accent, width: 1.0),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              icon: const Icon(Icons.file_open_rounded, size: 18),
                              label: Text('Importar .ZIP/.JSON', style: theme.fontStyleBase(const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                              onPressed: _importBackupFile,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: theme.textSecondary,
                                side: BorderSide(color: theme.border, width: 1.0),
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              icon: const Icon(Icons.copy_rounded, size: 16),
                              label: Text('Copiar JSON', style: theme.fontStyleBase(const TextStyle(fontSize: 11))),
                              onPressed: _exportBackupClipboard,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: theme.textSecondary,
                                side: BorderSide(color: theme.border, width: 1.0),
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              icon: const Icon(Icons.paste_rounded, size: 16),
                              label: Text('Colar JSON', style: theme.fontStyleBase(const TextStyle(fontSize: 11))),
                              onPressed: _importBackupClipboard,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
                
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.primary,
                      foregroundColor: theme.onColor(theme.primary),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(theme.borderRadius > 12 ? 12 : theme.borderRadius)),
                    ),
                    onPressed: _saveSettings,
                    child: Text('Salvar Alterações', style: theme.fontStyleBase(const TextStyle(fontWeight: FontWeight.bold))),
                  ),
                ),
                
                const SizedBox(height: 32),
                
                // ── Configurações do Mascote Sapinho (Fase Artística 4) ──
                _buildAccordion(
                  theme: theme,
                  title: 'Mascote Sapinho',
                  icon: Icons.pets_rounded,
                  children: [
                    Consumer(
                      builder: (context, ref, _) {
                        final mascotSettings = ref.watch(mascotSettingsProvider);
                        final ctrl = ref.read(mascotSettingsProvider.notifier);
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Modo de Animação',
                              style: theme.fontStyleBase(TextStyle(
                                color: theme.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              )),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              children: [
                                ChoiceChip(
                                  label: const Text('Completo'),
                                  selected: mascotSettings.motionMode ==
                                      MascotMotionMode.full,
                                  onSelected: (_) {
                                    ctrl.setMotionMode(MascotMotionMode.full);
                                  },
                                ),
                                ChoiceChip(
                                  label: const Text('Reduzido'),
                                  selected: mascotSettings.motionMode ==
                                      MascotMotionMode.reduced,
                                  onSelected: (_) {
                                    ctrl.setMotionMode(MascotMotionMode.reduced);
                                  },
                                ),
                                ChoiceChip(
                                  label: const Text('Estático'),
                                  selected: mascotSettings.motionMode ==
                                      MascotMotionMode.staticOnly,
                                  onSelected: (_) {
                                    ctrl.setMotionMode(MascotMotionMode.staticOnly);
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                'Interações por toque',
                                style: theme.fontStyleBase(TextStyle(
                                  color: theme.textPrimary,
                                  fontSize: 13,
                                )),
                              ),
                              subtitle: Text(
                                'Toque, segurar ou deslizar sobre o sapinho',
                                style: theme.fontStyleBase(TextStyle(
                                  color: theme.textMuted,
                                  fontSize: 11,
                                )),
                              ),
                              value: mascotSettings.touchInteractionsEnabled,
                              onChanged: ctrl.setTouchInteractionsEnabled,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Espontaneidade',
                              style: theme.fontStyleBase(TextStyle(
                                color: theme.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              )),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              children: [
                                ChoiceChip(
                                  label: const Text('Calmo'),
                                  selected: mascotSettings.spontaneity ==
                                      MascotSpontaneityLevel.calm,
                                  onSelected: (_) => ctrl.setSpontaneity(
                                      MascotSpontaneityLevel.calm),
                                ),
                                ChoiceChip(
                                  label: const Text('Equilibrado'),
                                  selected: mascotSettings.spontaneity ==
                                      MascotSpontaneityLevel.balanced,
                                  onSelected: (_) => ctrl.setSpontaneity(
                                      MascotSpontaneityLevel.balanced),
                                ),
                                ChoiceChip(
                                  label: const Text('Animado'),
                                  selected: mascotSettings.spontaneity ==
                                      MascotSpontaneityLevel.lively,
                                  onSelected: (_) => ctrl.setSpontaneity(
                                      MascotSpontaneityLevel.lively),
                                ),
                              ],
                            ),
                            if (kDebugMode) ...[
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const MascotDebugLabScreen(),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.science_rounded, size: 18),
                                  label: const Text('Abrir Laboratório de Animações (Debug)'),
                                ),
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Zona de Perigo
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.taskRed.withValues(alpha: 0.1),
                    border: Border.all(color: theme.taskRed.withValues(alpha: 0.5)),
                    borderRadius: BorderRadius.circular(theme.borderRadius > 12 ? 12 : theme.borderRadius),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, color: theme.taskRed),
                          const SizedBox(width: 8),
                          Text('Zona de Perigo', style: theme.fontStyleBase(TextStyle(color: theme.taskRed, fontWeight: FontWeight.bold, fontSize: 16))),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Isso apagará permanentemente todas as rotinas e tarefas passadas. Apenas a rotina de hoje será mantida.',
                        style: theme.fontStyleBase(TextStyle(color: theme.textSecondary, fontSize: 13)),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: theme.taskRed,
                            side: BorderSide(color: theme.taskRed),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: _confirmDeleteHistory,
                          child: Text('Apagar Histórico Antigo', style: theme.fontStyleBase(const TextStyle(fontWeight: FontWeight.bold))),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _confirmDeleteHistory() async {
    final theme = ref.read(currentThemeProvider);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.surface,
        title: Text('Tem certeza?', style: theme.fontStyleBase(TextStyle(color: theme.taskRed))),
        content: Text('Esta ação é irreversível e todas as fotos de rotinas passadas serão perdidas.', style: theme.fontStyleBase(TextStyle(color: theme.textPrimary))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancelar', style: theme.fontStyleBase(TextStyle(color: theme.textMuted)))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('Apagar', style: theme.fontStyleBase(TextStyle(color: theme.taskRed)))),
        ],
      ),
    );
    
    if (confirm != true) return;
    if (!mounted) return;
    
    final routineService = ref.read(routineServiceProvider);
    await routineService.deleteAllPastRoutines();
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Histórico limpo com sucesso!', style: theme.fontStyleBase(const TextStyle(color: Colors.white)))));
    }
  }

  Widget _buildTextField(AppThemeData theme, String label, TextEditingController controller) {
    return TextFormField(
      controller: controller,
      style: theme.fontStyleBase(TextStyle(color: theme.textPrimary)),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: theme.fontStyleBase(TextStyle(color: theme.textMuted)),
        filled: true,
        fillColor: theme.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: theme.primary),
        ),
      ),
      validator: (val) {
        if (val == null || val.trim().isEmpty) {
          return 'Campo obrigatório';
        }
        return null;
      },
    );
  }

  Widget _buildAccordion({
    required AppThemeData theme,
    required String title,
    required IconData icon,
    required List<Widget> children,
    bool initiallyExpanded = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: theme.surface.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.border.withValues(alpha: 0.5)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          maintainState: true,
          initiallyExpanded: initiallyExpanded,
          leading: Icon(icon, color: theme.primary, size: 24),
          title: Text(title, style: theme.fontStyleBase(TextStyle(color: theme.textPrimary, fontWeight: FontWeight.bold))),
          iconColor: theme.primary,
          collapsedIconColor: theme.textSecondary,
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: children,
        ),
      ),
    );
  }

  Widget _buildPermissionRow(
    AppThemeData theme,
    String label,
    bool granted, {
    required VoidCallback onRequest,
  }) {
    return Row(
      children: [
        Icon(
          granted ? Icons.check_circle_outline_rounded : Icons.cancel_outlined,
          size: 15,
          color: granted ? theme.primary : theme.taskRed,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: theme.fontStyleBase(TextStyle(
              color: granted ? theme.textPrimary : theme.textSecondary,
              fontSize: 12,
            )),
          ),
        ),
        if (!granted)
          TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: onRequest,
            child: Text(
              'Permitir',
              style: theme.fontStyleBase(TextStyle(
                color: theme.taskRed,
                fontWeight: FontWeight.bold,
                fontSize: 11,
              )),
            ),
          )
        else
          Text(
            'OK',
            style: theme.fontStyleMono(TextStyle(
              color: theme.primary,
              fontWeight: FontWeight.bold,
              fontSize: 10,
            )),
          ),
      ],
    );
  }

  Widget _buildCalendarBridgeAccordion(AppThemeData theme) {
    final secondaryCalendars = _availableCalendars.where((c) => !c.isPrimary).toList();
    DeviceCalendarInfo? selectedCal;
    for (final c in secondaryCalendars) {
      if (c.id == _linkedCalendarId ||
          (_linkedCalendarOwnerAccount != null &&
              _linkedCalendarOwnerAccount!.isNotEmpty &&
              c.ownerAccount == _linkedCalendarOwnerAccount)) {
        selectedCal = c;
        break;
      }
    }

    final deferredAsync = ref.watch(pendingDeferredWhiteTasksProvider);
    final deferredRecords = deferredAsync.valueOrNull ?? const [];
    final syncing = ref.watch(isCalendarSyncingProvider);

    return _buildAccordion(
      theme: theme,
      title: 'ChatGPT Plus & Google Agenda',
      icon: Icons.event_available_rounded,
      children: [
        Text(
          'Ponte local gratuita (R\$ 0,00 / zero tokens de API): o ChatGPT Plus cria eventos na agenda secundária "TaskTasker" e o aplicativo importa automaticamente para Manhã, Tarde ou Noite.',
          style: theme.fontStyleBase(TextStyle(color: theme.textSecondary, fontSize: 12.5, height: 1.35)),
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            'Importação Automática da Agenda',
            style: theme.fontStyleBase(TextStyle(color: theme.textPrimary, fontSize: 14)),
          ),
          subtitle: Text(
            'Sincroniza ao abrir, ao voltar para o app e em segundo plano (somente leitura)',
            style: theme.fontStyleBase(TextStyle(color: theme.textSecondary, fontSize: 11)),
          ),
          value: _calendarBridgeEnabled,
          activeThumbColor: theme.primary,
          onChanged: (val) async {
            setState(() => _calendarBridgeEnabled = val);
            await _persistCalendarBridgeSettings();
            if (val) {
              await _refreshCalendarBridgeStatus(requestIfDenied: true);
            }
          },
        ),
        const Divider(height: 16),
        _buildPermissionRow(
          theme,
          'Permissão de Leitura da Agenda (READ_CALENDAR)',
          _calendarPermissionGranted,
          onRequest: () => _refreshCalendarBridgeStatus(requestIfDenied: true),
        ),
        const SizedBox(height: 12),
        if (_isLoadingCalendars)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2, color: theme.primary),
              ),
            ),
          )
        else if (_calendarPermissionGranted) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'AGENDA SECUNDÁRIA VINCULADA',
                style: theme.fontStyleBase(AppTextStyles.labelSmall).copyWith(color: theme.primary),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: Icon(Icons.refresh_rounded, size: 14, color: theme.secondary),
                label: Text(
                  'Recarregar lista',
                  style: theme.fontStyleBase(TextStyle(color: theme.secondary, fontSize: 11)),
                ),
                onPressed: () => _refreshCalendarBridgeStatus(requestIfDenied: false),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (secondaryCalendars.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.taskYellow.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: theme.taskYellow.withValues(alpha: 0.4)),
              ),
              child: Text(
                'Nenhuma agenda secundária apareceu ainda no Samsung.\n'
                'Abra o app Google Agenda → menu ☰ → Configurações → TaskTasker → ative "Sincronizar" e toque em Recarregar lista.',
                style: theme.fontStyleBase(TextStyle(color: theme.textPrimary, fontSize: 12, height: 1.35)),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: theme.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: theme.border),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  dropdownColor: theme.surfaceVariant,
                  value: selectedCal?.id,
                  hint: Text(
                    _linkedCalendarName != null
                        ? 'Vinculada: $_linkedCalendarName'
                        : 'Selecione a agenda secundária "TaskTasker"',
                    style: theme.fontStyleBase(TextStyle(color: theme.textSecondary, fontSize: 13)),
                  ),
                  items: secondaryCalendars.map((c) {
                    final badge = c.isRecommendedTaskTaskerCalendar ? ' ★ Recomendada' : '';
                    return DropdownMenuItem<String>(
                      value: c.id,
                      child: Text(
                        '${c.displayName}$badge (${c.accountName})',
                        overflow: TextOverflow.ellipsis,
                        style: theme.fontStyleBase(TextStyle(
                          color: theme.textPrimary,
                          fontSize: 13,
                          fontWeight: c.isRecommendedTaskTaskerCalendar
                              ? FontWeight.bold
                              : FontWeight.normal,
                        )),
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val == null) return;
                    final chosen = secondaryCalendars.firstWhere((c) => c.id == val);
                    _selectSecondaryCalendar(chosen);
                  },
                ),
              ),
            ),
          if (selectedCal != null && !selectedCal.syncEnabled) ...[
            const SizedBox(height: 8),
            Text(
              '⚠️ Esta agenda está com "Sincronizar" desligado no Android. Ative nas configurações do app Google Agenda.',
              style: theme.fontStyleBase(TextStyle(color: theme.taskRed, fontSize: 11.5)),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            '🔒 Sua agenda pessoal principal fica oculta e bloqueada por segurança.',
            style: theme.fontStyleBase(TextStyle(color: theme.textMuted, fontSize: 11)),
          ),
        ],
        if (_lastCalendarSyncAt != null) ...[
          const SizedBox(height: 8),
          Text(
            'Última sincronização: ${DateFormat('dd/MM HH:mm').format(_lastCalendarSyncAt!)}',
            style: theme.fontStyleMono(TextStyle(color: theme.textMuted, fontSize: 11)),
          ),
        ],
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.primary,
                  foregroundColor: theme.onColor(theme.primary),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                icon: Icon(
                  syncing ? Icons.hourglass_top_rounded : Icons.sync_rounded,
                  size: 18,
                ),
                label: Text(
                  syncing ? 'Sincronizando...' : 'Sincronizar Agora',
                  style: theme.fontStyleBase(const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                ),
                onPressed: syncing
                    ? null
                    : () async {
                        await runCalendarSyncWithFeedback(
                          context: context,
                          ref: ref,
                          manual: true,
                        );
                        final fresh = await ref.read(isarProvider).userProfiles.get(1);
                        if (mounted && fresh != null) {
                          setState(() => _lastCalendarSyncAt = fresh.lastCalendarSyncAt);
                        }
                      },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: theme.accent,
                  side: BorderSide(color: theme.accent, width: 1.1),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                icon: const Icon(Icons.copy_all_rounded, size: 17),
                label: Text(
                  'Copiar Prompt GPT',
                  style: theme.fontStyleBase(const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                ),
                onPressed: () async {
                  await Clipboard.setData(
                    const ClipboardData(text: kOfficialChatGptCalendarPrompt),
                  );
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: theme.accent,
                      duration: const Duration(seconds: 3),
                      content: Text(
                        'Prompt oficial V2 copiado! Cole nas instruções do seu Projeto/GPT no ChatGPT Plus.',
                        style: theme.fontStyleBase(TextStyle(color: theme.onColor(theme.accent))),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        if (deferredRecords.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.surfaceVariant.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: theme.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tarefas Brancas Agendadas (${deferredRecords.length})',
                  style: theme.fontStyleBase(TextStyle(
                    color: theme.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  )),
                ),
                const SizedBox(height: 4),
                Text(
                  'Entrarão automaticamente na rotina apenas no dia programado:',
                  style: theme.fontStyleBase(TextStyle(color: theme.textMuted, fontSize: 11)),
                ),
                const SizedBox(height: 6),
                for (final rec in deferredRecords)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '• ${rec.deferredUntilDate != null ? DateFormat('dd/MM').format(rec.deferredUntilDate!) : '--/--'} — ${extractDeferredRecordTitle(rec)}',
                            style: theme.fontStyleBase(TextStyle(color: theme.textPrimary, fontSize: 12)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.close_rounded, size: 16, color: theme.taskRed),
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                          tooltip: 'Cancelar agendamento',
                          onPressed: () async {
                            await CalendarSyncDelegate.cancelDeferredRecord(
                              ref.read(isarProvider),
                              rec.id,
                            );
                            ref.invalidate(pendingDeferredWhiteTasksProvider);
                          },
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: theme.surface.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: theme.border.withValues(alpha: 0.6)),
          ),
          child: Text(
            '💡 Dica rápida anti-duplo-alarme: mantenha a agenda "TaskTasker" sem notificações padrão no Google Agenda (quem toca os alarmes é o TaskTasker) e com "Sincronizar" ativo no app Google Agenda do Samsung.',
            style: theme.fontStyleBase(TextStyle(color: theme.textSecondary, fontSize: 11, height: 1.35)),
          ),
        ),
      ],
    );
  }
}

class _ImportJsonDialog extends StatefulWidget {
  final AppThemeData theme;

  const _ImportJsonDialog({required this.theme});

  @override
  State<_ImportJsonDialog> createState() => _ImportJsonDialogState();
}

class _ImportJsonDialogState extends State<_ImportJsonDialog> {
  late final TextEditingController _textCtrl;

  @override
  void initState() {
    super.initState();
    _textCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    return AlertDialog(
      backgroundColor: theme.surface,
      title: Text(
        'Importar Código de Backup',
        style: theme.fontStyleBase(TextStyle(color: theme.accent, fontWeight: FontWeight.bold)),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Cole o código JSON de backup abaixo. Isso substituirá todos os seus dados atuais.',
            style: theme.fontStyleBase(TextStyle(color: theme.textPrimary, fontSize: 13)),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _textCtrl,
            maxLines: 5,
            style: theme.fontStyleBase(TextStyle(color: theme.textPrimary, fontSize: 12)),
            decoration: InputDecoration(
              filled: true,
              fillColor: theme.background,
              hintText: 'Cole o JSON aqui...',
              hintStyle: theme.fontStyleBase(TextStyle(color: theme.textMuted)),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: Text('Cancelar', style: theme.fontStyleBase(TextStyle(color: theme.textMuted))),
        ),
        TextButton(
          onPressed: () {
            final text = _textCtrl.text.trim();
            Navigator.of(context).pop(text.isNotEmpty ? text : null);
          },
          child: Text(
            'Restaurar',
            style: theme.fontStyleBase(TextStyle(color: theme.accent, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }
}

