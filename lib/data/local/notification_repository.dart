import 'notification_records.dart';

abstract class NotificationRepository {
  /// Notifications reçues depuis [since] (toutes si nul), les plus récentes d'abord.
  Future<List<CapturedNotification>> list({DateTime? since});

  Future<void> markAnalyzed(Iterable<String> ids);

  Future<void> deleteAll();
}
