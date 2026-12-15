import '../data/local/records.dart';
import 'format_date.dart';

enum AgendaFilter { today, week, upcoming, history }

enum AgendaKind { event, task }

/// Une ligne de l'agenda. Elle est calculée à partir des événements et des
/// tâches enregistrés : l'agenda ne stocke aucune liste qui lui soit propre.
class AgendaEntry {
  const AgendaEntry({
    required this.kind,
    required this.id,
    required this.title,
    required this.detail,
    required this.start,
    required this.end,
    required this.hasTime,
    required this.done,
    this.event,
    this.task,
  });

  factory AgendaEntry.fromEvent(CalendarEvent event) {
    return AgendaEntry(
      kind: AgendaKind.event,
      id: event.id,
      title: event.title,
      detail: event.detail,
      start: event.startsAt,
      end: event.endsAt,
      hasTime: true,
      done: false,
      event: event,
    );
  }

  /// Une tâche n'entre dans l'agenda que si elle a une échéance.
  factory AgendaEntry.fromTask(TaskItem task) {
    final due = task.dueAt!;
    final minutes = task.durationMinutes;
    return AgendaEntry(
      kind: AgendaKind.task,
      id: task.id,
      title: task.title,
      detail: task.description,
      start: due,
      end: task.hasTime && minutes != null
          ? due.add(Duration(minutes: minutes))
          : null,
      hasTime: task.hasTime,
      done: task.done,
      task: task,
    );
  }

  final AgendaKind kind;
  final String id;
  final String title;
  final String detail;
  final DateTime start;
  final DateTime? end;
  final bool hasTime;
  final bool done;
  final CalendarEvent? event;
  final TaskItem? task;

  DateTime get day => dateOnly(start);
}

/// Toutes les entrées datées, triées par date puis heure
/// (les tâches « sans heure » passent avant les entrées horodatées du jour).
List<AgendaEntry> buildAgenda({
  required Iterable<CalendarEvent> events,
  required Iterable<TaskItem> tasks,
}) {
  final entries = <AgendaEntry>[
    for (final event in events) AgendaEntry.fromEvent(event),
    for (final task in tasks)
      if (task.dueAt != null) AgendaEntry.fromTask(task),
  ];
  entries.sort((a, b) {
    final byDay = a.day.compareTo(b.day);
    if (byDay != 0) {
      return byDay;
    }
    if (a.hasTime != b.hasTime) {
      return a.hasTime ? 1 : -1;
    }
    return a.start.compareTo(b.start);
  });
  return entries;
}

bool agendaMatches(AgendaEntry entry, AgendaFilter filter, DateTime now) {
  final day = entry.day;
  final today = dateOnly(now);
  return switch (filter) {
    AgendaFilter.today => day == today,
    AgendaFilter.week =>
      !day.isBefore(startOfWeek(now)) &&
          day.isBefore(addDays(startOfWeek(now), 7)),
    AgendaFilter.upcoming => day.isAfter(today),
    AgendaFilter.history => day.isBefore(today),
  };
}

List<AgendaEntry> agendaFor({
  required Iterable<CalendarEvent> events,
  required Iterable<TaskItem> tasks,
  required AgendaFilter filter,
  required DateTime now,
}) {
  final entries = buildAgenda(events: events, tasks: tasks)
      .where((entry) => agendaMatches(entry, filter, now))
      .toList();
  if (filter == AgendaFilter.history) {
    return entries.reversed.toList();
  }
  return entries;
}
