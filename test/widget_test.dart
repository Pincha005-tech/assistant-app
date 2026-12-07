import 'package:agostinho_app/app.dart';
import 'package:agostinho_app/core/copy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'memory_content_repository.dart';
import 'memory_conversation_repository.dart';

void main() {
  testWidgets('Audrey affiche l\'accueil et enregistre une tâche', (tester) async {
    final conversations = MemoryConversationRepository();
    final content = MemoryContentRepository();
    await _open(tester, conversations, content);

    expect(find.text('Bonjour, Agostinho'), findsOneWidget);
    expect(find.textContaining(Copy.noPlans), findsWidgets);

    await tester.tap(find.byKey(const Key('open_tasks')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add_task_button')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('task_title_field')), 'Réviser le cours');
    await tester.tap(find.byKey(const Key('save_task_button')));
    await tester.pumpAndSettle();

    expect(find.text('Réviser le cours'), findsWidgets);

    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(find.textContaining(Copy.emptyTasks), findsWidgets);

    await tester.tap(find.byKey(const Key('tasks_done_tab')));
    await tester.pumpAndSettle();
    expect(find.text('Réviser le cours'), findsOneWidget);

    await tester.pumpWidget(
      AssistantApp(
        key: UniqueKey(),
        conversations: conversations,
        content: content,
        splashDuration: Duration.zero,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open_tasks')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tasks_done_tab')));
    await tester.pumpAndSettle();
    expect(find.text('Réviser le cours'), findsOneWidget);
  });

  testWidgets('le chat n\'invente pas de réponse', (tester) async {
    await _open(
      tester,
      MemoryConversationRepository(),
      MemoryContentRepository(),
    );

    await tester.tap(find.byKey(const Key('open_chat')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('message_field')),
      'Résume mes messages WhatsApp',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('send_button')));
    await tester.pumpAndSettle();

    expect(find.text('Résume mes messages WhatsApp'), findsOneWidget);
    expect(find.text(Copy.aiUnavailable), findsOneWidget);
    expect(find.text('3 messages importants'), findsNothing);
    expect(find.byKey(const Key('generating_indicator')), findsNothing);
  });

  testWidgets('WhatsApp et Gmail restent non connectés', (tester) async {
    await _open(
      tester,
      MemoryConversationRepository(),
      MemoryContentRepository(),
    );

    await tester.tap(find.text(Copy.navNotifications));
    await tester.pumpAndSettle();

    expect(find.textContaining(Copy.statusOff), findsWidgets);
    expect(find.textContaining(Copy.statusConnected), findsNothing);

    await tester.tap(find.byKey(const Key('gmail_switch')));
    await tester.pumpAndSettle();

    expect(find.textContaining(Copy.statusAuthorization), findsOneWidget);
    expect(find.textContaining(Copy.statusConnected), findsNothing);
  });
}

Future<void> _open(
  WidgetTester tester,
  MemoryConversationRepository conversations,
  MemoryContentRepository content,
) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    AssistantApp(
      conversations: conversations,
      content: content,
      splashDuration: Duration.zero,
    ),
  );
  await tester.pumpAndSettle();
}
