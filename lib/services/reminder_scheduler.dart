import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../core/app_log.dart';
import '../data/local/records.dart';

/// Délais de rappel proposés dans le formulaire de tâche (en minutes).
const reminderChoices = <int>[0, 5, 10, 15, 30, 60, 1440];

String reminderLabel(int minutes) {
  return switch (minutes) {
    0 => 'À l\'heure prévue',
    < 60 => '$minutes min avant',
    60 => '1 h avant',
    1440 => '1 jour avant',
    _ => '$minutes min avant',
  };
}

/// Programme les rappels locaux des tâches. Rien n'est programmé si la tâche
/// n'a pas de rappel, est terminée, ou si l'heure du rappel est passée.
abstract class ReminderScheduler {
  const ReminderScheduler();

  /// Demande les autorisations utiles. Retourne faux si l'utilisateur refuse.
  Future<bool> ensurePermission();

  /// Programme (ou reprogramme) le rappel de [task], ou l'annule s'il n'y en a plus.
  Future<void> sync(TaskItem task);

  Future<void> cancel(String taskId);

  /// Reprogramme tous les rappels depuis la base (démarrage de l'app).
  Future<void> syncAll(Iterable<TaskItem> tasks);
}

class NoReminderScheduler extends ReminderScheduler {
  const NoReminderScheduler();

  @override
  Future<bool> ensurePermission() async => false;

  @override
  Future<void> sync(TaskItem task) async {}

  @override
  Future<void> cancel(String taskId) async {}

  @override
  Future<void> syncAll(Iterable<TaskItem> tasks) async {}
}

class LocalReminderScheduler extends ReminderScheduler {
  LocalReminderScheduler();

  static const _channelId = 'nova_task_reminders';
  static const _deviceChannel = MethodChannel('nova/device');

  final _plugin = FlutterLocalNotificationsPlugin();
  var _ready = false;

  Future<bool> _init() async {
    if (_ready) {
      return true;
    }
    if (kIsWeb || !Platform.isAndroid) {
      return false;
    }
    try {
      tzdata.initializeTimeZones();
      // Fuseau du téléphone, lu côté Android (MainActivity) : pas de plugin en plus.
      final zone = await _deviceChannel.invokeMethod<String>('timeZoneId');
      tz.setLocalLocation(tz.getLocation(zone ?? 'UTC'));
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_nova'),
        ),
      );
      _ready = true;
    } catch (error) {
      logEvent('reminder_init_failed');
      return false;
    }
    return true;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<bool> ensurePermission() async {
    if (!await _init()) {
      return false;
    }
    final android = _android;
    if (android == null) {
      return false;
    }
    var granted = await android.areNotificationsEnabled() ?? false;
    if (!granted) {
      granted = await android.requestNotificationsPermission() ?? false;
    }
    if (granted && !(await android.canScheduleExactNotifications() ?? true)) {
      // Facultatif : sans alarme exacte, le rappel peut arriver avec quelques
      // minutes de retard. On propose l'autorisation sans bloquer.
      await android.requestExactAlarmsPermission();
    }
    return granted;
  }

  /// Identifiant Android stable dérivé de l'id texte de la tâche.
  int _notificationId(String taskId) => taskId.hashCode & 0x7fffffff;

  @override
  Future<void> sync(TaskItem task) async {
    if (!await _init()) {
      return;
    }
    final id = _notificationId(task.id);
    await _plugin.cancel(id: id);
    final at = task.reminderAt;
    if (task.done || at == null || !at.isAfter(DateTime.now())) {
      return;
    }
    final android = _android;
    if (!(await android?.areNotificationsEnabled() ?? false)) {
      return;
    }
    final exact = await android?.canScheduleExactNotifications() ?? false;
    await _plugin.zonedSchedule(
      id: id,
      title: task.title,
      body: _body(task),
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'Rappels de tâches',
          channelDescription: 'Rappels avant l\'heure d\'une tâche',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
    );
    logEvent('reminder_scheduled');
  }

  String _body(TaskItem task) {
    final due = task.dueAt!;
    String two(int n) => n.toString().padLeft(2, '0');
    final clock = '${two(due.hour)}:${two(due.minute)}';
    return (task.reminderMinutes ?? 0) == 0
        ? 'C\'est l\'heure : $clock'
        : 'Prévu à $clock';
  }

  @override
  Future<void> cancel(String taskId) async {
    if (!await _init()) {
      return;
    }
    await _plugin.cancel(id: _notificationId(taskId));
  }

  @override
  Future<void> syncAll(Iterable<TaskItem> tasks) async {
    if (!await _init()) {
      return;
    }
    for (final task in tasks) {
      await sync(task);
    }
  }
}
