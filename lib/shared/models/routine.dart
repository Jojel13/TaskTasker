import 'package:isar/isar.dart';
import 'enums.dart';
import 'routine_day.dart';

part 'routine.g.dart';

/// Uma rotina do usuário — agrupa as 4 divisões de um dia
@Collection()
class Routine {
  Id id = Isar.autoIncrement;

  /// Nome global da rotina (editável nas configurações)
  late String name;

  /// Data normalizada: yyyy-MM-dd 00:00:00 (sem hora)
  @Index(unique: true, replace: true)
  late DateTime date;

  late DateTime createdAt;

  /// Estado do ciclo de vida da rotina (preparada, revisada, iniciada, encerrada)
  @Enumerated(EnumType.name)
  RoutineLifecycleState lifecycleState = RoutineLifecycleState.prepared;

  /// True quando criada automaticamente no boot/retomada sem ação manual do usuário
  bool autoPrepared = false;

  final days = IsarLinks<RoutineDay>();
}
