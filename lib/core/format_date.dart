import '../data/local/records.dart';

const _weekdays = [
  'lundi',
  'mardi',
  'mercredi',
  'jeudi',
  'vendredi',
  'samedi',
  'dimanche',
];

const _months = [
  'janvier',
  'février',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'août',
  'septembre',
  'octobre',
  'novembre',
  'décembre',
];

const _shortMonths = [
  'janv.',
  'févr.',
  'mars',
  'avr.',
  'mai',
  'juin',
  'juil.',
  'août',
  'sept.',
  'oct.',
  'nov.',
  'déc.',
];

String formatLongDate(DateTime value) {
  final local = value.toLocal();
  final weekday = _weekdays[local.weekday - 1];
  final month = _months[local.month - 1];
  return '${_capitalize(weekday)} ${local.day} $month ${local.year}';
}

String formatShortDate(DateTime value) {
  final local = value.toLocal();
  String two(int number) => number.toString().padLeft(2, '0');
  return '${two(local.day)}/${two(local.month)}/${local.year} ${two(local.hour)}:${two(local.minute)}';
}

String formatDuration(int minutes) {
  if (minutes < 60) {
    return '$minutes min';
  }
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return rest == 0 ? '$hours h' : '$hours h ${rest.toString().padLeft(2, '0')}';
}

String formatClock(DateTime value) {
  final local = value.toLocal();
  String two(int number) => number.toString().padLeft(2, '0');
  return '${two(local.hour)}:${two(local.minute)}';
}

String formatDayHeading(DateTime value) {
  final local = value.toLocal();
  final weekday = _capitalize(_weekdays[local.weekday - 1].substring(0, 3));
  final month = _capitalize(_months[local.month - 1]);
  return '$weekday ${local.day} $month ${local.year}';
}

String formatDueLabel(DateTime? due, DateTime now) {
  if (due == null) {
    return 'Sans échéance';
  }
  final day = DateTime(due.year, due.month, due.day);
  final today = DateTime(now.year, now.month, now.day);
  if (day == today) {
    return 'Aujourd\'hui';
  }
  if (day == addDays(today, 1)) {
    return 'Demain';
  }
  return '${due.day} ${_shortMonths[due.month - 1]}';
}

/// « Demain · 14:30 », « 10 déc. », « Sans échéance »…
String formatTaskDue(TaskItem task, DateTime now) {
  final due = task.dueAt;
  final label = formatDueLabel(due, now);
  if (due == null || !task.hasTime) {
    return label;
  }
  return '$label · ${formatClock(due)}';
}

String dailySummaryText({
  required int openTasks,
  required int todayEvents,
}) {
  if (openTasks == 0 && todayEvents == 0) {
    return 'Rien de prévu pour le moment. Vos tâches et vos événements apparaîtront ici.';
  }
  final tasks = openTasks <= 1 ? '$openTasks tâche' : '$openTasks tâches';
  final events = todayEvents <= 1
      ? '$todayEvents événement'
      : '$todayEvents événements';
  return 'Vous avez $tasks à faire et $events aujourd\'hui.';
}

String _capitalize(String value) {
  if (value.isEmpty) {
    return value;
  }
  return value[0].toUpperCase() + value.substring(1);
}

DateTime dateOnly(DateTime value) {
  final local = value.toLocal();
  return DateTime(local.year, local.month, local.day);
}

/// Ajoute des jours calendaires (pas des tranches de 24 h) : reste correct
/// aux changements d'heure d'été/hiver, de mois et d'année.
DateTime addDays(DateTime day, int days) {
  return DateTime(day.year, day.month, day.day + days);
}

/// Lundi de la semaine de [value], à minuit, en heure locale.
DateTime startOfWeek(DateTime value) {
  final day = dateOnly(value);
  return addDays(day, -(day.weekday - 1));
}
