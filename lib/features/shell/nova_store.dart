import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/app_log.dart';
import '../../core/agenda.dart';
import '../../core/copy.dart';
import '../../core/format_date.dart';
import '../../core/notification_digest.dart';
import '../../data/local/content_repository.dart';
import '../../data/local/conversation_repository.dart';
import '../../data/local/models.dart';
import '../../data/local/notification_records.dart';
import '../../data/local/notification_repository.dart';
import '../../data/local/records.dart';
import '../../services/ai_client.dart';
import '../../services/notification_access.dart';
import '../../services/reminder_scheduler.dart';

class NovaStore extends ChangeNotifier {
  NovaStore({
    required ConversationRepository conversations,
    required ContentRepository content,
    NotificationRepository? notificationRepository,
    this.ai = const UnavailableAiClient(),
    this.reminders = const NoReminderScheduler(),
    this.notificationAccess = const UnsupportedNotificationAccess(),
  }) : _conversations = conversations,
       _content = content,
       _notifications = notificationRepository;

  final ConversationRepository _conversations;
  final ContentRepository _content;
  final NotificationRepository? _notifications;
  final AiClient ai;
  final ReminderScheduler reminders;
  final NotificationAccess notificationAccess;
  Timer? _midnight;

  bool loading = true;
  bool failed = false;
  List<ConversationSummary> conversations = const [];
  List<TaskItem> tasks = const [];
  List<CalendarEvent> events = const [];
  List<MemoryNote> memories = const [];
  UserPreferences preferences = UserPreferences.defaults;
  List<CapturedNotification> capturedNotifications = const [];
  bool notificationAccessGranted = false;

  /// Date courante utilisée par les vues « Aujourd'hui » / « Cette semaine ».
  /// Elle change toute seule à minuit (voir [_scheduleMidnight]).
  DateTime now = DateTime.now();

  /// Une notification est réellement collectée seulement si l'interrupteur de
  /// Nova ET l'accès Android sont activés.
  bool get collecting =>
      preferences.collectNotifications && notificationAccessGranted;

  int get openTaskCount => tasks.where((task) => !task.done).length;

  /// Tâches et événements d'aujourd'hui, depuis la même source que l'agenda.
  int get todayItemCount => agendaFor(
    events: events,
    tasks: tasks,
    filter: AgendaFilter.today,
    now: now,
  ).length;

  int todayEventCount(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    return events.where((event) {
      final day = DateTime(
        event.startsAt.year,
        event.startsAt.month,
        event.startsAt.day,
      );
      return day == today;
    }).length;
  }

  Future<void> load() async {
    loading = true;
    failed = false;
    notifyListeners();
    try {
      conversations = await _conversations.listConversations();
      tasks = await _content.listTasks();
      events = await _content.listEvents();
      memories = await _content.listMemories();
      preferences = await _content.loadPreferences();
      await refreshNotifications(notify: false);
      now = DateTime.now();
      _scheduleMidnight();
      unawaited(reminders.syncAll(tasks));
      logEvent('store_loaded');
    } catch (_) {
      failed = true;
      logEvent('database_open_failed');
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// Relance le calcul de « aujourd'hui » (retour dans l'app, minuit passé).
  void refreshClock() {
    final current = DateTime.now();
    if (dateOnly(current) != dateOnly(now)) {
      now = current;
      _scheduleMidnight();
      notifyListeners();
    } else {
      now = current;
    }
  }

  void _scheduleMidnight() {
    _midnight?.cancel();
    final current = DateTime.now();
    final next = addDays(dateOnly(current), 1);
    _midnight = Timer(next.difference(current) + const Duration(seconds: 1), () {
      refreshClock();
      _scheduleMidnight();
    });
  }

  @override
  void dispose() {
    _midnight?.cancel();
    super.dispose();
  }

  Future<ConversationSummary> startConversation() async {
    final conversation = await _conversations.createConversation();
    conversations = await _conversations.listConversations();
    logEvent('conversation_created');
    notifyListeners();
    return conversation;
  }

  Future<void> deleteConversation(String id) async {
    await _conversations.deleteConversation(id);
    conversations = await _conversations.listConversations();
    logEvent('conversation_deleted');
    notifyListeners();
  }

  Future<List<StoredMessage>> messagesFor(String conversationId) {
    return _conversations.listMessages(conversationId);
  }

  Future<StoredMessage> sendUserMessage(
    String conversationId,
    String body,
  ) async {
    final message = await _conversations.addUserMessage(conversationId, body);
    conversations = await _conversations.listConversations();
    logEvent('message_stored');
    notifyListeners();
    return message;
  }

  Future<StoredMessage?> ensureUnavailableNotice(String conversationId) async {
    if (ai.isReady) {
      return null;
    }
    final messages = await _conversations.listMessages(conversationId);
    final alreadySaid = messages.any((message) => message.role == MessageRole.status);
    if (alreadySaid) {
      return null;
    }
    final notice = await _conversations.addNotice(
      conversationId: conversationId,
      body: Copy.aiUnavailable,
      role: MessageRole.status,
    );
    logEvent('ai_unavailable');
    notifyListeners();
    return notice;
  }

  Future<StoredMessage> addAssistantReply(
    String conversationId,
    String body,
  ) async {
    final reply = await _conversations.addNotice(
      conversationId: conversationId,
      body: body,
      role: MessageRole.assistant,
    );
    notifyListeners();
    return reply;
  }

  Future<TaskItem> addTask({
    required String title,
    DateTime? dueAt,
    String description = '',
    bool hasTime = false,
    int? durationMinutes,
    int? reminderMinutes,
  }) async {
    final task = await _content.addTask(
      title: title,
      dueAt: dueAt,
      description: description,
      hasTime: hasTime,
      durationMinutes: durationMinutes,
      reminderMinutes: reminderMinutes,
    );
    tasks = await _content.listTasks();
    await _syncReminder(task);
    logEvent('task_saved');
    notifyListeners();
    return task;
  }

  Future<void> updateTask(TaskItem task) async {
    await _content.updateTask(task);
    tasks = await _content.listTasks();
    await _syncReminder(task);
    logEvent('task_saved');
    notifyListeners();
  }

  Future<void> deleteTask(String id) async {
    await _content.deleteTask(id);
    tasks = await _content.listTasks();
    await _cancelReminder(id);
    logEvent('task_deleted');
    notifyListeners();
  }

  // Un rappel qui échoue ne doit jamais empêcher l'enregistrement de la tâche.
  Future<void> _syncReminder(TaskItem task) async {
    try {
      await reminders.sync(task);
    } catch (_) {
      logEvent('reminder_init_failed');
    }
  }

  Future<void> _cancelReminder(String id) async {
    try {
      await reminders.cancel(id);
    } catch (_) {
      logEvent('reminder_init_failed');
    }
  }

  Future<void> addEvent({
    required String title,
    required String detail,
    required DateTime startsAt,
    required DateTime endsAt,
  }) async {
    await _content.addEvent(
      title: title,
      detail: detail,
      startsAt: startsAt,
      endsAt: endsAt,
    );
    events = await _content.listEvents();
    logEvent('event_saved');
    notifyListeners();
  }

  Future<void> updateEvent(CalendarEvent event) async {
    await _content.updateEvent(event);
    events = await _content.listEvents();
    logEvent('event_saved');
    notifyListeners();
  }

  Future<void> deleteEvent(String id) async {
    await _content.deleteEvent(id);
    events = await _content.listEvents();
    logEvent('event_deleted');
    notifyListeners();
  }

  Future<void> addMemory({
    required String title,
    required String body,
    required String category,
  }) async {
    await _content.addMemory(title: title, body: body, category: category);
    memories = await _content.listMemories();
    logEvent('memory_saved');
    notifyListeners();
  }

  Future<void> deleteMemory(String id) async {
    await _content.deleteMemory(id);
    memories = await _content.listMemories();
    logEvent('memory_deleted');
    notifyListeners();
  }

  Future<void> savePreferences(UserPreferences next) async {
    await _content.savePreferences(next);
    preferences = await _content.loadPreferences();
    logEvent('preferences_saved');
    notifyListeners();
  }

  Future<void> setAutoSummary(bool enabled) {
    return savePreferences(preferences.copyWith(autoSummaryRequested: enabled));
  }

  Future<void> setCollectNotifications(bool enabled) {
    return savePreferences(preferences.copyWith(collectNotifications: enabled));
  }

  Future<void> setSourceEnabled(NotificationSource source, bool enabled) {
    final next = {...preferences.enabledSources};
    enabled ? next.add(source) : next.remove(source);
    return savePreferences(preferences.copyWith(enabledSources: next));
  }

  Future<void> setProfileName(String name) {
    return savePreferences(preferences.copyWith(profileName: name));
  }

  /// Relit l'état de l'accès Android et les notifications déjà collectées.
  Future<void> refreshNotifications({bool notify = true}) async {
    try {
      notificationAccessGranted = await notificationAccess.isGranted();
      capturedNotifications = await _notifications?.list() ?? const [];
    } catch (_) {
      capturedNotifications = const [];
    }
    if (notify) {
      notifyListeners();
    }
  }

  Future<void> openNotificationAccessSettings() {
    return notificationAccess.openSettings();
  }

  Future<void> deleteCollectedNotifications() async {
    await _notifications?.deleteAll();
    capturedNotifications = const [];
    logEvent('notifications_deleted');
    notifyListeners();
  }

  List<CapturedNotification> notificationsIn(DigestRange range) {
    final since = range.since(DateTime.now());
    return capturedNotifications
        .where((item) => since == null || !item.receivedAt.isBefore(since))
        .toList();
  }

  /// Résumé à la demande. Sans modèle connecté, rien n'est généré :
  /// l'appelant affiche alors seulement les faits (décompte, liste).
  /// Les notifications ne sont marquées « analysées » que si le modèle a répondu.
  Future<String?> summarizeNotifications(DigestRange range) async {
    final items = notificationsIn(range);
    if (items.isEmpty || !ai.isReady) {
      return null;
    }
    final reply = await ai.reply([
      digestMessage(buildDigestPrompt(items, range)),
    ]);
    await _notifications?.markAnalyzed(items.map((item) => item.id));
    await refreshNotifications(notify: false);
    logEvent('notifications_summary');
    notifyListeners();
    return reply;
  }

  Future<void> deletePersonalData() async {
    for (final task in tasks) {
      await _cancelReminder(task.id);
    }
    await _conversations.deleteAll();
    await _content.deletePersonalContent();
    conversations = await _conversations.listConversations();
    tasks = await _content.listTasks();
    events = await _content.listEvents();
    memories = await _content.listMemories();
    capturedNotifications = const [];
    logEvent('personal_data_deleted');
    notifyListeners();
  }
}
