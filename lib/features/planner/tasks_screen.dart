import 'package:flutter/material.dart';

import '../../core/copy.dart';
import '../../core/format_date.dart';
import '../../theme/nova_theme.dart';
import '../../ui/nova_card.dart';
import '../shell/nova_scope.dart';
import 'item_sheet.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  var _showDone = false;

  @override
  Widget build(BuildContext context) {
    final store = NovaScope.of(context);
    final visible = store.tasks.where((task) => task.done == _showDone).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text(Copy.tasksTile),
        actions: [
          IconButton(
            key: const Key('add_task_button'),
            tooltip: Copy.addTask,
            onPressed: () => showTaskSheet(context),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                _TaskTab(
                  tabKey: const Key('tasks_open_tab'),
                  label: Copy.todo,
                  selected: !_showDone,
                  onTap: () => setState(() => _showDone = false),
                ),
                const SizedBox(width: 8),
                _TaskTab(
                  tabKey: const Key('tasks_done_tab'),
                  label: Copy.done,
                  selected: _showDone,
                  onTap: () => setState(() => _showDone = true),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                if (visible.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 16),
                    child: Text(Copy.emptyTasks),
                  ),
                for (final task in visible)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: NovaCard(
                      onTap: () => showTaskSheet(context, existing: task),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Row(
                        children: [
                          Checkbox(
                            value: task.done,
                            onChanged: (value) {
                              NovaScope.read(context).updateTask(
                                task.copyWith(done: value ?? false),
                              );
                            },
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  task.title,
                                  style: TextStyle(
                                    decoration: task.done
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                                if (task.description.isNotEmpty)
                                  Text(
                                    task.description,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: NovaColors.textFaint,
                                      fontSize: 12,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: NovaColors.primarySoft,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              formatTaskDue(task, store.now),
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ),
                    ),
                  ),
                const NovaCard(
                  child: Row(
                    children: [
                      Icon(Icons.track_changes, color: NovaColors.primary),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              Copy.memoryFocus,
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            SizedBox(height: 4),
                            Text(
                              Copy.memoryFocusDetail,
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
        ],
      ),
    );
  }
}

class _TaskTab extends StatelessWidget {
  const _TaskTab({
    required this.tabKey,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Key tabKey;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      key: tabKey,
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: NovaColors.primary,
      backgroundColor: NovaColors.card,
      labelStyle: TextStyle(color: selected ? Colors.white : NovaColors.textMuted),
      side: const BorderSide(color: NovaColors.cardBorder),
    );
  }
}
