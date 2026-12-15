import 'package:sqflite/sqflite.dart';

import 'content_repository.dart';
import 'models.dart';
import 'records.dart';

class SqliteContentRepository implements ContentRepository {
  SqliteContentRepository(this._db);

  final Database _db;

  @override
  Future<List<TaskItem>> listTasks() async {
    final rows = await _db.query(
      'tasks',
      orderBy: 'done ASC, CASE WHEN due_at IS NULL THEN 1 ELSE 0 END, due_at ASC',
    );
    return rows.map(_taskFromRow).toList();
  }

  @override
  Future<TaskItem> addTask({
    required String title,
    DateTime? dueAt,
    String description = '',
    bool hasTime = false,
    int? durationMinutes,
    int? reminderMinutes,
  }) async {
    final trimmed = _requiredText(title);
    final now = DateTime.now();
    final task = TaskItem(
      id: newId(),
      title: trimmed,
      description: description.trim(),
      dueAt: dueAt,
      hasTime: dueAt != null && hasTime,
      durationMinutes: dueAt != null && hasTime ? durationMinutes : null,
      reminderMinutes: dueAt != null && hasTime ? reminderMinutes : null,
      done: false,
      updatedAt: now,
    );
    await _db.insert('tasks', {
      'id': task.id,
      'title': task.title,
      'description': task.description,
      'due_at': dueAt?.millisecondsSinceEpoch,
      'has_time': task.hasTime ? 1 : 0,
      'duration_min': task.durationMinutes,
      'reminder_min': task.reminderMinutes,
      'done': 0,
      'created_at': now.millisecondsSinceEpoch,
      'updated_at': now.millisecondsSinceEpoch,
    });
    return task;
  }

  @override
  Future<void> updateTask(TaskItem task) async {
    final trimmed = _requiredText(task.title);
    final timed = task.dueAt != null && task.hasTime;
    await _db.update(
      'tasks',
      {
        'title': trimmed,
        'description': task.description.trim(),
        'due_at': task.dueAt?.millisecondsSinceEpoch,
        'has_time': timed ? 1 : 0,
        'duration_min': timed ? task.durationMinutes : null,
        'reminder_min': timed ? task.reminderMinutes : null,
        'done': task.done ? 1 : 0,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [task.id],
    );
  }

  @override
  Future<void> deleteTask(String id) {
    return _db.delete('tasks', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<List<CalendarEvent>> listEvents() async {
    final rows = await _db.query('events', orderBy: 'starts_at ASC');
    return rows.map(_eventFromRow).toList();
  }

  @override
  Future<CalendarEvent> addEvent({
    required String title,
    required String detail,
    required DateTime startsAt,
    required DateTime endsAt,
  }) async {
    _validateEvent(startsAt, endsAt);
    final now = DateTime.now();
    final event = CalendarEvent(
      id: newId(),
      title: _requiredText(title),
      detail: detail.trim(),
      startsAt: startsAt,
      endsAt: endsAt,
    );
    await _db.insert('events', {
      'id': event.id,
      'title': event.title,
      'detail': event.detail,
      'starts_at': startsAt.millisecondsSinceEpoch,
      'ends_at': endsAt.millisecondsSinceEpoch,
      'created_at': now.millisecondsSinceEpoch,
      'updated_at': now.millisecondsSinceEpoch,
    });
    return event;
  }

  @override
  Future<void> updateEvent(CalendarEvent event) async {
    _validateEvent(event.startsAt, event.endsAt);
    await _db.update(
      'events',
      {
        'title': _requiredText(event.title),
        'detail': event.detail.trim(),
        'starts_at': event.startsAt.millisecondsSinceEpoch,
        'ends_at': event.endsAt.millisecondsSinceEpoch,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [event.id],
    );
  }

  @override
  Future<void> deleteEvent(String id) {
    return _db.delete('events', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<List<MemoryNote>> listMemories() async {
    final rows = await _db.query('memories', orderBy: 'updated_at DESC');
    return rows.map(_memoryFromRow).toList();
  }

  @override
  Future<MemoryNote> addMemory({
    required String title,
    required String body,
    required String category,
  }) async {
    final now = DateTime.now();
    final note = MemoryNote(
      id: newId(),
      title: _requiredText(title),
      body: body.trim(),
      category: _requiredText(category),
      updatedAt: now,
    );
    await _db.insert('memories', {
      'id': note.id,
      'title': note.title,
      'body': note.body,
      'category': note.category,
      'created_at': now.millisecondsSinceEpoch,
      'updated_at': now.millisecondsSinceEpoch,
    });
    return note;
  }

  @override
  Future<void> deleteMemory(String id) {
    return _db.delete('memories', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<UserPreferences> loadPreferences() async {
    final rows = await _db.query('settings');
    final values = <String, String>{
      for (final row in rows) row['key']! as String: row['value']! as String,
    };
    final storedName = values['profile_name']?.trim();
    return UserPreferences(
      profileName: storedName == null || storedName.isEmpty
          ? UserPreferences.fallbackName
          : storedName,
      autoSummaryRequested: values['auto_summary'] == '1',
      collectNotifications: values['notif_collect'] == '1',
      enabledSources: _sourcesFromStorage(values['notif_sources']),
    );
  }

  @override
  Future<void> savePreferences(UserPreferences preferences) async {
    final name = preferences.profileName.trim().isEmpty
        ? UserPreferences.fallbackName
        : preferences.profileName.trim();
    await _put('profile_name', name);
    await _put('auto_summary', preferences.autoSummaryRequested ? '1' : '0');
    // Ces deux clés sont aussi lues par le service Android natif.
    await _put('notif_collect', preferences.collectNotifications ? '1' : '0');
    await _put(
      'notif_sources',
      preferences.enabledSources.map((source) => source.id).join(','),
    );
  }

  @override
  Future<void> deletePersonalContent() {
    return _db.transaction((txn) async {
      await txn.delete('tasks');
      await txn.delete('events');
      await txn.delete('memories');
      await txn.delete('captured_notifications');
    });
  }

  Future<void> _put(String key, String value) {
    return _db.insert('settings', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}

String _requiredText(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) {
    throw ArgumentError.value(value, 'value', 'empty text');
  }
  return trimmed;
}

void _validateEvent(DateTime startsAt, DateTime endsAt) {
  if (!endsAt.isAfter(startsAt)) {
    throw ArgumentError('event end must follow start');
  }
}

Set<NotificationSource> _sourcesFromStorage(String? value) {
  if (value == null) {
    return UserPreferences.defaults.enabledSources;
  }
  return {
    for (final id in value.split(',')) ?NotificationSource.fromId(id.trim()),
  };
}

TaskItem _taskFromRow(Map<String, Object?> row) {
  final due = row['due_at'] as int?;
  return TaskItem(
    id: row['id']! as String,
    title: row['title']! as String,
    description: (row['description'] as String?) ?? '',
    dueAt: due == null ? null : DateTime.fromMillisecondsSinceEpoch(due),
    hasTime: ((row['has_time'] as int?) ?? 0) == 1,
    durationMinutes: row['duration_min'] as int?,
    reminderMinutes: row['reminder_min'] as int?,
    done: (row['done'] as int) == 1,
    updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at']! as int),
  );
}

CalendarEvent _eventFromRow(Map<String, Object?> row) {
  return CalendarEvent(
    id: row['id']! as String,
    title: row['title']! as String,
    detail: row['detail']! as String,
    startsAt: DateTime.fromMillisecondsSinceEpoch(row['starts_at']! as int),
    endsAt: DateTime.fromMillisecondsSinceEpoch(row['ends_at']! as int),
  );
}

MemoryNote _memoryFromRow(Map<String, Object?> row) {
  return MemoryNote(
    id: row['id']! as String,
    title: row['title']! as String,
    body: row['body']! as String,
    category: row['category']! as String,
    updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at']! as int),
  );
}
