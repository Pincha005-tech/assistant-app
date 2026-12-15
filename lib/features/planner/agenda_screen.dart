import 'package:flutter/material.dart';

import '../../core/agenda.dart';
import '../../core/copy.dart';
import '../../core/format_date.dart';
import '../../theme/nova_theme.dart';
import '../../ui/nova_card.dart';
import '../shell/nova_scope.dart';
import 'item_sheet.dart';

/// L'agenda affiche les événements ET les tâches datées, calculés à partir
/// des mêmes données que l'écran des tâches : aucune liste n'est dupliquée.
class AgendaScreen extends StatefulWidget {
  const AgendaScreen({super.key});

  @override
  State<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends State<AgendaScreen> {
  AgendaFilter _filter = AgendaFilter.today;

  @override
  Widget build(BuildContext context) {
    final store = NovaScope.of(context);
    final entries = agendaFor(
      events: store.events,
      tasks: store.tasks,
      filter: _filter,
      now: store.now,
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text(Copy.agendaTile),
        actions: [
          PopupMenuButton<String>(
            key: const Key('add_agenda_button'),
            tooltip: Copy.add,
            icon: const Icon(Icons.add),
            onSelected: (value) {
              if (value == 'event') {
                showEventSheet(context);
              } else {
                showTaskSheet(context);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                key: Key('add_event_button'),
                value: 'event',
                child: Text(Copy.addEvent),
              ),
              PopupMenuItem(
                key: Key('add_task_from_agenda'),
                value: 'task',
                child: Text(Copy.addTask),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (filter, label, key) in const [
                  (AgendaFilter.today, Copy.today, 'filter_today'),
                  (AgendaFilter.week, Copy.thisWeek, 'filter_week'),
                  (AgendaFilter.upcoming, Copy.upcoming, 'filter_upcoming'),
                  (AgendaFilter.history, Copy.history, 'filter_history'),
                ])
                  _FilterChip(
                    chipKey: Key(key),
                    label: label,
                    selected: _filter == filter,
                    onTap: () => setState(() => _filter = filter),
                  ),
              ],
            ),
          ),
          Expanded(
            child: entries.isEmpty
                ? const Center(child: Text(Copy.emptyAgenda))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: entries.length,
                    itemBuilder: (context, index) {
                      final entry = entries[index];
                      final showHeading =
                          index == 0 || entries[index - 1].day != entry.day;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (showHeading)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8, top: 8),
                              child: Text(
                                formatDayHeading(entry.start),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _EntryCard(entry: entry),
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.entry});

  final AgendaEntry entry;

  @override
  Widget build(BuildContext context) {
    final isTask = entry.kind == AgendaKind.task;
    final timeLabel = entry.hasTime
        ? (entry.end == null
              ? formatClock(entry.start)
              : '${formatClock(entry.start)} – ${formatClock(entry.end!)}')
        : (isTask ? Copy.allDay : '');
    return NovaCard(
      onTap: () {
        final task = entry.task;
        final event = entry.event;
        if (task != null) {
          showTaskSheet(context, existing: task);
        } else if (event != null) {
          showEventSheet(context, existing: event);
        }
      },
      child: Row(
        children: [
          if (isTask)
            Checkbox(
              value: entry.done,
              onChanged: (value) {
                NovaScope.read(
                  context,
                ).updateTask(entry.task!.copyWith(done: value ?? false));
              },
            )
          else
            const Padding(
              padding: EdgeInsets.all(12),
              child: Icon(Icons.schedule, color: NovaColors.blue),
            ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  [
                    if (timeLabel.isNotEmpty) timeLabel,
                    isTask ? Copy.taskKind : Copy.eventKind,
                  ].join(' · '),
                  style: const TextStyle(
                    color: NovaColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                Text(
                  entry.title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    decoration: entry.done ? TextDecoration.lineThrough : null,
                  ),
                ),
                if (entry.detail.isNotEmpty)
                  Text(
                    entry.detail,
                    style: const TextStyle(color: NovaColors.textFaint),
                  ),
              ],
            ),
          ),
          if (isTask && entry.task!.reminderMinutes != null)
            const Icon(
              Icons.notifications_active_outlined,
              size: 18,
              color: NovaColors.textFaint,
            ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.chipKey,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Key chipKey;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      key: chipKey,
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: NovaColors.primary,
      backgroundColor: NovaColors.card,
      labelStyle: TextStyle(color: selected ? Colors.white : NovaColors.textMuted),
      side: const BorderSide(color: NovaColors.cardBorder),
    );
  }
}
