import 'package:isar/isar.dart';
import 'enums.dart';

part 'blue_habit.g.dart';

/// Catálogo central de Hábitos Recorrentes (Tasks Azuis) — Arquitetura 3-B.
///
/// Este modelo atua como o "molde mestre" de um hábito recorrente.
/// As tarefas azuis exibidas nas rotinas diárias são instâncias leves
/// vinculadas via [Task.habitId]. Edições no hábito atualizam este catálogo
/// e a tarefa de hoje em diante, mantendo o histórico de dias passados intacto.
@Collection()
class BlueHabit {
  Id id = Isar.autoIncrement;

  @Index(unique: true)
  late String habitId;

  late String text;

  @Enumerated(EnumType.name)
  FrequencyType frequency = FrequencyType.daily;

  List<int> frequencyDays = []; // ISO weekdays: [1=seg ... 7=dom]

  @Enumerated(EnumType.name)
  DivisionType targetDivision = DivisionType.morning;

  /// Horário de alarme configurado para o hábito. null = sem alarme.
  DateTime? alarmTime;

  /// Se true: repete 3x com intervalo de 5 minutos
  bool alarmRepeat = false;

  /// Se true: abre em modo tela cheia de alarme (despertador)
  bool alarmFullScreen = true;

  /// Se o hábito está ativo e deve continuar sendo injetado nas rotinas
  @Index()
  bool isActive = true;

  /// Data de encerramento do hábito (quando desativado/excluído permanentemente)
  DateTime? recurrenceEndDate;

  /// Data âncora para cálculo da frequência 'dia sim, dia não'
  DateTime? cadenceAnchor;

  /// Data em que o hábito foi concluído pela última vez.
  /// Suporta a conclusão antecipada via alarme antes da criação da rotina do dia (Decisão D3).
  DateTime? lastCompletedDate;

  DateTime createdAt = DateTime.now();
  DateTime updatedAt = DateTime.now();

  @ignore
  bool get hasAlarm => alarmTime != null;
}
