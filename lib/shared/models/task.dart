import 'package:isar/isar.dart';
import 'enums.dart';
import 'mini_task.dart';
import 'subtask.dart';

part 'task.g.dart';

/// Task principal — nível 1 do TaskTree
@Collection()
class Task {
  Id id = Isar.autoIncrement;

  late String text;
  late DateTime createdAt;
  int sortOrder = 0; // Alterado pelo drag & drop

  @Enumerated(EnumType.name)
  @Index()
  late TaskColor color;

  @Enumerated(EnumType.name)
  @Index()
  TaskStatus status = TaskStatus.active;

  // ─── Task Vermelha ───────────────────────────────────────────
  DateTime? scheduledDate;

  // ─── Task Amarela — controle de propagação ───────────────────
  // null = não concluída = propaga para próxima rotina
  @Index()
  DateTime? completedOnDate;

  // ─── Imagem (apenas nome do arquivo, não path completo) ──────
  String? imageFileName;

  // ─── Frequência (task azul) ──────────────────────────────────
  @Index()
  String? habitId;

  @Enumerated(EnumType.name)
  FrequencyType frequency = FrequencyType.daily;
  List<int> frequencyDays = []; // ISO weekdays: [1=seg ... 7=dom]
  DateTime? lastAppearedDate;
  
  @Index()
  bool isRecurrenceActive = true;
  DateTime? recurrenceEndDate;
  DateTime? cadenceAnchor;

  // ─── Task de Fim de Semana (Aba Escondida) ────────────────────
  bool isWeekendTask = false;
  int? weekendOriginId;

  // ─── Alarme Individual (Fase 3) ──────────────────────────────
  /// Horário do alarme. null = sem alarme.
  DateTime? alarmTime;

  /// Se true: dispara 3 notificações com intervalo de 5 min
  bool alarmRepeat = false;

  /// Se true: dispara no modo tela cheia (comportamento alarm clock no Android)
  bool alarmFullScreen = false;

  // ─── Cache para evitar queries extras no UI ──────────────────
  bool hasImage = false;
  bool hasSubtasks = false;

  // ─── Subtasks embedded ───────────────────────────────────────
  List<Subtask> subtasks = [];

  // ─── Identidade estável e ciclo de vida (Fase 3 / Schema v4) ─
  /// UUID lógico estável compartilhado por cópias de uma mesma obrigação
  /// permanente (amarela/vermelha/FDS/Inbox). Ocorrências de hábitos azuis
  /// possuem `habitId` compartilhado e `occurrenceDate` individual.
  @Index()
  String? rootId;

  /// Data normalizada (yyyy-MM-dd) da ocorrência à qual esta tarefa pertence.
  @Index()
  DateTime? occurrenceDate;

  /// Data planejada de execução (distinta do prazo final e do horário de alarme).
  DateTime? plannedDate;

  /// Prazo de entrega / vencimento explícito (espelhado com scheduledDate em vermelhas).
  DateTime? dueDate;

  /// Timestamp exato da conclusão (preserva histórico detalhado).
  DateTime? completedAt;

  /// Timestamp de arquivamento lógico (remove da lista ativa sem apagar histórico).
  @Index()
  DateTime? archivedAt;

  /// Se true, a tarefa vive na Caixa de Entrada permanente (Inbox) sem exigir rotina.
  @Index()
  bool isInboxTask = false;

  /// Se true, o alarme dispara independentemente de uma rotina diária ter sido iniciada.
  bool alarmIndependent = false;

  /// Controle incremental de versão da entidade.
  int version = 1;

  // ─── Foco/Pomodoro (Fase 7) ──────────────────────────────────
  int focusCount = 0;

  // ─── Getters computados (não persistidos) ────────────────────
  @ignore
  bool get hasAlarm => alarmTime != null;
}
