import 'package:flutter/material.dart';

import '../../core/copy.dart';
import '../../core/format_date.dart';
import '../../core/notification_digest.dart';
import '../../data/local/notification_records.dart';
import '../../data/local/records.dart';
import '../../theme/nova_theme.dart';
import '../../ui/confirm_dialog.dart';
import '../../ui/nova_card.dart';
import '../shell/nova_scope.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  var _range = DigestRange.today;
  var _summarizing = false;
  String? _summary;
  String? _summaryNote;

  Future<void> _summarize() async {
    final store = NovaScope.read(context);
    setState(() {
      _summarizing = true;
      _summary = null;
      _summaryNote = null;
    });
    String? reply;
    String? note;
    try {
      reply = await store.summarizeNotifications(_range);
      if (reply == null) {
        note = store.notificationsIn(_range).isEmpty
            ? Copy.nothingToSummarize
            : Copy.aiNotConnectedForSummary;
      }
    } catch (_) {
      note = Copy.summaryFailed;
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _summarizing = false;
      _summary = reply;
      _summaryNote = note;
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = NovaScope.of(context);
    final preferences = store.preferences;
    final granted = store.notificationAccessGranted;
    final inRange = store.notificationsIn(_range);
    final counts = countByApp(inRange);
    return Scaffold(
      appBar: AppBar(
        title: const Text(Copy.navNotifications),
        actions: [
          IconButton(
            key: const Key('refresh_notifications'),
            tooltip: Copy.refresh,
            onPressed: store.refreshNotifications,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: store.refreshNotifications,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            NovaCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        granted ? Icons.check_circle : Icons.info_outline,
                        color: granted ? NovaColors.success : NovaColors.textMuted,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          granted ? Copy.accessGranted : Copy.accessMissing,
                          key: const Key('access_status'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    Copy.accessExplanation,
                    style: TextStyle(color: NovaColors.textMuted),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    key: const Key('open_access_settings'),
                    onPressed: store.openNotificationAccessSettings,
                    child: const Text(Copy.openAndroidSettings),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            NovaCard(
              child: SwitchListTile(
                key: const Key('collect_switch'),
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(
                  Icons.notifications_active_outlined,
                  color: NovaColors.blue,
                ),
                title: const Text(Copy.collectTitle),
                subtitle: Text(
                  preferences.collectNotifications && !granted
                      ? Copy.collectWaitingAccess
                      : Copy.collectDetail,
                ),
                value: preferences.collectNotifications,
                onChanged: store.setCollectNotifications,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              Copy.authorizedSources,
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            for (final source in NotificationSource.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: NovaCard(
                  child: SwitchListTile(
                    key: Key('source_${source.id}'),
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(_sourceIcon(source), color: NovaColors.blue),
                    title: Text(_sourceName(source)),
                    subtitle: Text(
                      _sourceStatus(
                        enabled: preferences.enabledSources.contains(source),
                        collecting: store.collecting,
                      ),
                    ),
                    value: preferences.enabledSources.contains(source),
                    onChanged: (value) => store.setSourceEnabled(source, value),
                  ),
                ),
              ),
            const SizedBox(height: 10),
            NovaCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    Copy.summaryTitle,
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final range in DigestRange.values)
                        ChoiceChip(
                          key: Key('range_${range.name}'),
                          label: Text(range.label),
                          selected: _range == range,
                          onSelected: (_) => setState(() {
                            _range = range;
                            _summary = null;
                            _summaryNote = null;
                          }),
                          selectedColor: NovaColors.primary,
                          backgroundColor: NovaColors.card,
                          labelStyle: TextStyle(
                            color: _range == range
                                ? Colors.white
                                : NovaColors.textMuted,
                          ),
                          side: const BorderSide(color: NovaColors.cardBorder),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (counts.isNotEmpty)
                    Text(
                      '${inRange.length} notification${inRange.length > 1 ? 's' : ''} : '
                      '${counts.entries.map((e) => '${e.key} ${e.value}').join(', ')}',
                      style: const TextStyle(color: NovaColors.textMuted),
                    ),
                  const SizedBox(height: 8),
                  FilledButton(
                    key: const Key('summarize_button'),
                    onPressed: _summarizing ? null : _summarize,
                    child: Text(_summarizing ? Copy.summarizing : Copy.summarize),
                  ),
                  if (_summary != null) ...[
                    const SizedBox(height: 12),
                    Text(_summary!, key: const Key('summary_text')),
                  ],
                  if (_summaryNote != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _summaryNote!,
                      key: const Key('summary_note'),
                      style: const TextStyle(color: NovaColors.textMuted),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    Copy.collectedTitle,
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                if (store.capturedNotifications.isNotEmpty)
                  TextButton(
                    key: const Key('delete_notifications_button'),
                    onPressed: () async {
                      final confirmed = await confirmAction(
                        context,
                        title: Copy.deleteNotificationsTitle,
                        body: Copy.deleteNotificationsBody,
                        confirmLabel: Copy.delete,
                        confirmKey: const Key('confirm_delete_notifications'),
                      );
                      if (confirmed && context.mounted) {
                        await NovaScope.read(context).deleteCollectedNotifications();
                      }
                    },
                    child: const Text(Copy.deleteAll),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (store.capturedNotifications.isEmpty)
              const NovaCard(
                child: Text(
                  Copy.emptyNotifications,
                  key: Key('empty_notifications'),
                ),
              )
            else
              for (final item in store.capturedNotifications.take(100))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _NotificationTile(item: item),
                ),
            const SizedBox(height: 16),
            const NovaCard(
              child: Row(
                children: [
                  Icon(Icons.shield_outlined, color: NovaColors.blue),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          Copy.securityTitle,
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        SizedBox(height: 4),
                        Text(
                          Copy.securityBody,
                          style: TextStyle(color: NovaColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item});

  final CapturedNotification item;

  @override
  Widget build(BuildContext context) {
    return NovaCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${item.appLabel} · ${formatShortDate(item.receivedAt)}',
                  style: const TextStyle(
                    color: NovaColors.textFaint,
                    fontSize: 12,
                  ),
                ),
              ),
              Text(
                item.analyzed ? Copy.analyzed : Copy.notAnalyzed,
                style: TextStyle(
                  fontSize: 12,
                  color: item.analyzed ? NovaColors.success : NovaColors.textFaint,
                ),
              ),
            ],
          ),
          if (item.sender.isNotEmpty)
            Text(item.sender, style: const TextStyle(fontWeight: FontWeight.w700)),
          if (item.body.isNotEmpty)
            Text(item.body, maxLines: 3, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

String _sourceName(NotificationSource source) {
  return switch (source) {
    NotificationSource.whatsapp => Copy.whatsapp,
    NotificationSource.gmail => Copy.gmail,
    NotificationSource.sms => Copy.sms,
  };
}

IconData _sourceIcon(NotificationSource source) {
  return switch (source) {
    NotificationSource.whatsapp => Icons.chat_outlined,
    NotificationSource.gmail => Icons.mail_outline,
    NotificationSource.sms => Icons.sms_outlined,
  };
}

String _sourceStatus({required bool enabled, required bool collecting}) {
  if (!enabled) {
    return Copy.sourceOff;
  }
  return collecting ? Copy.sourceCollecting : Copy.sourceWaiting;
}
