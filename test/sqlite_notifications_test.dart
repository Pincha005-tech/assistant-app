import 'dart:io';

import 'package:agostinho_app/data/local/app_database.dart';
import 'package:agostinho_app/data/local/records.dart';
import 'package:agostinho_app/data/local/sqlite_content_repository.dart';
import 'package:agostinho_app/data/local/sqlite_notification_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<Directory> tempDir() async {
  final dir = await Directory.systemTemp.createTemp('nova_notif');
  addTearDown(() async {
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  });
  return dir;
}

/// Reproduit l'INSERT du service Kotlin NovaNotificationListener.
Future<int> kotlinInsert(Database db, String key, {String body = 'Salut'}) {
  return db.insert('captured_notifications', {
    'id': key,
    'package': 'com.whatsapp',
    'source': 'whatsapp',
    'app_label': 'WhatsApp',
    'sender': 'Awa',
    'body': body,
    'category': 'msg',
    'received_at': DateTime(2026, 12, 9, 10).millisecondsSinceEpoch,
  }, conflictAlgorithm: ConflictAlgorithm.ignore);
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('migration v2 → v3 : les tâches existantes sont conservées', () async {
    final dir = await tempDir();
    final path = p.join(dir.path, 'assistant.sqlite');

    // Base telle que l'APK précédent l'avait créée (version 2).
    final old = await openDatabase(
      path,
      version: 2,
      onCreate: (db, _) async {
        await db.execute(
          'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE conversations (id TEXT PRIMARY KEY, title TEXT NOT NULL, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE messages (id TEXT PRIMARY KEY, conversation_id TEXT NOT NULL, role TEXT NOT NULL, body TEXT NOT NULL, created_at INTEGER NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE tasks (id TEXT PRIMARY KEY, title TEXT NOT NULL, due_at INTEGER, done INTEGER NOT NULL, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE events (id TEXT PRIMARY KEY, title TEXT NOT NULL, detail TEXT NOT NULL, starts_at INTEGER NOT NULL, ends_at INTEGER NOT NULL, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE memories (id TEXT PRIMARY KEY, title TEXT NOT NULL, body TEXT NOT NULL, category TEXT NOT NULL, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)',
        );
        await db.insert('tasks', {
          'id': 'old1',
          'title': 'Ancienne tâche',
          'due_at': DateTime(2026, 12, 12).millisecondsSinceEpoch,
          'done': 0,
          'created_at': 1,
          'updated_at': 1,
        });
        await db.insert('settings', {
          'key': 'whatsapp_link',
          'value': 'authorization_required',
        });
      },
    );
    await old.close();

    final upgraded = await AppDatabase.open(databasePath: path);
    final tasks = await SqliteContentRepository(upgraded.db).listTasks();
    expect(tasks, hasLength(1));
    expect(tasks.single.title, 'Ancienne tâche');
    expect(tasks.single.dueAt, DateTime(2026, 12, 12));
    expect(tasks.single.hasTime, isFalse);
    expect(tasks.single.reminderMinutes, isNull);

    // La table des notifications existe, et la collecte reste éteinte par défaut.
    expect(await SqliteNotificationRepository(upgraded.db).list(), isEmpty);
    final prefs = await SqliteContentRepository(upgraded.db).loadPreferences();
    expect(prefs.collectNotifications, isFalse);
    await upgraded.close();
  });

  test('une tâche garde heure, durée, description et rappel après réouverture', () async {
    final dir = await tempDir();
    final path = p.join(dir.path, 'assistant.sqlite');
    final first = await AppDatabase.open(databasePath: path);
    final due = DateTime(2026, 12, 10, 14, 30);
    await SqliteContentRepository(first.db).addTask(
      title: 'Préparer le rapport de projet',
      description: 'Version finale',
      dueAt: due,
      hasTime: true,
      durationMinutes: 90,
      reminderMinutes: 30,
    );
    await first.close();

    final second = await AppDatabase.open(databasePath: path);
    final repo = SqliteContentRepository(second.db);
    final task = (await repo.listTasks()).single;
    expect(task.dueAt, due);
    expect(task.hasTime, isTrue);
    expect(task.durationMinutes, 90);
    expect(task.reminderMinutes, 30);
    expect(task.description, 'Version finale');
    expect(task.reminderAt, DateTime(2026, 12, 10, 14, 0));

    // Modification de la date et de l'heure : un seul enregistrement.
    final moved = DateTime(2026, 12, 11, 9, 15);
    await repo.updateTask(task.copyWith(dueAt: moved, done: true));
    final updated = await repo.listTasks();
    expect(updated, hasLength(1));
    expect(updated.single.dueAt, moved);
    expect(updated.single.done, isTrue);

    await repo.deleteTask(task.id);
    expect(await repo.listTasks(), isEmpty);
    await second.close();
  });

  test('une tâche sans heure ne garde ni durée ni rappel', () async {
    final dir = await tempDir();
    final db = await AppDatabase.open(
      databasePath: p.join(dir.path, 'a.sqlite'),
    );
    final repo = SqliteContentRepository(db.db);
    await repo.addTask(
      title: 'Sans heure',
      dueAt: DateTime(2026, 12, 10),
      hasTime: false,
      durationMinutes: 60,
      reminderMinutes: 10,
    );
    final task = (await repo.listTasks()).single;
    expect(task.durationMinutes, isNull);
    expect(task.reminderMinutes, isNull);
    await db.close();
  });

  test('anti-doublons : la même notification n\'est stockée qu\'une fois', () async {
    final dir = await tempDir();
    final db = await AppDatabase.open(
      databasePath: p.join(dir.path, 'a.sqlite'),
    );
    expect(await kotlinInsert(db.db, 'k1'), isNonZero);
    await kotlinInsert(db.db, 'k1'); // même clé : ignorée
    await kotlinInsert(db.db, 'k2', body: 'Autre message');
    final repo = SqliteNotificationRepository(db.db);
    expect(await repo.list(), hasLength(2));
    await db.close();
  });

  test('marquer analysée, filtrer par période, tout supprimer', () async {
    final dir = await tempDir();
    final db = await AppDatabase.open(
      databasePath: p.join(dir.path, 'a.sqlite'),
    );
    await kotlinInsert(db.db, 'k1');
    final repo = SqliteNotificationRepository(db.db);
    expect((await repo.list()).single.analyzed, isFalse);

    await repo.markAnalyzed(['k1']);
    final item = (await repo.list()).single;
    expect(item.analyzed, isTrue);
    expect(item.source, NotificationSource.whatsapp);

    expect(await repo.list(since: DateTime(2026, 12, 10)), isEmpty);
    expect(await repo.list(since: DateTime(2026, 12, 9)), hasLength(1));

    await repo.deleteAll();
    expect(await repo.list(), isEmpty);
    await db.close();
  });

  test('les réglages de collecte sont enregistrés pour le service natif', () async {
    final dir = await tempDir();
    final db = await AppDatabase.open(
      databasePath: p.join(dir.path, 'a.sqlite'),
    );
    final repo = SqliteContentRepository(db.db);
    await repo.savePreferences(
      UserPreferences.defaults.copyWith(
        collectNotifications: true,
        enabledSources: {NotificationSource.gmail},
      ),
    );
    // Ce que lit NovaNotificationListener.collectionAllowed().
    final rows = await db.db.query('settings');
    final values = {for (final r in rows) r['key']: r['value']};
    expect(values['notif_collect'], '1');
    expect(values['notif_sources'], 'gmail');

    final loaded = await repo.loadPreferences();
    expect(loaded.collectNotifications, isTrue);
    expect(loaded.enabledSources, {NotificationSource.gmail});

    await kotlinInsert(db.db, 'k1');
    await repo.deletePersonalContent();
    expect(await SqliteNotificationRepository(db.db).list(), isEmpty);
    await db.close();
  });
}
