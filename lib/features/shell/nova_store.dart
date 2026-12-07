import 'package:flutter/foundation.dart';

import '../../core/app_log.dart';
import '../../core/copy.dart';
import '../../data/local/content_repository.dart';
import '../../data/local/conversation_repository.dart';
import '../../data/local/models.dart';
import '../../data/local/records.dart';
import '../../services/ai_client.dart';

class NovaStore extends ChangeNotifier {
  NovaStore({
    required ConversationRepository conversations,
    required ContentRepository content,
    this.ai = const UnavailableAiClient(),
  }) : _conversations = conversations,
       _content = content;

  final ConversationRepository _conversations;
  final ContentRepository _content;
  final AiClient ai;

  bool loading = true;
  bool failed = false;
  List<ConversationSummary> conversations = const [];
  List<TaskItem> tasks = const [];
  List<CalendarEvent> events = const [];
  List<MemoryNote> memories = const [];
  UserPreferences preferences = UserPreferences.defaults;

  int get openTaskCount => tasks.where((task) => !task.done).length;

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
      logEvent('store_loaded');
    } catch (_) {
      failed = true;
      logEvent('database_open_failed');
    } finally {
      loading = false;
      notifyListeners();
    }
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

  Future<void> addTask({required String title, DateTime? dueAt}) async {
    await _content.addTask(title: title, dueAt: dueAt);
    tasks = await _content.listTasks();
    logEvent('task_saved');
    notifyListeners();
  }

  Future<void> updateTask(TaskItem task) async {
    await _content.updateTask(task);
    tasks = await _content.listTasks();
    logEvent('task_saved');
    notifyListeners();
  }

  Future<void> deleteTask(String id) async {
    await _content.deleteTask(id);
    tasks = await _content.listTasks();
    logEvent('task_deleted');
    notifyListeners();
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

  Future<void> setWhatsappEnabled(bool enabled) {
    return savePreferences(
      preferences.copyWith(
        whatsapp: sourceAfterToggle(
          enabled: enabled,
          current: preferences.whatsapp,
        ),
      ),
    );
  }

  Future<void> setGmailEnabled(bool enabled) {
    return savePreferences(
      preferences.copyWith(
        gmail: sourceAfterToggle(enabled: enabled, current: preferences.gmail),
      ),
    );
  }

  Future<void> setProfileName(String name) {
    return savePreferences(preferences.copyWith(profileName: name));
  }

  Future<void> deletePersonalData() async {
    await _conversations.deleteAll();
    await _content.deletePersonalContent();
    conversations = await _conversations.listConversations();
    tasks = await _content.listTasks();
    events = await _content.listEvents();
    memories = await _content.listMemories();
    logEvent('personal_data_deleted');
    notifyListeners();
  }
}
