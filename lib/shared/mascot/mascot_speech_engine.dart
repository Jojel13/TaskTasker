import 'package:flutter/foundation.dart';

/// Read-only snapshot of real TaskTasker state used to generate honest,
/// encouraging, non-punitive contextual phrases for Sapinho V00-B (Section 14).
@immutable
class MascotSpeechContext {
  final int level;
  final int streakDays;
  final int completedToday;
  final int totalToday;
  final int overdueCriticalCount;
  final bool inFocusMode;
  final int hourOfDay;
  final String currentStateName;
  final int variationSeed;

  const MascotSpeechContext({
    required this.level,
    required this.streakDays,
    this.completedToday = 0,
    this.totalToday = 0,
    this.overdueCriticalCount = 0,
    this.inFocusMode = false,
    required this.hourOfDay,
    this.currentStateName = 'a01_idle_breathe',
    this.variationSeed = 0,
  });
}

/// Deterministic, offline, zero-API speech engine that stays strictly truthful
/// to real app metrics (never invents progress when none exists, never shames).
class MascotSpeechEngine {
  MascotSpeechEngine._();

  static String titleForLevel(int level) {
    if (level <= 2) return 'Sapo Iniciante';
    if (level <= 5) return 'Sapo Treinado';
    if (level <= 9) return 'Sapo Dedicado';
    if (level <= 14) return 'Sapo Expert';
    if (level <= 19) return 'Sapo Mestre';
    if (level <= 29) return 'Sapo Lendário';
    return 'Sapo Imortal';
  }

  static String pickMessage(MascotSpeechContext ctx) {
    final s = ctx.currentStateName;

    // 1. Direct reaction speech mirrors the active expressive state
    if (s == 'f06_level_up' || s == 'celebrate') {
      return _pick([
        'Nível ${ctx.level}! Que evolução incrível!',
        'Subimos de nível! Todo passo consistente conta!',
        'Nível ${ctx.level} alcançado! O sapinho está orgulhoso!',
      ], ctx.variationSeed);
    }
    if (s == 'f05_dance') {
      return _pick([
        'Rotina completa! Hora de comemorar!',
        '100% feito hoje! Mandou muito bem!',
      ], ctx.variationSeed);
    }
    if (s == 'f04_task_complete' || s == 'task_complete') {
      return _pick([
        'Boa! Mais uma concluída!',
        'Mandou bem! Uma tarefa a menos.',
        'Excelente! Seguimos no ritmo certo.',
      ], ctx.variationSeed);
    }
    if (s == 'f01_pet_affection' || s == 'pet' || s == 'c07_shy') {
      return _pick([
        'Hehe, obrigado pelo carinho!',
        'O sapinho adorou! Pronto para continuar juntos.',
        'Recarregado! Vamos encarar o próximo passo?',
      ], ctx.variationSeed);
    }
    if (s == 'd03_sleep_seated' ||
        s == 'd04_sleep_lying' ||
        s == 'd05_dreaming' ||
        s == 'sleep') {
      return _pick([
        'Zzz... descansando para amanhã.',
        'Pausa tranquila... toque em mim quando quiser acordar.',
      ], ctx.variationSeed);
    }
    if (ctx.inFocusMode ||
        s == 'e07_focus_hachimaki' ||
        s == 'focus' ||
        s == 'e01_study' ||
        s == 'e02_read_book' ||
        s == 'e03_write' ||
        s == 'e06_computer') {
      return _pick([
        'Hora de focar. Estou aqui fazendo companhia!',
        'Uma tarefa de cada vez. Você consegue!',
        'Silêncio e concentração. Sem pressa, com firmeza.',
      ], ctx.variationSeed);
    }

    // 2. Honest contextual rules grounded in real routine & streak data
    if (ctx.totalToday > 0 && ctx.completedToday >= ctx.totalToday) {
      return _pick([
        'Você concluiu todas as ${ctx.totalToday} tarefas de hoje! Que tal descansar?',
        'Dia 100% completo! Missão cumprida com folga!',
      ], ctx.variationSeed);
    }

    if (ctx.overdueCriticalCount > 0) {
      final n = ctx.overdueCriticalCount;
      final label = n == 1 ? '1 tarefa crítica pendente' : '$n tarefas críticas pendentes';
      return _pick([
        'Temos $label no Radar. Vamos resolver uma de cada vez?',
        'Que tal dar uma olhada em $label sem pressão?',
      ], ctx.variationSeed);
    }

    if (ctx.hourOfDay >= 22 || ctx.hourOfDay < 5) {
      return _pick([
        'Já está tarde! Que tal uma pequena pausa para descansar?',
        'Boa noite! Organizar amanhã com calma ajuda a dormir melhor.',
      ], ctx.variationSeed);
    }

    if (ctx.completedToday > 0 && ctx.totalToday > 0) {
      final remaining = ctx.totalToday - ctx.completedToday;
      return _pick([
        '${ctx.completedToday} de ${ctx.totalToday} concluídas hoje. Uma tarefa de cada vez!',
        'Bom ritmo! Faltam só $remaining hoje.',
        'Cada conclusão conta. Continuo aqui torcendo por você!',
      ], ctx.variationSeed);
    }

    if (ctx.streakDays >= 7) {
      return _pick([
        'Sequência de ${ctx.streakDays} dias! Consistência real faz diferença.',
        '${ctx.streakDays} dias seguidos no foco. Vamos manter hoje tranquilo!',
      ], ctx.variationSeed);
    }

    if (ctx.streakDays > 0) {
      return _pick([
        'Mantendo a sequência de ${ctx.streakDays} ${ctx.streakDays == 1 ? 'dia' : 'dias'}. Vamos organizar o dia?',
        'O sapinho aprova o seu ritmo! Qual será o primeiro passo de hoje?',
      ], ctx.variationSeed);
    }

    // Honest default when there is no progress/streak recorded yet
    if (ctx.totalToday == 0) {
      return _pick([
        'Vamos organizar o dia? Comece por algo pequeno.',
        'Sem tarefas na rotina ainda. Quer planejar a primeira agora?',
        'Uma tarefa de cada vez já é um ótimo começo!',
      ], ctx.variationSeed);
    }

    return _pick([
      'Tudo pronto para começar! Uma tarefa de cada vez.',
      'Vamos encarar a primeira tarefa de hoje juntos?',
    ], ctx.variationSeed);
  }

  static String _pick(List<String> options, int seed) {
    if (options.isEmpty) return '';
    return options[seed.abs() % options.length];
  }
}
