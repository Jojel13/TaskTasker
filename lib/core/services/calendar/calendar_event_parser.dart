import 'dart:convert';
import 'package:calendar_bridge/calendar_bridge.dart';
import 'package:crypto/crypto.dart';

import '../../../shared/models/enums.dart';
import '../../../shared/models/mini_task.dart';
import '../../../shared/models/subtask.dart';

/// Destino lógico de um evento importado da agenda secundária.
enum CalendarImportDestination {
  routineDivision,
  weekend,
  inbox,
}

class ParsedMiniTaskSpec {
  final String text;
  const ParsedMiniTaskSpec(this.text);

  Map<String, dynamic> toJson() => {'text': text};
  factory ParsedMiniTaskSpec.fromJson(Map<String, dynamic> json) =>
      ParsedMiniTaskSpec((json['text'] ?? '').toString());
}

class ParsedSubtaskSpec {
  final String text;
  final List<ParsedMiniTaskSpec> miniTasks;
  final bool isNote;

  const ParsedSubtaskSpec({
    required this.text,
    this.miniTasks = const [],
    this.isNote = false,
  });

  Map<String, dynamic> toJson() => {
        'text': text,
        'isNote': isNote,
        'miniTasks': miniTasks.map((m) => m.toJson()).toList(),
      };

  factory ParsedSubtaskSpec.fromJson(Map<String, dynamic> json) {
    final rawMinis = (json['miniTasks'] as List?) ?? const [];
    return ParsedSubtaskSpec(
      text: (json['text'] ?? '').toString(),
      isNote: json['isNote'] == true,
      miniTasks: rawMinis
          .whereType<Map<String, dynamic>>()
          .map(ParsedMiniTaskSpec.fromJson)
          .toList(),
    );
  }
}

class ParsedRruleSpec {
  final FrequencyType frequency;
  final List<int> frequencyDays;
  final DateTime? recurrenceEndDateExclusive;

  const ParsedRruleSpec({
    required this.frequency,
    this.frequencyDays = const [],
    this.recurrenceEndDateExclusive,
  });
}

/// Especificação normalizada resultante da interpretação de um [DeviceCalendarEvent]
/// segundo o Protocolo TaskTasker V2 (`!cor`, `!nota:`, `!sub:`, `!mini:`, `!alarme`, etc.),
/// com suporte completo a fallbacks (`colorKey`, `RRULE`, JSON, HTML do Google Calendar e Markdown).
class ParsedCalendarEvent {
  final String externalKey;
  final String cleanTitle;
  final TaskColor color;
  final DateTime eventDate;
  final bool allDay;
  final CalendarImportDestination destination;
  final DivisionType targetDivision;
  final DateTime? alarmTime;
  final bool alarmRepeat;
  final bool alarmFullScreen;
  final bool alarmIndependent;
  final List<ParsedSubtaskSpec> subtasks;
  final ParsedRruleSpec? rruleSpec;
  final String contentFingerprint;

  const ParsedCalendarEvent({
    required this.externalKey,
    required this.cleanTitle,
    required this.color,
    required this.eventDate,
    required this.allDay,
    required this.destination,
    required this.targetDivision,
    required this.alarmTime,
    required this.alarmRepeat,
    required this.alarmFullScreen,
    required this.alarmIndependent,
    required this.subtasks,
    required this.rruleSpec,
    required this.contentFingerprint,
  });

  /// Constrói a lista de [Subtask] pronta para ser persistida em uma [Task] do Isar.
  List<Subtask> buildIsarSubtasks(DateTime createdAt) {
    final result = <Subtask>[];
    for (int i = 0; i < subtasks.length; i++) {
      final spec = subtasks[i];
      final sub = Subtask()
        ..text = spec.text
        ..createdAt = createdAt
        ..sortOrder = i
        ..isCompleted = false
        ..miniTasks = [
          for (int j = 0; j < spec.miniTasks.length; j++)
            MiniTask()
              ..text = spec.miniTasks[j].text
              ..sortOrder = j
              ..isCompleted = false,
        ];
      result.add(sub);
    }
    return result;
  }

  Map<String, dynamic> toDeferredJson() => {
        'externalKey': externalKey,
        'cleanTitle': cleanTitle,
        'color': color.name,
        'eventDate': eventDate.toIso8601String(),
        'allDay': allDay,
        'destination': destination.name,
        'targetDivision': targetDivision.name,
        'alarmTime': alarmTime?.toIso8601String(),
        'alarmRepeat': alarmRepeat,
        'alarmFullScreen': alarmFullScreen,
        'alarmIndependent': alarmIndependent,
        'subtasks': subtasks.map((s) => s.toJson()).toList(),
        'contentFingerprint': contentFingerprint,
      };

  factory ParsedCalendarEvent.fromDeferredJson(Map<String, dynamic> json) {
    TaskColor parseColor(String? raw) {
      for (final c in TaskColor.values) {
        if (c.name == raw) return c;
      }
      return TaskColor.standard;
    }

    CalendarImportDestination parseDest(String? raw) {
      for (final d in CalendarImportDestination.values) {
        if (d.name == raw) return d;
      }
      return CalendarImportDestination.routineDivision;
    }

    DivisionType parseDiv(String? raw) {
      for (final d in DivisionType.values) {
        if (d.name == raw) return d;
      }
      return DivisionType.morning;
    }

    final rawSubs = (json['subtasks'] as List?) ?? const [];
    return ParsedCalendarEvent(
      externalKey: (json['externalKey'] ?? '').toString(),
      cleanTitle: (json['cleanTitle'] ?? '').toString(),
      color: parseColor(json['color'] as String?),
      eventDate: DateTime.parse(json['eventDate'] as String),
      allDay: json['allDay'] == true,
      destination: parseDest(json['destination'] as String?),
      targetDivision: parseDiv(json['targetDivision'] as String?),
      alarmTime: json['alarmTime'] != null
          ? DateTime.parse(json['alarmTime'] as String)
          : null,
      alarmRepeat: json['alarmRepeat'] == true,
      alarmFullScreen: json['alarmFullScreen'] == true,
      alarmIndependent: json['alarmIndependent'] != false,
      subtasks: rawSubs
          .whereType<Map<String, dynamic>>()
          .map(ParsedSubtaskSpec.fromJson)
          .toList(),
      rruleSpec: null,
      contentFingerprint: (json['contentFingerprint'] ?? '').toString(),
    );
  }
}

class CalendarEventParser {
  CalendarEventParser._();

  static const String notePrefix = '📝 ';

  /// Interpreta um [DeviceCalendarEvent] em um [ParsedCalendarEvent], ou retorna `null`
  /// quando o evento está cancelado ou não possui título aproveitável.
  static ParsedCalendarEvent? parse(
    DeviceCalendarEvent event, {
    required DateTime referenceToday,
    String? calendarGlobalScope,
  }) {
    if (event.isCancelled) return null;

    final today = DateTime(
      referenceToday.year,
      referenceToday.month,
      referenceToday.day,
    );

    // ── 1. Extração de data e horário (respeitando UTC em eventos allDay do Android) ──
    late final DateTime eventDate;
    int? eventHour;
    int? eventMinute;

    if (event.dtStartMs != null) {
      if (event.allDay) {
        final utc = DateTime.fromMillisecondsSinceEpoch(event.dtStartMs!, isUtc: true);
        eventDate = DateTime(utc.year, utc.month, utc.day);
      } else {
        final local = DateTime.fromMillisecondsSinceEpoch(event.dtStartMs!).toLocal();
        eventDate = DateTime(local.year, local.month, local.day);
        eventHour = local.hour;
        eventMinute = local.minute;
      }
    } else {
      eventDate = today;
    }

    // ── 2. Limpeza de título e extração de cor/tags eventualmente presentes no título ──
    final titleExtraction = _extractFromTitle(event.title);
    final cleanTitle = titleExtraction.cleanTitle.trim();
    if (cleanTitle.isEmpty) return null;

    // ── 3. Parse de recorrência RRULE (se presente) ──
    final rruleSpec = _parseRrule(event.rrule);

    // ── 4. Parse da descrição (Protocolo V2 `!` + fallback JSON + fallback HTML/Markdown) ──
    final descResult = _parseDescription(event.description);

    // ── 5. Resolução determinística da cor da tarefa ──
    final explicitColor = descResult.explicitColor ?? titleExtraction.explicitColor;
    final TaskColor resolvedColor = _resolveColor(
      explicitColor: explicitColor,
      rruleSpec: rruleSpec,
      colorKey: event.colorKey,
      eventColor: event.eventColor,
      eventDate: eventDate,
      today: today,
    );

    // ── 6. Resolução de destino e divisão (Manhã / Tarde / Noite) ──
    final destination = descResult.destination ?? CalendarImportDestination.routineDivision;
    final DivisionType targetDivision;
    if (descResult.explicitDivision != null) {
      targetDivision = descResult.explicitDivision!;
    } else if (eventHour != null) {
      targetDivision = _divisionForHour(eventHour);
    } else {
      targetDivision = DivisionType.morning;
    }

    // ── 7. Resolução de alarme ──
    DateTime? alarmTime;
    final noAlarm = descResult.noAlarm;
    if (!noAlarm) {
      if (descResult.explicitAlarmHour != null && descResult.explicitAlarmMinute != null) {
        alarmTime = DateTime(
          eventDate.year,
          eventDate.month,
          eventDate.day,
          descResult.explicitAlarmHour!,
          descResult.explicitAlarmMinute!,
        );
      } else if (!event.allDay && eventHour != null && eventMinute != null) {
        alarmTime = DateTime(
          eventDate.year,
          eventDate.month,
          eventDate.day,
          eventHour,
          eventMinute,
        );
      }
    }

    final alarmRepeat = alarmTime != null && descResult.alarmRepeat;
    final alarmFullScreen = alarmTime != null &&
        (descResult.alarmFullScreen || resolvedColor == TaskColor.blue);
    final alarmIndependent = alarmTime != null;

    // ── 8. Subtarefas + Nota livre "📝 " no topo ──
    final finalSubtasks = <ParsedSubtaskSpec>[];
    if (descResult.notes.isNotEmpty) {
      final combinedNote = descResult.notes
          .map((n) => n.trim())
          .where((n) => n.isNotEmpty)
          .join(' — ');
      if (combinedNote.isNotEmpty) {
        final formattedNote = combinedNote.startsWith('📝')
            ? combinedNote
            : '$notePrefix$combinedNote';
        finalSubtasks.add(
          ParsedSubtaskSpec(
            text: formattedNote,
            isNote: true,
          ),
        );
      }
    }
    finalSubtasks.addAll(descResult.subtasks);

    final externalKey = event.buildExternalKey(
      calendarGlobalScope: calendarGlobalScope,
    );

    final fingerprintPayload = jsonEncode({
      'title': cleanTitle,
      'color': resolvedColor.name,
      'date': '${eventDate.year}-${eventDate.month}-${eventDate.day}',
      'allDay': event.allDay,
      'dest': destination.name,
      'div': targetDivision.name,
      'alarm': alarmTime?.toIso8601String(),
      'repeat': alarmRepeat,
      'fullScreen': alarmFullScreen,
      'rrule': event.rrule ?? '',
      'subs': finalSubtasks.map((s) => s.toJson()).toList(),
    });
    final fingerprint = sha256.convert(utf8.encode(fingerprintPayload)).toString();

    return ParsedCalendarEvent(
      externalKey: externalKey,
      cleanTitle: cleanTitle,
      color: resolvedColor,
      eventDate: eventDate,
      allDay: event.allDay,
      destination: destination,
      targetDivision: targetDivision,
      alarmTime: alarmTime,
      alarmRepeat: alarmRepeat,
      alarmFullScreen: alarmFullScreen,
      alarmIndependent: alarmIndependent,
      subtasks: finalSubtasks,
      rruleSpec: rruleSpec,
      contentFingerprint: fingerprint,
    );
  }

  static DivisionType _divisionForHour(int hour) {
    if (hour < 12) return DivisionType.morning;
    if (hour < 18) return DivisionType.afternoon;
    return DivisionType.night;
  }

  static TaskColor _resolveColor({
    required TaskColor? explicitColor,
    required ParsedRruleSpec? rruleSpec,
    required String? colorKey,
    required int? eventColor,
    required DateTime eventDate,
    required DateTime today,
  }) {
    if (explicitColor != null) return explicitColor;
    if (rruleSpec != null) return TaskColor.blue;

    // color_id homologado no Google Calendar via get_colors:
    // 5 = Amarelo (#fbd75b), 11 = Vermelho (#dc2127), 4 = Coral (#ff887c),
    // 9 = Azul (#5484ed), 7 = Turquesa (#46d6db), 8 = Cinza-claro (#e1e1e1 -> Branca)
    final key = colorKey?.trim();
    if (key != null && key.isNotEmpty) {
      switch (key) {
        case '5':
        case '6':
          return TaskColor.yellow;
        case '11':
        case '4':
          return TaskColor.red;
        case '9':
        case '7':
          return TaskColor.blue;
        case '8':
          return TaskColor.standard;
      }
    }

    if (eventColor != null) {
      final rgb = eventColor & 0x00FFFFFF;
      if (rgb == 0xFBD75B || rgb == 0xFFB878) return TaskColor.yellow;
      if (rgb == 0xDC2127 || rgb == 0xFF887C) return TaskColor.red;
      if (rgb == 0x5484ED || rgb == 0x46D6DB) return TaskColor.blue;
      if (rgb == 0xE1E1E1) return TaskColor.standard;
    }

    // Sem cor explícita: evento em data futura assume prazo (Vermelha); hoje/passado assume Branca.
    if (eventDate.isAfter(today)) {
      return TaskColor.red;
    }
    return TaskColor.standard;
  }

  static TaskColor? _colorFromToken(String rawToken) {
    final norm = rawToken.trim().toLowerCase();
    return switch (norm) {
      'branca' || 'branco' || 'white' || 'normal' || 'standard' => TaskColor.standard,
      'amarela' || 'amarelo' || 'yellow' || 'importante' || 'pendente' => TaskColor.yellow,
      'vermelha' ||
      'vermelho' ||
      'red' ||
      'critica' ||
      'crítica' ||
      'urgente' ||
      'prazo' =>
        TaskColor.red,
      'azul' || 'blue' || 'habito' || 'hábito' => TaskColor.blue,
      _ => null,
    };
  }

  static ({String cleanTitle, TaskColor? explicitColor}) _extractFromTitle(String rawTitle) {
    var working = rawTitle.trim();
    TaskColor? detected;

    // Prefixo entre colchetes ex: [AMARELA] Revisar relatório
    final bracketRe = RegExp(
      r'^\[(branca|branco|white|normal|amarela|amarelo|yellow|importante|vermelha|vermelho|red|critica|crítica|prazo|azul|blue|habito|hábito)\]\s*',
      caseSensitive: false,
    );
    final bm = bracketRe.firstMatch(working);
    if (bm != null) {
      detected ??= _colorFromToken(bm.group(1)!);
      working = working.substring(bm.end).trim();
    }

    // Emoji indicador no início ou fim
    if (working.startsWith('🟡')) {
      detected ??= TaskColor.yellow;
      working = working.substring('🟡'.length).trim();
    } else if (working.startsWith('🔴')) {
      detected ??= TaskColor.red;
      working = working.substring('🔴'.length).trim();
    } else if (working.startsWith('🔵')) {
      detected ??= TaskColor.blue;
      working = working.substring('🔵'.length).trim();
    } else if (working.startsWith('⚪')) {
      detected ??= TaskColor.standard;
      working = working.substring('⚪'.length).trim();
    }

    // Tags `!cor:...` ou `#cor` no título
    final tagInTitleRe = RegExp(
      r'(?:!(?:cor|tipo):|!(?=(?:branca|branco|white|amarela|amarelo|yellow|vermelha|vermelho|red|azul|blue)\b)|#)(branca|branco|white|normal|amarela|amarelo|yellow|importante|vermelha|vermelho|red|critica|crítica|prazo|azul|blue|habito|hábito)\b',
      caseSensitive: false,
    );
    working = working.replaceAllMapped(tagInTitleRe, (m) {
      detected ??= _colorFromToken(m.group(1)!);
      return '';
    });

    working = working.replaceAll(RegExp(r'\s{2,}'), ' ').trim();
    return (cleanTitle: working, explicitColor: detected);
  }

  static ParsedRruleSpec? _parseRrule(String? rawRrule) {
    if (rawRrule == null || rawRrule.trim().isEmpty) return null;
    var cleaned = rawRrule.trim();
    // Se vier múltiplas linhas, pega a linha RRULE
    for (final line in cleaned.split(RegExp(r'[\r\n]+'))) {
      if (line.toUpperCase().startsWith('RRULE:')) {
        cleaned = line.substring(6).trim();
        break;
      }
    }
    if (cleaned.toUpperCase().startsWith('RRULE:')) {
      cleaned = cleaned.substring(6).trim();
    }

    final parts = <String, String>{};
    for (final kv in cleaned.split(';')) {
      final idx = kv.indexOf('=');
      if (idx <= 0) continue;
      parts[kv.substring(0, idx).trim().toUpperCase()] =
          kv.substring(idx + 1).trim().toUpperCase();
    }

    final freq = parts['FREQ'];
    if (freq == null) return null;

    DateTime? untilExclusive;
    final untilRaw = parts['UNTIL'];
    if (untilRaw != null && untilRaw.length >= 8) {
      final y = int.tryParse(untilRaw.substring(0, 4));
      final m = int.tryParse(untilRaw.substring(4, 6));
      final d = int.tryParse(untilRaw.substring(6, 8));
      if (y != null && m != null && d != null) {
        DateTime localUntilDay = DateTime(y, m, d);
        if (untilRaw.length >= 15 && untilRaw.contains('T')) {
          final hh = int.tryParse(untilRaw.substring(9, 11)) ?? 0;
          final mm = int.tryParse(untilRaw.substring(11, 13)) ?? 0;
          final ss = int.tryParse(untilRaw.substring(13, 15)) ?? 0;
          if (untilRaw.endsWith('Z')) {
            final localDt = DateTime.utc(y, m, d, hh, mm, ss).toLocal();
            localUntilDay = DateTime(localDt.year, localDt.month, localDt.day);
          }
        }
        // RFC 5545 UNTIL é inclusivo; BlueCadence.recurrenceEndDate é exclusivo (`!d.isBefore(end)`).
        untilExclusive = DateTime(
          localUntilDay.year,
          localUntilDay.month,
          localUntilDay.day + 1,
        );
      }
    }

    final interval = int.tryParse(parts['INTERVAL'] ?? '1') ?? 1;

    if (freq == 'DAILY') {
      if (interval == 1) {
        return ParsedRruleSpec(
          frequency: FrequencyType.daily,
          recurrenceEndDateExclusive: untilExclusive,
        );
      }
      if (interval == 2) {
        return ParsedRruleSpec(
          frequency: FrequencyType.everyOtherDay,
          recurrenceEndDateExclusive: untilExclusive,
        );
      }
      // INTERVAL >= 3 não possui equivalente em BlueCadence; evita promover para hábito diário.
      return null;
    }

    if (freq == 'WEEKLY' && interval == 1) {
      final byDayRaw = parts['BYDAY'];
      final days = <int>{};
      if (byDayRaw != null && byDayRaw.isNotEmpty) {
        for (final token in byDayRaw.split(',')) {
          final code = token.trim().replaceAll(RegExp(r'^[+-]?\d+'), '');
          switch (code) {
            case 'MO':
              days.add(1);
              break;
            case 'TU':
              days.add(2);
              break;
            case 'WE':
              days.add(3);
              break;
            case 'TH':
              days.add(4);
              break;
            case 'FR':
              days.add(5);
              break;
            case 'SA':
              days.add(6);
              break;
            case 'SU':
              days.add(7);
              break;
          }
        }
      }
      final sortedDays = days.toList()..sort();
      if (sortedDays.length == 7) {
        return ParsedRruleSpec(
          frequency: FrequencyType.daily,
          recurrenceEndDateExclusive: untilExclusive,
        );
      }
      if (sortedDays.isNotEmpty) {
        return ParsedRruleSpec(
          frequency: FrequencyType.custom,
          frequencyDays: sortedDays,
          recurrenceEndDateExclusive: untilExclusive,
        );
      }
    }

    // MONTHLY, YEARLY ou WEEKLY com INTERVAL > 1 não têm cadência equivalente em BlueHabit;
    // retorna null para evitar promover eventos mensais/anuais a hábitos diários.
    return null;
  }

  static _DescriptionParseResult _parseDescription(String rawDescription) {
    if (rawDescription.trim().isEmpty) {
      return const _DescriptionParseResult();
    }

    final normalizedHtml = _normalizeHtmlAndEscapes(rawDescription);

    // ── Tentativa 1: Payload JSON estruturado (fallback suportado) ──
    final jsonAttempt = _tryParseJsonPayload(normalizedHtml);
    if (jsonAttempt != null) {
      return jsonAttempt;
    }

    var working = normalizedHtml;
    TaskColor? explicitColor;
    CalendarImportDestination? destination;
    DivisionType? explicitDivision;
    bool noAlarm = false;
    bool alarmRepeat = false;
    bool alarmFullScreen = false;
    int? explicitAlarmHour;
    int? explicitAlarmMinute;

    // ── Extrair diretivas inline de cor (`!cor:amarela`, `!yellow`, `#yellow` ou linha `# yellow` de `<h1>`) ──
    final h1ColorLineRe = RegExp(
      r'^\s*#\s+(branca|branco|white|normal|amarela|amarelo|yellow|importante|pendente|vermelha|vermelho|red|critica|crítica|prazo|azul|blue|habito|hábito)\s*$',
      caseSensitive: false,
      multiLine: true,
    );
    working = working.replaceAllMapped(h1ColorLineRe, (m) {
      explicitColor ??= _colorFromToken(m.group(1)!);
      return '';
    });

    final inlineColorRe = RegExp(
      r'(?:(?<=^)|(?<=\s))(?:!(?:cor|tipo):|!(?=(?:branca|branco|white|normal|amarela|amarelo|yellow|importante|pendente|vermelha|vermelho|red|critica|crítica|prazo|azul|blue|habito|hábito)\b)|#)(branca|branco|white|normal|amarela|amarelo|yellow|importante|pendente|vermelha|vermelho|red|critica|crítica|prazo|azul|blue|habito|hábito)\b',
      caseSensitive: false,
    );
    working = working.replaceAllMapped(inlineColorRe, (m) {
      explicitColor ??= _colorFromToken(m.group(1)!);
      return '';
    });

    // ── Extrair diretivas inline de alarme ──
    final alarmTimeRe = RegExp(
      r'!(?:alarme|alarm):(\d{1,2}):(\d{2})\b',
      caseSensitive: false,
    );
    working = working.replaceAllMapped(alarmTimeRe, (m) {
      final h = int.tryParse(m.group(1)!);
      final min = int.tryParse(m.group(2)!);
      if (h != null && min != null && h >= 0 && h <= 23 && min >= 0 && min <= 59) {
        explicitAlarmHour = h;
        explicitAlarmMinute = min;
      }
      return '';
    });

    final flagRe = RegExp(
      r'!(sem-alarme|silencioso|no-alarm|tela-cheia|despertador|fullscreen|repetir|3x|insistente|alarme|alarm)\b',
      caseSensitive: false,
    );
    working = working.replaceAllMapped(flagRe, (m) {
      final tok = m.group(1)!.toLowerCase();
      switch (tok) {
        case 'sem-alarme':
        case 'silencioso':
        case 'no-alarm':
          noAlarm = true;
          break;
        case 'tela-cheia':
        case 'despertador':
        case 'fullscreen':
          alarmFullScreen = true;
          break;
        case 'repetir':
        case '3x':
        case 'insistente':
          alarmRepeat = true;
          break;
      }
      return '';
    });

    // ── Extrair diretivas de roteamento / divisão (`@manha`, `@tarde`, `@noite`, `@amanha`, `@fds`, `@inbox`, `!destino:...`) ──
    final routeRe = RegExp(
      r'(?:(?<=^)|(?<=\s))(?:@|!(?:destino|divisao|divisão):)(manha|manhã|morning|tarde|afternoon|noite|night|amanha|amanhã|tomorrow|fds|fim-de-semana|weekend|inbox|caixa)\b',
      caseSensitive: false,
    );
    working = working.replaceAllMapped(routeRe, (m) {
      final tok = m.group(1)!.toLowerCase();
      switch (tok) {
        case 'manha':
        case 'manhã':
        case 'morning':
          destination = CalendarImportDestination.routineDivision;
          explicitDivision = DivisionType.morning;
          break;
        case 'tarde':
        case 'afternoon':
          destination = CalendarImportDestination.routineDivision;
          explicitDivision = DivisionType.afternoon;
          break;
        case 'noite':
        case 'night':
          destination = CalendarImportDestination.routineDivision;
          explicitDivision = DivisionType.night;
          break;
        case 'amanha':
        case 'amanhã':
        case 'tomorrow':
          destination = CalendarImportDestination.routineDivision;
          explicitDivision = DivisionType.tomorrow;
          break;
        case 'fds':
        case 'fim-de-semana':
        case 'weekend':
          destination = CalendarImportDestination.weekend;
          break;
        case 'inbox':
        case 'caixa':
          destination = CalendarImportDestination.inbox;
          break;
      }
      return '';
    });

    // ── Extrair blocos semânticos V2 (`!nota:`, `!sub:`, `!mini:`) mesmo se linhas colapsarem ──
    final notes = <String>[];
    final subtasks = <ParsedSubtaskSpec>[];
    final blockRe = RegExp(
      r'!(nota|note|obs|sub|subtask|mini|minitask)\s*:\s*',
      caseSensitive: false,
    );
    final matches = blockRe.allMatches(working).toList();

    if (matches.isEmpty) {
      _parseFallbackFreeTextAndCheckboxes(working, notes, subtasks);
    } else {
      final preamble = working.substring(0, matches.first.start);
      if (preamble.trim().isNotEmpty) {
        _parseFallbackFreeTextAndCheckboxes(preamble, notes, subtasks);
      }

      for (int i = 0; i < matches.length; i++) {
        final kind = matches[i].group(1)!.toLowerCase();
        final contentStart = matches[i].end;
        final contentEnd = (i + 1 < matches.length) ? matches[i + 1].start : working.length;
        final content = working
            .substring(contentStart, contentEnd)
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
        if (content.isEmpty) continue;

        if (kind == 'nota' || kind == 'note' || kind == 'obs') {
          notes.add(content);
        } else if (kind == 'sub' || kind == 'subtask') {
          subtasks.add(ParsedSubtaskSpec(text: content));
        } else if (kind == 'mini' || kind == 'minitask') {
          if (subtasks.isEmpty) {
            subtasks.add(ParsedSubtaskSpec(text: content));
          } else {
            final last = subtasks.removeLast();
            subtasks.add(
              ParsedSubtaskSpec(
                text: last.text,
                isNote: last.isNote,
                miniTasks: [...last.miniTasks, ParsedMiniTaskSpec(content)],
              ),
            );
          }
        }
      }
    }

    return _DescriptionParseResult(
      explicitColor: explicitColor,
      destination: destination,
      explicitDivision: explicitDivision,
      noAlarm: noAlarm,
      alarmRepeat: alarmRepeat,
      alarmFullScreen: alarmFullScreen,
      explicitAlarmHour: explicitAlarmHour,
      explicitAlarmMinute: explicitAlarmMinute,
      notes: notes,
      subtasks: subtasks,
    );
  }

  /// Fallback para texto livre e checkboxes Markdown (`- [ ]` / `\- [ ]`, inclusive colapsados na mesma linha).
  static void _parseFallbackFreeTextAndCheckboxes(
    String rawSegment,
    List<String> notes,
    List<ParsedSubtaskSpec> subtasks,
  ) {
    for (final rawLine in rawSegment.split(RegExp(r'[\r\n]+'))) {
      if (rawLine.trim().isEmpty) continue;

      final checkboxTokenRe = RegExp(r'(?:^|\s)-\s*\[[ xX]?\]\s*');
      final cbMatches = checkboxTokenRe.allMatches(rawLine).toList();

      if (cbMatches.isEmpty) {
        final cleaned = rawLine.trim();
        if (cleaned.isNotEmpty) notes.add(cleaned);
        continue;
      }

      // Texto livre antes do primeiro `- [ ]` na mesma linha (caso o conector tenha colapsado `<p>`)
      final leadingNote = rawLine.substring(0, cbMatches.first.start).trim();
      if (leadingNote.isNotEmpty) {
        notes.add(leadingNote);
      }

      // Se a linha inteira começa com 2+ espaços e tem um único checkbox, trata como MiniTask
      final leadingIndent = rawLine.length - rawLine.trimLeft().length;
      final isIndentedMini = cbMatches.length == 1 && leadingIndent >= 2 && leadingNote.isEmpty;

      for (int i = 0; i < cbMatches.length; i++) {
        final start = cbMatches[i].end;
        final end = (i + 1 < cbMatches.length) ? cbMatches[i + 1].start : rawLine.length;
        final itemText = rawLine.substring(start, end).trim();
        if (itemText.isEmpty) continue;

        if (isIndentedMini && subtasks.isNotEmpty) {
          final last = subtasks.removeLast();
          subtasks.add(
            ParsedSubtaskSpec(
              text: last.text,
              isNote: last.isNote,
              miniTasks: [...last.miniTasks, ParsedMiniTaskSpec(itemText)],
            ),
          );
        } else {
          subtasks.add(ParsedSubtaskSpec(text: itemText));
        }
      }
    }
  }

  static _DescriptionParseResult? _tryParseJsonPayload(String text) {
    var candidate = text.trim();
    final fenced = RegExp(r'```(?:json)?\s*(\{[\s\S]*\})\s*```').firstMatch(candidate);
    if (fenced != null) {
      candidate = fenced.group(1)!.trim();
    }
    if (!candidate.startsWith('{') || !candidate.endsWith('}')) return null;

    try {
      final decoded = jsonDecode(candidate);
      if (decoded is! Map<String, dynamic>) return null;
      if (!decoded.containsKey('version') &&
          !decoded.containsKey('type') &&
          !decoded.containsKey('subtasks') &&
          !decoded.containsKey('note')) {
        return null;
      }

      final explicitColor = decoded['type'] is String
          ? _colorFromToken(decoded['type'] as String)
          : null;

      int? alarmH;
      int? alarmM;
      final rawAlarm = decoded['alarm'];
      if (rawAlarm is String && rawAlarm.contains(':')) {
        final parts = rawAlarm.split(':');
        if (parts.length >= 2) {
          final h = int.tryParse(parts[0]);
          final m = int.tryParse(parts[1]);
          if (h != null && m != null && h >= 0 && h <= 23 && m >= 0 && m <= 59) {
            alarmH = h;
            alarmM = m;
          }
        }
      }

      final notes = <String>[];
      final rawNote = decoded['note'];
      if (rawNote is String && rawNote.trim().isNotEmpty) {
        notes.add(rawNote.trim());
      }

      final subtasks = <ParsedSubtaskSpec>[];
      final rawSubs = decoded['subtasks'];
      if (rawSubs is List) {
        for (final item in rawSubs) {
          if (item is Map<String, dynamic>) {
            final title = (item['title'] ?? item['text'] ?? '').toString().trim();
            if (title.isEmpty) continue;
            final minis = <ParsedMiniTaskSpec>[];
            final children = item['children'] ?? item['miniTasks'];
            if (children is List) {
              for (final ch in children) {
                if (ch is Map<String, dynamic>) {
                  final ct = (ch['title'] ?? ch['text'] ?? '').toString().trim();
                  if (ct.isNotEmpty) minis.add(ParsedMiniTaskSpec(ct));
                } else if (ch is String && ch.trim().isNotEmpty) {
                  minis.add(ParsedMiniTaskSpec(ch.trim()));
                }
              }
            }
            subtasks.add(ParsedSubtaskSpec(text: title, miniTasks: minis));
          } else if (item is String && item.trim().isNotEmpty) {
            subtasks.add(ParsedSubtaskSpec(text: item.trim()));
          }
        }
      }

      return _DescriptionParseResult(
        explicitColor: explicitColor,
        noAlarm: decoded['noAlarm'] == true,
        alarmRepeat: decoded['repeat'] == true,
        alarmFullScreen: decoded['fullScreen'] == true,
        explicitAlarmHour: alarmH,
        explicitAlarmMinute: alarmM,
        notes: notes,
        subtasks: subtasks,
      );
    } catch (_) {
      return null;
    }
  }

  static String _normalizeHtmlAndEscapes(String raw) {
    var s = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');

    // Converter cabeçalhos HTML gerados quando `#cor` passou por Markdown->HTML
    s = s.replaceAllMapped(
      RegExp(r'<h[1-6][^>]*>([\s\S]*?)</h[1-6]>', caseSensitive: false),
      (m) => '\n# ${m.group(1)?.trim() ?? ''}\n',
    );

    // Quebras de bloco HTML
    s = s.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n');
    s = s.replaceAll(RegExp(r'</(?:p|div|li|ul|ol|tr)>', caseSensitive: false), '\n');
    s = s.replaceAllMapped(
      RegExp(r'<li[^>]*>', caseSensitive: false),
      (_) => '- [ ] ',
    );

    // Remover demais tags HTML
    s = s.replaceAll(RegExp(r'<[^>]+>'), '');

    // Decodificar entidades HTML comuns
    s = s
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>');

    // Desfazer escapes Markdown gerados pelo conector (`\- [ ]`, `\!`, `\#`)
    s = s
        .replaceAll(r'\-', '-')
        .replaceAll(r'\[', '[')
        .replaceAll(r'\]', ']')
        .replaceAll(r'\!', '!')
        .replaceAll(r'\#', '#');

    return s;
  }
}

class _DescriptionParseResult {
  final TaskColor? explicitColor;
  final CalendarImportDestination? destination;
  final DivisionType? explicitDivision;
  final bool noAlarm;
  final bool alarmRepeat;
  final bool alarmFullScreen;
  final int? explicitAlarmHour;
  final int? explicitAlarmMinute;
  final List<String> notes;
  final List<ParsedSubtaskSpec> subtasks;

  const _DescriptionParseResult({
    this.explicitColor,
    this.destination,
    this.explicitDivision,
    this.noAlarm = false,
    this.alarmRepeat = false,
    this.alarmFullScreen = false,
    this.explicitAlarmHour,
    this.explicitAlarmMinute,
    this.notes = const [],
    this.subtasks = const [],
  });
}
