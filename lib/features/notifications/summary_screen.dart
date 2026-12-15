import 'package:flutter/material.dart';

import '../../core/agenda.dart';
import '../../core/copy.dart';
import '../../core/format_date.dart';
import '../../theme/nova_theme.dart';
import '../../ui/nova_card.dart';
import '../shell/nova_scope.dart';

/// Résumé du jour : tout est calculé à partir des mêmes données que l'agenda.
class SummaryScreen extends StatelessWidget {
  const SummaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = NovaScope.of(context);
    final now = store.now;
    final today = agendaFor(
      events: store.events,
      tasks: store.tasks,
      filter: AgendaFilter.today,
      now: now,
    );
    final openTasks = store.tasks.where((task) => !task.done).toList();
    final collected = store.capturedNotifications.length;

    return Scaffold(
      appBar: AppBar(title: const Text(Copy.navSummary)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text(
            formatLongDate(now),
            style: const TextStyle(color: NovaColors.textMuted),
          ),
          const SizedBox(height: 12),
          NovaCard(
            child: Text(
              dailySummaryText(
                openTasks: openTasks.length,
                todayEvents: store.todayEventCount(now),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(Copy.today, style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (today.isEmpty)
            const Text(Copy.emptyToday)
          else
            for (final entry in today)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: NovaCard(
                  child: Text(
                    entry.hasTime
                        ? '${formatClock(entry.start)} – ${entry.title}'
                        : entry.title,
                  ),
                ),
              ),
          const SizedBox(height: 16),
          const Text(
            Copy.navNotifications,
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          NovaCard(
            child: Text(
              collected == 0
                  ? Copy.noCommunicationSummary
                  : '$collected notification${collected > 1 ? 's' : ''} '
                        'collectée${collected > 1 ? 's' : ''}. '
                        'Ouvrez l\'onglet Notifications pour les consulter.',
            ),
          ),
        ],
      ),
    );
  }
}
