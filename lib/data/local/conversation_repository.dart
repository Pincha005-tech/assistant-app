import 'models.dart';

abstract class ConversationRepository {
  Future<bool> isOnboardingDone();

  Future<void> setOnboardingDone();

  Future<List<ConversationSummary>> listConversations();

  Future<ConversationSummary> createConversation();

  Future<void> deleteConversation(String id);

  Future<void> deleteAll();

  Future<List<StoredMessage>> listMessages(String conversationId);

  Future<StoredMessage> addUserMessage(String conversationId, String body);

  Future<StoredMessage> addNotice({
    required String conversationId,
    required String body,
    required MessageRole role,
  });
}
