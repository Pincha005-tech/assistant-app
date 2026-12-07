import 'package:flutter/material.dart';

import '../../core/copy.dart';
import '../../core/format_date.dart';
import '../../theme/nova_theme.dart';
import '../../ui/nova_card.dart';
import '../shell/nova_scope.dart';

class SummaryScreen extends StatelessWidget {
  const SummaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = NovaScope.of(context);
    final now = DateTime.now();
    final today = dateOnly(now);
    final todayEvents = store.events.where((event) {
      return dateOnly(event.startsAt) == today;
    }).toList();
    final openTasks = store.tasks.where((task) => !task.done).toList();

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
                todayEvents: todayEvents.length,
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(Copy.agendaTile, style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (todayEvents.isEmpty)
            const Text(Copy.emptyAgenda)
          else
            for (final event in todayEvents)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: NovaCard(
                  child: Text(
                    '${formatClock(event.startsAt)} – ${event.title}',
                  ),
                ),
              ),
          const SizedBox(height: 16),
          const Text(Copy.tasksTile, style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (openTasks.isEmpty)
            const Text(Copy.emptyTasks)
          else
            for (final task in openTasks)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: NovaCard(child: Text(task.title)),
              ),
          const SizedBox(height: 16),
          const Text(
            Copy.navNotifications,
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const NovaCard(child: Text(Copy.noCommunicationSummary)),
        ],
      ),
    );
  }
}
