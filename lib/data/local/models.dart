import '../../core/copy.dart';

enum MessageRole { user, status, assistant }

MessageRole messageRoleFromStorage(String value) {
  return switch (value) {
    'status' => MessageRole.status,
    'assistant' => MessageRole.assistant,
    _ => MessageRole.user,
  };
}

class ConversationSummary {
  const ConversationSummary({
    required this.id,
    required this.title,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final DateTime updatedAt;
}

class StoredMessage {
  const StoredMessage({
    required this.id,
    required this.conversationId,
    required this.body,
    required this.createdAt,
    required this.role,
  });

  final String id;
  final String conversationId;
  final String body;
  final DateTime createdAt;
  final MessageRole role;
}

int _sequence = 0;

String newId() {
  _sequence += 1;
  return '${DateTime.now().microsecondsSinceEpoch}-$_sequence';
}

String titleFromBody(String body) {
  final line = body.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (line.length <= 48) {
    return line;
  }
  return '${line.substring(0, 48).trimRight()}…';
}

/// Retourne le nouveau titre seulement lorsqu'il doit changer.
String? titleAfterFirstMessage({
  required String currentTitle,
  required String trimmedBody,
  required bool isFirstMessage,
}) {
  if (!isFirstMessage || currentTitle != Copy.defaultConversationTitle) {
    return null;
  }
  return titleFromBody(trimmedBody);
}
