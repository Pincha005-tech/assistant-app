import 'package:sqflite/sqflite.dart';

import '../../core/copy.dart';
import 'app_database.dart';
import 'conversation_repository.dart';
import 'models.dart';

class SqliteConversationRepository implements ConversationRepository {
  SqliteConversationRepository(this._db);

  final Database _db;

  Future<void> close() => _db.close();

  static Future<SqliteConversationRepository> open({String? databasePath}) async {
    final database = await AppDatabase.open(databasePath: databasePath);
    return SqliteConversationRepository(database.db);
  }

  @override
  Future<bool> isOnboardingDone() async {
    final rows = await _db.query(
      'settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['onboarding_done'],
      limit: 1,
    );
    return rows.isNotEmpty && rows.first['value'] == '1';
  }

  @override
  Future<void> setOnboardingDone() {
    return _db.insert('settings', {
      'key': 'onboarding_done',
      'value': '1',
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<List<ConversationSummary>> listConversations() async {
    final rows = await _db.query(
      'conversations',
      orderBy: 'updated_at DESC',
    );
    return rows.map(_conversationFromRow).toList();
  }

  @override
  Future<ConversationSummary> createConversation() async {
    final now = DateTime.now();
    final summary = ConversationSummary(
      id: newId(),
      title: Copy.defaultConversationTitle,
      updatedAt: now,
    );
    await _db.insert('conversations', {
      'id': summary.id,
      'title': summary.title,
      'created_at': now.millisecondsSinceEpoch,
      'updated_at': now.millisecondsSinceEpoch,
    });
    return summary;
  }

  @override
  Future<void> deleteConversation(String id) {
    return _db.transaction((txn) async {
      await txn.delete(
        'messages',
        where: 'conversation_id = ?',
        whereArgs: [id],
      );
      await txn.delete(
        'conversations',
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  @override
  Future<void> deleteAll() {
    return _db.transaction((txn) async {
      await txn.delete('messages');
      await txn.delete('conversations');
    });
  }

  @override
  Future<List<StoredMessage>> listMessages(String conversationId) async {
    final rows = await _db.query(
      'messages',
      columns: ['id', 'conversation_id', 'role', 'body', 'created_at'],
      where: 'conversation_id = ?',
      whereArgs: [conversationId],
      orderBy: 'created_at ASC',
    );
    return rows.map(_messageFromRow).toList();
  }

  @override
  Future<StoredMessage> addUserMessage(
    String conversationId,
    String body,
  ) {
    return _insertMessage(
      conversationId: conversationId,
      body: body,
      role: MessageRole.user,
      updateTitle: true,
    );
  }

  @override
  Future<StoredMessage> addNotice({
    required String conversationId,
    required String body,
    required MessageRole role,
  }) {
    if (role == MessageRole.user) {
      throw ArgumentError.value(role, 'role', 'use addUserMessage');
    }
    return _insertMessage(
      conversationId: conversationId,
      body: body,
      role: role,
      updateTitle: false,
    );
  }

  Future<StoredMessage> _insertMessage({
    required String conversationId,
    required String body,
    required MessageRole role,
    required bool updateTitle,
  }) async {
    final trimmed = body.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(body, 'body', 'empty message');
    }

    final now = DateTime.now();
    final message = StoredMessage(
      id: newId(),
      conversationId: conversationId,
      body: trimmed,
      createdAt: now,
      role: role,
    );

    await _db.transaction((txn) async {
      final existing = await txn.query(
        'conversations',
        columns: ['title'],
        where: 'id = ?',
        whereArgs: [conversationId],
        limit: 1,
      );
      if (existing.isEmpty) {
        throw StateError('missing conversation');
      }
      final currentTitle = existing.first['title'] as String;
      var nextTitle = currentTitle;
      if (updateTitle) {
        final countRows = await txn.rawQuery(
          '''
          SELECT COUNT(*) AS count FROM messages
          WHERE conversation_id = ? AND role = ?
          ''',
          [conversationId, MessageRole.user.name],
        );
        final count = Sqflite.firstIntValue(countRows) ?? 0;
        nextTitle = titleAfterFirstMessage(
              currentTitle: currentTitle,
              trimmedBody: trimmed,
              isFirstMessage: count == 0,
            ) ??
            currentTitle;
      }
      await txn.insert('messages', {
        'id': message.id,
        'conversation_id': conversationId,
        'role': role.name,
        'body': trimmed,
        'created_at': now.millisecondsSinceEpoch,
      });
      await txn.update(
        'conversations',
        {
          'title': nextTitle,
          'updated_at': now.millisecondsSinceEpoch,
        },
        where: 'id = ?',
        whereArgs: [conversationId],
      );
    });

    return message;
  }
}

ConversationSummary _conversationFromRow(Map<String, Object?> row) {
  return ConversationSummary(
    id: row['id']! as String,
    title: row['title']! as String,
    updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at']! as int),
  );
}

StoredMessage _messageFromRow(Map<String, Object?> row) {
  return StoredMessage(
    id: row['id']! as String,
    conversationId: row['conversation_id']! as String,
    body: row['body']! as String,
    createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at']! as int),
    role: messageRoleFromStorage(row['role'] as String? ?? 'user'),
  );
}
