import 'package:flutter/material.dart';

import '../../core/copy.dart';
import '../../core/format_date.dart';
import '../../data/local/records.dart';
import '../../theme/nova_theme.dart';
import '../../ui/nova_card.dart';
import '../shell/nova_scope.dart';
import 'item_sheet.dart';

enum AgendaFilter { today, week, upcoming }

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
    final now = DateTime.now();
    final events = store.events.where((event) => _matches(event, now)).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text(Copy.agendaTile),
        actions: [
          IconButton(
            key: const Key('add_event_button'),
            tooltip: Copy.addEvent,
            onPressed: () => showEventSheet(context),
            icon: const Icon(Icons.add),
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
                _FilterChip(
                  label: Copy.today,
                  selected: _filter == AgendaFilter.today,
                  onTap: () => setState(() => _filter = AgendaFilter.today),
                ),
                _FilterChip(
                  label: Copy.thisWeek,
                  selected: _filter == AgendaFilter.week,
                  onTap: () => setState(() => _filter = AgendaFilter.week),
                ),
                _FilterChip(
                  label: Copy.upcoming,
                  selected: _filter == AgendaFilter.upcoming,
                  onTap: () => setState(() => _filter = AgendaFilter.upcoming),
                ),
              ],
            ),
          ),
          Expanded(
            child: events.isEmpty
                ? const Center(child: Text(Copy.emptyAgenda))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: events.length,
                    itemBuilder: (context, index) {
                      final event = events[index];
                      final showHeading =
                          index == 0 ||
                          dateOnly(events[index - 1].startsAt) !=
                              dateOnly(event.startsAt);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (showHeading) ...[
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8, top: 8),
                              child: Text(
                                formatDayHeading(event.startsAt),
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: NovaCard(
                              onTap: () => showEventSheet(context, existing: event),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.schedule,
                                    color: NovaColors.blue,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${formatClock(event.startsAt)} – ${formatClock(event.endsAt)}',
                                          style: const TextStyle(
                                            color: NovaColors.textMuted,
                                            fontSize: 12,
                                          ),
                                        ),
                                        Text(
                                          event.title,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        if (event.detail.isNotEmpty)
                                          Text(
                                            event.detail,
                                            style: const TextStyle(
                                              color: NovaColors.textFaint,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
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

  bool _matches(CalendarEvent event, DateTime now) {
    final start = dateOnly(event.startsAt);
    final today = dateOnly(now);
    return switch (_filter) {
      AgendaFilter.today => start == today,
      AgendaFilter.week =>
        !start.isBefore(startOfWeek(now)) &&
            start.isBefore(startOfWeek(now).add(const Duration(days: 7))),
      AgendaFilter.upcoming => start.isAfter(today),
    };
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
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
