import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase(this.db);

  final Database db;

  static const fileName = 'assistant.sqlite';
  static const version = 3;

  static Future<AppDatabase> open({String? databasePath}) async {
    final file = databasePath ??
        p.join((await getApplicationSupportDirectory()).path, fileName);
    final database = await openDatabase(
      file,
      version: version,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, createdVersion) async {
        await _createConversationTables(db);
        await _createContentTables(db);
        await _upgradeTasksToV3(db);
        await _createNotificationTables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createContentTables(db);
        }
        if (oldVersion < 3) {
          await _upgradeTasksToV3(db);
          await _createNotificationTables(db);
        }
      },
    );
    return AppDatabase(database);
  }

  Future<void> close() => db.close();
}

Future<void> _createConversationTables(Database db) async {
  await db.execute('''
    CREATE TABLE settings (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL
    )
  ''');
  await db.execute('''
    CREATE TABLE conversations (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL
    )
  ''');
  await db.execute('''
    CREATE TABLE messages (
      id TEXT PRIMARY KEY,
      conversation_id TEXT NOT NULL,
      role TEXT NOT NULL,
      body TEXT NOT NULL,
      created_at INTEGER NOT NULL
    )
  ''');
}

Future<void> _createContentTables(Database db) async {
  await db.execute('''
    CREATE TABLE IF NOT EXISTS tasks (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      due_at INTEGER,
      done INTEGER NOT NULL,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL
    )
  ''');
  await db.execute('''
    CREATE TABLE IF NOT EXISTS events (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      detail TEXT NOT NULL,
      starts_at INTEGER NOT NULL,
      ends_at INTEGER NOT NULL,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL
    )
  ''');
  await db.execute('''
    CREATE TABLE IF NOT EXISTS memories (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      body TEXT NOT NULL,
      category TEXT NOT NULL,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL
    )
  ''');
}

/// v3 : heure, description, durée et rappel sur les tâches.
/// Les tâches existantes gardent leur date ; sans heure (has_time = 0).
Future<void> _upgradeTasksToV3(Database db) async {
  await db.execute(
    "ALTER TABLE tasks ADD COLUMN description TEXT NOT NULL DEFAULT ''",
  );
  await db.execute(
    'ALTER TABLE tasks ADD COLUMN has_time INTEGER NOT NULL DEFAULT 0',
  );
  await db.execute('ALTER TABLE tasks ADD COLUMN duration_min INTEGER');
  await db.execute('ALTER TABLE tasks ADD COLUMN reminder_min INTEGER');
}

/// Table remplie par le service natif NovaNotificationListener (Kotlin) :
/// le schéma doit rester identique des deux côtés.
Future<void> _createNotificationTables(Database db) async {
  await db.execute('''
    CREATE TABLE IF NOT EXISTS captured_notifications (
      id TEXT PRIMARY KEY,
      package TEXT NOT NULL,
      source TEXT NOT NULL,
      app_label TEXT NOT NULL,
      sender TEXT NOT NULL,
      body TEXT NOT NULL,
      category TEXT NOT NULL,
      received_at INTEGER NOT NULL,
      analyzed_at INTEGER
    )
  ''');
  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_captured_received '
    'ON captured_notifications(received_at)',
  );
}
