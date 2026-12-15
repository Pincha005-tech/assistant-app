import 'package:agostinho_app/core/agenda.dart';
import 'package:agostinho_app/core/format_date.dart';
import 'package:agostinho_app/data/local/records.dart';
import 'package:flutter_test/flutter_test.dart';

TaskItem task(
  String id,
  DateTime? due, {
  bool hasTime = false,
  bool done = false,
}) {
  return TaskItem(
    id: id,
    title: 'Tâche $id',
    dueAt: due,
    hasTime: hasTime,
    done: done,
    updatedAt: DateTime(2026, 12, 1),
  );
}

List<String> ids(List<AgendaEntry> entries) => [for (final e in entries) e.id];

List<AgendaEntry> view(AgendaFilter filter, DateTime now, List<TaskItem> tasks) {
  return agendaFor(events: const [], tasks: tasks, filter: filter, now: now);
}

void main() {
  // Mercredi 9 décembre 2026 ; la semaine va du lundi 7 au dimanche 13.
  final wednesdayTask = task('w', DateTime(2026, 12, 9, 14, 30), hasTime: true);

  test('une même tâche passe de « à venir » à « aujourd\'hui » puis « historique »', () {
    final tuesday = DateTime(2026, 12, 8, 23, 59);
    expect(ids(view(AgendaFilter.today, tuesday, [wednesdayTask])), isEmpty);
    expect(ids(view(AgendaFilter.week, tuesday, [wednesdayTask])), ['w']);
    expect(ids(view(AgendaFilter.upcoming, tuesday, [wednesdayTask])), ['w']);

    final wednesday = DateTime(2026, 12, 9, 0, 1);
    expect(ids(view(AgendaFilter.today, wednesday, [wednesdayTask])), ['w']);
    expect(ids(view(AgendaFilter.week, wednesday, [wednesdayTask])), ['w']);
    expect(ids(view(AgendaFilter.upcoming, wednesday, [wednesdayTask])), isEmpty);

    final thursday = DateTime(2026, 12, 10, 8);
    expect(ids(view(AgendaFilter.today, thursday, [wednesdayTask])), isEmpty);
    expect(ids(view(AgendaFilter.history, thursday, [wednesdayTask])), ['w']);
    // Toujours dans la semaine en cours : rien n'a été supprimé ni dupliqué.
    expect(ids(view(AgendaFilter.week, thursday, [wednesdayTask])), ['w']);
  });

  test('la semaine commence le lundi et finit le dimanche', () {
    final sunday = task('s', DateTime(2026, 12, 13, 18));
    final nextMonday = task('m', DateTime(2026, 12, 14, 9));
    final previousSunday = task('p', DateTime(2026, 12, 6, 9));
    final now = DateTime(2026, 12, 9, 12);
    final week = ids(
      view(AgendaFilter.week, now, [sunday, nextMonday, previousSunday]),
    );
    expect(week, ['s']);
  });

  test('changement d\'année : le 31 décembre est dans la semaine du 1er janvier', () {
    final newYearsEve = task('nye', DateTime(2026, 12, 31, 20));
    final friday = DateTime(2027, 1, 1, 10); // semaine du lundi 28 déc. au 3 janv.
    expect(ids(view(AgendaFilter.week, friday, [newYearsEve])), ['nye']);
    expect(ids(view(AgendaFilter.today, friday, [newYearsEve])), isEmpty);
    expect(ids(view(AgendaFilter.history, friday, [newYearsEve])), ['nye']);
  });

  test('changement de mois : le 1er du mois suivant n\'est pas « aujourd\'hui »', () {
    final first = task('first', DateTime(2027, 2, 1, 9));
    final lastOfJanuary = DateTime(2027, 1, 31, 23, 30);
    expect(ids(view(AgendaFilter.today, lastOfJanuary, [first])), isEmpty);
    expect(ids(view(AgendaFilter.upcoming, lastOfJanuary, [first])), ['first']);
    expect(
      ids(view(AgendaFilter.today, DateTime(2027, 2, 1, 0, 5), [first])),
      ['first'],
    );
  });

  test('les jours sont calendaires, y compris au changement d\'heure', () {
    // Changement d'heure européen le 25 octobre 2026 : la journée fait 25 h.
    expect(addDays(DateTime(2026, 10, 24), 1), DateTime(2026, 10, 25));
    expect(addDays(DateTime(2026, 10, 25), 1), DateTime(2026, 10, 26));
    expect(startOfWeek(DateTime(2026, 10, 25, 12)), DateTime(2026, 10, 19));
    expect(
      addDays(startOfWeek(DateTime(2026, 10, 25, 12)), 7),
      DateTime(2026, 10, 26),
    );
    expect(addDays(DateTime(2026, 12, 31), 1), DateTime(2027, 1, 1));
    expect(addDays(DateTime(2028, 2, 28), 1), DateTime(2028, 2, 29));
  });

  test('une tâche sans échéance n\'entre pas dans l\'agenda', () {
    final entries = buildAgenda(events: const [], tasks: [task('x', null)]);
    expect(entries, isEmpty);
  });

  test('une tâche donne une seule entrée, triée : sans heure d\'abord, puis par heure', () {
    final late = task('late', DateTime(2026, 12, 9, 18), hasTime: true);
    final early = task('early', DateTime(2026, 12, 9, 8), hasTime: true);
    final allDay = task('allday', DateTime(2026, 12, 9), hasTime: false);
    final entries = view(
      AgendaFilter.today,
      DateTime(2026, 12, 9, 12),
      [late, early, allDay],
    );
    expect(ids(entries), ['allday', 'early', 'late']);
  });

  test('les événements et les tâches partagent la même vue', () {
    final event = CalendarEvent(
      id: 'e',
      title: 'Cours',
      detail: '',
      startsAt: DateTime(2026, 12, 9, 10),
      endsAt: DateTime(2026, 12, 9, 11),
    );
    final entries = agendaFor(
      events: [event],
      tasks: [wednesdayTask],
      filter: AgendaFilter.today,
      now: DateTime(2026, 12, 9, 9),
    );
    expect(ids(entries), ['e', 'w']);
    expect(entries.map((e) => e.kind), [AgendaKind.event, AgendaKind.task]);
  });

  test('une tâche terminée reste visible dans l\'agenda de son jour', () {
    final done = task('d', DateTime(2026, 12, 9, 10), hasTime: true, done: true);
    expect(
      ids(view(AgendaFilter.today, DateTime(2026, 12, 9, 12), [done])),
      ['d'],
    );
  });

  test('le rappel est calculé avant l\'échéance, seulement si l\'heure est précisée', () {
    final timed = task(
      't',
      DateTime(2026, 12, 10, 14, 30),
      hasTime: true,
    ).copyWith(reminderMinutes: 30);
    expect(timed.reminderAt, DateTime(2026, 12, 10, 14, 0));

    final noTime = task('n', DateTime(2026, 12, 10)).copyWith(reminderMinutes: 30);
    expect(noTime.reminderAt, isNull);

    final noReminder = task('r', DateTime(2026, 12, 10, 9), hasTime: true);
    expect(noReminder.reminderAt, isNull);
  });

  test('retirer l\'échéance retire aussi l\'heure', () {
    final timed = task(
      't',
      DateTime(2026, 12, 10, 14, 30),
      hasTime: true,
    ).copyWith(reminderMinutes: 15);
    final cleared = timed.copyWith(clearDueAt: true);
    expect(cleared.dueAt, isNull);
    expect(cleared.hasTime, isFalse);
  });
}
