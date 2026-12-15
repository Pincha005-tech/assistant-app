import 'package:sqflite/sqflite.dart';

import 'notification_records.dart';
import 'notification_repository.dart';
import 'records.dart';

/// Lit la table `captured_notifications`, alimentée par le service Android
/// natif (NovaNotificationListener) dans la même base SQLite.
class SqliteNotificationRepository implements NotificationRepository {
  SqliteNotificationRepository(this._db);

  final Database _db;

  @override
  Future<List<CapturedNotification>> list({DateTime? since}) async {
    final rows = await _db.query(
      'captured_notifications',
      where: since == null ? null : 'received_at >= ?',
      whereArgs: since == null ? null : [since.millisecondsSinceEpoch],
      orderBy: 'received_at DESC',
    );
    return rows.map(_fromRow).toList();
  }

  @override
  Future<void> markAnalyzed(Iterable<String> ids) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.transaction((txn) async {
      for (final id in ids) {
        await txn.update(
          'captured_notifications',
          {'analyzed_at': now},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    });
  }

  @override
  Future<void> deleteAll() => _db.delete('captured_notifications');
}

CapturedNotification _fromRow(Map<String, Object?> row) {
  final analyzed = row['analyzed_at'] as int?;
  final package = row['package']! as String;
  return CapturedNotification(
    id: row['id']! as String,
    package: package,
    source: NotificationSource.fromId((row['source'] as String?) ?? '') ??
        NotificationSource.fromPackage(package),
    appLabel: row['app_label']! as String,
    sender: row['sender']! as String,
    body: row['body']! as String,
    category: row['category']! as String,
    receivedAt: DateTime.fromMillisecondsSinceEpoch(row['received_at']! as int),
    analyzedAt: analyzed == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(analyzed),
  );
}
