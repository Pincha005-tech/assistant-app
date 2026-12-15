import 'package:flutter/foundation.dart';

/// Journal technique limité à des noms d'événements fixes.
/// Aucun texte de message, titre ou jeton ne peut passer par ici :
/// une valeur inconnue est ignorée.
const allowedLogEvents = <String>{
  'store_loaded',
  'onboarding_completed',
  'conversation_created',
  'conversation_deleted',
  'message_stored',
  'database_open_failed',
  'task_saved',
  'task_deleted',
  'event_saved',
  'event_deleted',
  'memory_saved',
  'memory_deleted',
  'preferences_saved',
  'personal_data_deleted',
  'reminder_init_failed',
  'reminder_scheduled',
  'notifications_deleted',
  'notifications_summary',
  'ai_unavailable',
};

void logEvent(String name, {void Function(String line)? sink}) {
  if (!allowedLogEvents.contains(name)) {
    return;
  }
  (sink ?? debugPrint)('event=$name');
}
