import 'records.dart';

/// Une notification Android collectée par Nova (voir NovaNotificationListener).
class CapturedNotification {
  const CapturedNotification({
    required this.id,
    required this.package,
    required this.source,
    required this.appLabel,
    required this.sender,
    required this.body,
    required this.category,
    required this.receivedAt,
    this.analyzedAt,
  });

  /// Clé technique anti-doublons, posée par le collecteur natif.
  final String id;
  final String package;
  final NotificationSource? source;
  final String appLabel;
  final String sender;
  final String body;
  final String category;
  final DateTime receivedAt;

  /// Posé uniquement lorsqu'un modèle a réellement analysé la notification.
  final DateTime? analyzedAt;

  bool get analyzed => analyzedAt != null;
}
