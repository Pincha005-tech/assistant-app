import 'dart:io';

import 'package:agostinho_app/core/copy.dart';
import 'package:agostinho_app/data/local/sqlite_conversation_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('enregistre, relit et efface sans garder les messages', () async {
    final dir = await Directory.systemTemp.createTemp('assistant_sqlite');
    final repository = await SqliteConversationRepository.open(
      databasePath: p.join(dir.path, 'assistant.sqlite'),
    );
    addTearDown(() async {
      await repository.close();
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    });

    expect(await repository.isOnboardingDone(), isFalse);
    await repository.setOnboardingDone();
    expect(await repository.isOnboardingDone(), isTrue);

    final conversation = await repository.createConversation();
    expect(conversation.title, Copy.defaultConversationTitle);

    final message = await repository.addUserMessage(
      conversation.id,
      '  Bonjour depuis la base  ',
    );
    expect(message.body, 'Bonjour depuis la base');

    final stored = await repository.listMessages(conversation.id);
    expect(stored.single.body, 'Bonjour depuis la base');
    expect((await repository.listConversations()).single.title, 'Bonjour depuis la base');

    await repository.addUserMessage(conversation.id, 'Deuxième message');
    expect(
      (await repository.listConversations()).single.title,
      'Bonjour depuis la base',
    );

    await repository.deleteConversation(conversation.id);
    expect(await repository.listConversations(), isEmpty);
    expect(await repository.listMessages(conversation.id), isEmpty);
  });

  test('refuse un message vide', () async {
    final dir = await Directory.systemTemp.createTemp('assistant_sqlite_empty');
    final repository = await SqliteConversationRepository.open(
      databasePath: p.join(dir.path, 'assistant.sqlite'),
    );
    addTearDown(() async {
      await repository.close();
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    });

    final conversation = await repository.createConversation();
    expect(
      () => repository.addUserMessage(conversation.id, '   '),
      throwsArgumentError,
    );
    expect(await repository.listMessages(conversation.id), isEmpty);
  });
}
