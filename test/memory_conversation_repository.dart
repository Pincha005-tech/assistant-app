import 'package:agostinho_app/core/copy.dart';
import 'package:agostinho_app/data/local/conversation_repository.dart';
import 'package:agostinho_app/data/local/models.dart';

class MemoryConversationRepository implements ConversationRepository {
  var onboardingDone = false;
  final List<ConversationSummary> _conversations = [];
  final Map<String, List<StoredMessage>> _messages = {};

  @override
  Future<bool> isOnboardingDone() async => onboardingDone;

  @override
  Future<void> setOnboardingDone() async {
    onboardingDone = true;
  }

  @override
  Future<List<ConversationSummary>> listConversations() async {
    final copy = [..._conversations];
    copy.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return copy;
  }

  @override
  Future<ConversationSummary> createConversation() async {
    final summary = ConversationSummary(
      id: newId(),
      title: Copy.defaultConversationTitle,
      updatedAt: DateTime.now(),
    );
    _conversations.add(summary);
    _messages[summary.id] = [];
    return summary;
  }

  @override
  Future<void> deleteConversation(String id) async {
    _conversations.removeWhere((conversation) => conversation.id == id);
    _messages.remove(id);
  }

  @override
  Future<void> deleteAll() async {
    _conversations.clear();
    _messages.clear();
  }

  @override
  Future<List<StoredMessage>> listMessages(String conversationId) async {
    return [...?_messages[conversationId]];
  }

  @override
  Future<StoredMessage> addUserMessage(
    String conversationId,
    String body,
  ) {
    return _add(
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
    return _add(
      conversationId: conversationId,
      body: body,
      role: role,
      updateTitle: false,
    );
  }

  Future<StoredMessage> _add({
    required String conversationId,
    required String body,
    required MessageRole role,
    required bool updateTitle,
  }) async {
    final trimmed = body.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(body, 'body', 'empty message');
    }
    final existing = _messages[conversationId];
    final index = _conversations.indexWhere(
      (conversation) => conversation.id == conversationId,
    );
    if (existing == null || index == -1) {
      throw StateError('missing conversation');
    }
    final now = DateTime.now();
    final message = StoredMessage(
      id: newId(),
      conversationId: conversationId,
      body: trimmed,
      createdAt: now,
      role: role,
    );
    final current = _conversations[index];
    final userCount = existing.where((item) => item.role == MessageRole.user).length;
    final nextTitle = updateTitle
        ? titleAfterFirstMessage(
            currentTitle: current.title,
            trimmedBody: trimmed,
            isFirstMessage: userCount == 0,
          )
        : null;
    existing.add(message);
    _conversations[index] = ConversationSummary(
      id: current.id,
      title: nextTitle ?? current.title,
      updatedAt: now,
    );
    return message;
  }
}
