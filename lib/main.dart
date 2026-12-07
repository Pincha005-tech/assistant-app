import 'package:flutter/material.dart';

import 'app.dart';
import 'data/local/app_database.dart';
import 'data/local/database_bootstrap.dart';
import 'data/local/sqlite_content_repository.dart';
import 'data/local/sqlite_conversation_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  bootstrapDesktopDatabase();
  final database = await AppDatabase.open();
  runApp(
    AssistantApp(
      conversations: SqliteConversationRepository(database.db),
      content: SqliteContentRepository(database.db),
    ),
  );
}
