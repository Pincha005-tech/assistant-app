import 'package:agostinho_app/app.dart';
import 'package:agostinho_app/core/copy.dart';
import 'package:agostinho_app/services/ai_client.dart';
import 'package:agostinho_app/services/reminder_scheduler.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';
import 'memory_content_repository.dart';
import 'memory_conversation_repository.dart';

void main() {
  testWidgets('Nova affiche l\'accueil et enregistre une tâche', (tester) async {
    final conversations = MemoryConversationRepository();
    final content = MemoryContentRepository();
    await _open(tester, conversations, content);

    expect(find.text('Bonjour, Agostinho'), findsOneWidget);
    expect(find.textContaining(Copy.noPlans), findsWidgets);

    await _tab(tester, Copy.tasksTile);
    await tester.tap(find.byKey(const Key('add_task_button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('task_title_field')),
      'Réviser le cours',
    );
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
    await _tab(tester, Copy.tasksTile);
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

  testWidgets('la barre du bas et le menu ne répètent pas les mêmes écrans', (
    tester,
  ) async {
    await _open(
      tester,
      MemoryConversationRepository(),
      MemoryContentRepository(),
    );

    final bar = find.byType(NavigationBar);
    for (final label in [
      Copy.agendaTile,
      Copy.tasksTile,
      Copy.navNotifications,
    ]) {
      expect(find.descendant(of: bar, matching: find.text(label)), findsOneWidget);
    }

    await tester.tap(find.byKey(const Key('open_menu')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('menu_profile')), findsOneWidget);
    expect(find.byKey(const Key('menu_memory')), findsOneWidget);
    expect(find.byKey(const Key('menu_privacy')), findsOneWidget);
    final sheet = find.byType(BottomSheet);
    for (final label in [
      Copy.agendaTile,
      Copy.tasksTile,
      Copy.navNotifications,
    ]) {
      expect(find.descendant(of: sheet, matching: find.text(label)), findsNothing);
    }
  });

  testWidgets('une tâche du jour apparaît dans Aujourd\'hui et Cette semaine, sans doublon', (
    tester,
  ) async {
    final content = MemoryContentRepository();
    final now = DateTime.now();
    await content.addTask(
      title: 'Appeler le client',
      dueAt: DateTime(now.year, now.month, now.day, 23, 0),
      hasTime: true,
    );
    await _open(tester, MemoryConversationRepository(), content);

    await _tab(tester, Copy.agendaTile);
    expect(find.text('Appeler le client'), findsOneWidget); // « Aujourd'hui »
    expect(find.textContaining('23:00'), findsWidgets);

    await tester.tap(find.byKey(const Key('filter_week')));
    await tester.pumpAndSettle();
    expect(find.text('Appeler le client'), findsOneWidget);

    await tester.tap(find.byKey(const Key('filter_upcoming')));
    await tester.pumpAndSettle();
    expect(find.text('Appeler le client'), findsNothing);
    expect(content.tasks, hasLength(1));
  });

  testWidgets('cocher une tâche depuis l\'agenda la termine aussi dans Tâches', (
    tester,
  ) async {
    final content = MemoryContentRepository();
    final now = DateTime.now();
    await content.addTask(
      title: 'Envoyer la facture',
      dueAt: DateTime(now.year, now.month, now.day),
    );
    await _open(tester, MemoryConversationRepository(), content);

    await _tab(tester, Copy.agendaTile);
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(content.tasks.single.done, isTrue);

    await _tab(tester, Copy.tasksTile);
    expect(find.text('Envoyer la facture'), findsNothing); // onglet « À faire »
    await tester.tap(find.byKey(const Key('tasks_done_tab')));
    await tester.pumpAndSettle();
    expect(find.text('Envoyer la facture'), findsOneWidget);
  });

  testWidgets('une tâche avec heure et rappel programme le rappel, puis le supprime', (
    tester,
  ) async {
    final content = MemoryContentRepository();
    final reminders = RecordingReminderScheduler();
    await _open(
      tester,
      MemoryConversationRepository(),
      content,
      reminders: reminders,
    );

    await _tab(tester, Copy.tasksTile);
    await tester.tap(find.byKey(const Key('add_task_button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('task_title_field')),
      'Préparer le rapport',
    );

    // Date (sélecteur Material : on valide la date proposée).
    await tester.tap(find.byKey(const Key('task_date_tile')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    // Heure.
    await tester.tap(find.byKey(const Key('task_time_tile')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    // Rappel : 15 minutes avant.
    await tester.tap(find.byKey(const Key('task_reminder_field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(reminderLabel(15)).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save_task_button')));
    await tester.pumpAndSettle();

    final saved = content.tasks.single;
    expect(saved.hasTime, isTrue);
    expect(saved.reminderMinutes, 15);
    expect(reminders.synced.single.id, saved.id);

    // Suppression : le rappel est annulé.
    await tester.tap(find.text('Préparer le rapport'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(Copy.delete).first);
    await tester.tap(find.text(Copy.delete).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm_delete_button')));
    await tester.pumpAndSettle();
    expect(content.tasks, isEmpty);
    expect(reminders.cancelled, contains(saved.id));
  });

  testWidgets('notifications : accès refusé, état vide, rien n\'est collecté', (
    tester,
  ) async {
    final access = FakeNotificationAccess(granted: false);
    await _open(
      tester,
      MemoryConversationRepository(),
      MemoryContentRepository(),
      notifications: MemoryNotificationRepository(),
      access: access,
      height: 8000,
    );
    await _tab(tester, Copy.navNotifications);

    expect(find.text(Copy.accessMissing), findsOneWidget);
    expect(find.byKey(const Key('empty_notifications')), findsOneWidget);

    // Activer l'interrupteur de Nova sans l'accès Android : rien n'est « actif ».
    await tester.tap(find.byKey(const Key('collect_switch')));
    await tester.pumpAndSettle();
    expect(find.text(Copy.collectWaitingAccess), findsOneWidget);
    expect(find.text(Copy.sourceCollecting), findsNothing);

    await tester.tap(find.byKey(const Key('open_access_settings')));
    await tester.pumpAndSettle();
    expect(access.settingsOpened, 1);
  });

  testWidgets('notifications : accès accordé, collecte active, exclusion d\'une source', (
    tester,
  ) async {
    await _open(
      tester,
      MemoryConversationRepository(),
      MemoryContentRepository(),
      notifications: MemoryNotificationRepository(),
      access: FakeNotificationAccess(granted: true),
      height: 8000,
    );
    await _tab(tester, Copy.navNotifications);
    expect(find.text(Copy.accessGranted), findsOneWidget);

    await tester.tap(find.byKey(const Key('collect_switch')));
    await tester.pumpAndSettle();
    expect(find.text(Copy.sourceCollecting), findsNWidgets(3));

    await tester.ensureVisible(find.byKey(const Key('source_gmail')));
    await tester.tap(find.byKey(const Key('source_gmail')));
    await tester.pumpAndSettle();
    expect(find.text(Copy.sourceCollecting), findsNWidgets(2));
    expect(find.text(Copy.sourceOff), findsOneWidget);
  });

  testWidgets('notifications : liste, résumé honnête sans modèle, suppression', (
    tester,
  ) async {
    final repo = MemoryNotificationRepository([
      sampleNotification(id: 'a', sender: 'Awa', body: 'Réunion demain 10h'),
      sampleNotification(id: 'b', sender: 'Koffi', body: 'Tu as vu le devis ?'),
    ]);
    await _open(
      tester,
      MemoryConversationRepository(),
      MemoryContentRepository(),
      notifications: repo,
      access: FakeNotificationAccess(granted: true),
      height: 8000,
    );
    await _tab(tester, Copy.navNotifications);

    final scroll = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.byKey(const Key('summarize_button')),
      300,
      scrollable: scroll,
    );
    // Sans modèle : aucun résumé rédigé, un message clair, rien marqué « analysé ».
    await tester.tap(find.byKey(const Key('summarize_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('summary_text')), findsNothing);
    expect(find.text(Copy.aiNotConnectedForSummary), findsOneWidget);
    expect(repo.items.every((n) => !n.analyzed), isTrue);

    await tester.scrollUntilVisible(
      find.text('Réunion demain 10h'),
      300,
      scrollable: scroll,
    );
    expect(find.text('Réunion demain 10h'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('delete_notifications_button')),
      -300,
      scrollable: scroll,
    );
    await tester.tap(find.byKey(const Key('delete_notifications_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm_delete_notifications')));
    await tester.pumpAndSettle();
    expect(repo.items, isEmpty);
    expect(find.byKey(const Key('empty_notifications')), findsOneWidget);
  });

  testWidgets('notifications : avec un modèle, le résumé est affiché et les notifications marquées analysées', (
    tester,
  ) async {
    final repo = MemoryNotificationRepository([sampleNotification(id: 'a')]);
    await _open(
      tester,
      MemoryConversationRepository(),
      MemoryContentRepository(),
      notifications: repo,
      access: FakeNotificationAccess(granted: true),
      ai: const ReadyAiClient('Résumé de test'),
      height: 8000,
    );
    await _tab(tester, Copy.navNotifications);
    await tester.scrollUntilVisible(
      find.byKey(const Key('summarize_button')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('summarize_button')));
    await tester.pumpAndSettle();
    expect(find.text('Résumé de test'), findsOneWidget);
    expect(repo.items.single.analyzed, isTrue);
  });
}

Future<void> _tab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

Future<void> _open(
  WidgetTester tester,
  MemoryConversationRepository conversations,
  MemoryContentRepository content, {
  MemoryNotificationRepository? notifications,
  FakeNotificationAccess? access,
  RecordingReminderScheduler? reminders,
  AiClient ai = const UnavailableAiClient(),
  double height = 2400,
}) async {
  tester.view.physicalSize = Size(1080, height);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    AssistantApp(
      conversations: conversations,
      content: content,
      notifications: notifications,
      notificationAccess: access ?? FakeNotificationAccess(),
      reminders: reminders ?? RecordingReminderScheduler(),
      ai: ai,
      splashDuration: Duration.zero,
    ),
  );
  await tester.pumpAndSettle();
}
