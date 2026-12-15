import 'package:agostinho_app/data/local/models.dart';
import 'package:agostinho_app/data/local/notification_records.dart';
import 'package:agostinho_app/data/local/notification_repository.dart';
import 'package:agostinho_app/data/local/records.dart';
import 'package:agostinho_app/services/ai_client.dart';
import 'package:agostinho_app/services/notification_access.dart';
import 'package:agostinho_app/services/reminder_scheduler.dart';

class MemoryNotificationRepository implements NotificationRepository {
  MemoryNotificationRepository([List<CapturedNotification>? seed])
    : items = [...?seed];

  final List<CapturedNotification> items;

  @override
  Future<List<CapturedNotification>> list({DateTime? since}) async {
    final out = items
        .where((item) => since == null || !item.receivedAt.isBefore(since))
        .toList()
      ..sort((a, b) => b.receivedAt.compareTo(a.receivedAt));
    return out;
  }

  @override
  Future<void> markAnalyzed(Iterable<String> ids) async {
    for (var i = 0; i < items.length; i++) {
      if (ids.contains(items[i].id)) {
        final old = items[i];
        items[i] = CapturedNotification(
          id: old.id,
          package: old.package,
          source: old.source,
          appLabel: old.appLabel,
          sender: old.sender,
          body: old.body,
          category: old.category,
          receivedAt: old.receivedAt,
          analyzedAt: DateTime.now(),
        );
      }
    }
  }

  @override
  Future<void> deleteAll() async => items.clear();
}

CapturedNotification sampleNotification({
  String id = 'n1',
  String sender = 'Awa',
  String body = 'On se voit demain à 10h ?',
  DateTime? at,
}) {
  return CapturedNotification(
    id: id,
    package: 'com.whatsapp',
    source: NotificationSource.whatsapp,
    appLabel: 'WhatsApp',
    sender: sender,
    body: body,
    category: 'msg',
    receivedAt: at ?? DateTime.now(),
  );
}

class FakeNotificationAccess extends NotificationAccess {
  FakeNotificationAccess({this.granted = false});

  bool granted;
  int settingsOpened = 0;

  @override
  Future<bool> isGranted() async => granted;

  @override
  Future<void> openSettings() async => settingsOpened++;
}

class RecordingReminderScheduler extends ReminderScheduler {
  final synced = <TaskItem>[];
  final cancelled = <String>[];
  bool permission = true;

  @override
  Future<bool> ensurePermission() async => permission;

  @override
  Future<void> sync(TaskItem task) async => synced.add(task);

  @override
  Future<void> cancel(String taskId) async => cancelled.add(taskId);

  @override
  Future<void> syncAll(Iterable<TaskItem> tasks) async {}
}

class ReadyAiClient extends AiClient {
  const ReadyAiClient(this.answer);

  final String answer;

  @override
  bool get isReady => true;

  @override
  Future<String> reply(List<StoredMessage> history) async => answer;
}
