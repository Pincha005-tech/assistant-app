import '../data/local/models.dart';
import '../data/local/notification_records.dart';
import 'format_date.dart';

/// Période demandée pour un résumé de notifications.
enum DigestRange {
  today('Aujourd\'hui'),
  last24h('24 dernières heures'),
  last7days('7 derniers jours'),
  all('Tout');

  const DigestRange(this.label);

  final String label;

  DateTime? since(DateTime now) {
    return switch (this) {
      DigestRange.today => dateOnly(now),
      DigestRange.last24h => now.subtract(const Duration(hours: 24)),
      DigestRange.last7days => addDays(dateOnly(now), -6),
      DigestRange.all => null,
    };
  }
}

/// Texte envoyé au modèle, uniquement quand l'utilisateur demande un résumé.
/// Il ne contient que les notifications de la période choisie.
String buildDigestPrompt(List<CapturedNotification> items, DigestRange range) {
  final buffer = StringBuffer()
    ..writeln(
      'Résume ces notifications reçues (${range.label.toLowerCase()}). '
      'Présente les informations importantes, puis liste les tâches ou '
      'rendez-vous mentionnés. N\'invente rien : base-toi uniquement sur '
      'ce texte.',
    );
  for (final item in items.reversed) {
    buffer.writeln(
      '- [${formatShortDate(item.receivedAt)}] ${item.appLabel} · '
      '${item.sender}: ${item.body}',
    );
  }
  return buffer.toString();
}

/// Message utilisateur factice pour l'AiClient (qui travaille sur un historique).
StoredMessage digestMessage(String prompt) {
  return StoredMessage(
    id: 'digest',
    conversationId: 'digest',
    body: prompt,
    createdAt: DateTime.now(),
    role: MessageRole.user,
  );
}

/// Compte par source : un décompte factuel, jamais un faux résumé rédigé.
Map<String, int> countByApp(List<CapturedNotification> items) {
  final counts = <String, int>{};
  for (final item in items) {
    counts.update(item.appLabel, (value) => value + 1, ifAbsent: () => 1);
  }
  return counts;
}
