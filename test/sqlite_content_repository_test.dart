import 'dart:io';

import 'package:agostinho_app/data/local/app_database.dart';
import 'package:agostinho_app/data/local/records.dart';
import 'package:agostinho_app/data/local/sqlite_content_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('les tâches, événements et notes restent après réouverture', () async {
    final dir = await Directory.systemTemp.createTemp('nova_content');
    final path = p.join(dir.path, 'assistant.sqlite');
    addTearDown(() async {
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    });

    final first = await AppDatabase.open(databasePath: path);
    final repository = SqliteContentRepository(first.db);
    final start = DateTime(2026, 12, 10, 9);
    await repository.addTask(title: 'Réviser', dueAt: start);
    await repository.addEvent(
      title: 'Cours',
      detail: 'Sécurité réseau',
      startsAt: start,
      endsAt: start.add(const Duration(hours: 2)),
    );
    await repository.addMemory(
      title: 'Projet',
      body: 'Rendu vendredi',
      category: 'Études',
    );
    await repository.savePreferences(
      UserPreferences.defaults.copyWith(profileName: 'Agostinho'),
    );
    await first.close();

    final second = await AppDatabase.open(databasePath: path);
    final reloaded = SqliteContentRepository(second.db);
    addTearDown(second.close);
    expect((await reloaded.listTasks()).single.title, 'Réviser');
    expect((await reloaded.listEvents()).single.detail, 'Sécurité réseau');
    expect((await reloaded.listMemories()).single.body, 'Rendu vendredi');
    expect((await reloaded.loadPreferences()).profileName, 'Agostinho');

    await reloaded.deletePersonalContent();
    expect(await reloaded.listTasks(), isEmpty);
    expect(await reloaded.listEvents(), isEmpty);
    expect(await reloaded.listMemories(), isEmpty);
  });
}
