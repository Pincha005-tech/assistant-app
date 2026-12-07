import 'package:flutter/material.dart';

import '../../core/copy.dart';
import '../../core/format_date.dart';
import '../../data/local/records.dart';
import '../../theme/nova_theme.dart';
import '../../ui/confirm_dialog.dart';
import '../shell/nova_scope.dart';

Future<void> showTaskSheet(BuildContext context, {TaskItem? existing}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: NovaColors.card,
    builder: (context) => _TaskForm(existing: existing),
  );
}

Future<void> showEventSheet(BuildContext context, {CalendarEvent? existing}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: NovaColors.card,
    builder: (context) => _EventForm(existing: existing),
  );
}

Future<void> showMemorySheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: NovaColors.card,
    builder: (context) => const _MemoryForm(),
  );
}

class _TaskForm extends StatefulWidget {
  const _TaskForm({this.existing});

  final TaskItem? existing;

  @override
  State<_TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends State<_TaskForm> {
  late final TextEditingController _title;
  DateTime? _due;
  var _clearDue = false;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.existing?.title ?? '');
    _due = widget.existing?.dueAt;
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final store = NovaScope.read(context);
    final title = _title.text;
    final due = _due;
    final existing = widget.existing;
    Navigator.pop(context);
    try {
      if (existing == null) {
        await store.addTask(title: title, dueAt: due);
      } else {
        await store.updateTask(
          existing.copyWith(title: title, dueAt: due, clearDueAt: due == null),
        );
      }
    } catch (_) {
      if (mounted) {
        _showFailure(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    return _SheetFrame(
      title: existing == null ? Copy.addTask : Copy.tasksTile,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('task_title_field'),
            controller: _title,
            decoration: const InputDecoration(labelText: Copy.titleLabel),
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(Copy.dueLabel),
            subtitle: Text(
              _clearDue ? Copy.noDue : formatDueLabel(_due, DateTime.now()),
            ),
            trailing: IconButton(
              tooltip: Copy.dueLabel,
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _due ?? DateTime.now(),
                  firstDate: DateTime.now().subtract(const Duration(days: 365)),
                  lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
                );
                if (picked != null) {
                  setState(() {
                    _due = picked;
                    _clearDue = false;
                  });
                }
              },
              icon: const Icon(Icons.event_outlined),
            ),
          ),
          if (_due != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => setState(() {
                  _due = null;
                  _clearDue = true;
                }),
                child: const Text(Copy.noDue),
              ),
            ),
          const SizedBox(height: 8),
          _SaveButton(buttonKey: const Key('save_task_button'), onPressed: _save),
          if (existing != null)
            TextButton(
              onPressed: () async {
                final confirmed = await confirmAction(
                  context,
                  title: Copy.deleteTitle,
                  body: Copy.deleteDataBody,
                  confirmLabel: Copy.delete,
                  confirmKey: const Key('confirm_delete_button'),
                );
                if (!confirmed || !mounted) {
                  return;
                }
                await NovaScope.read(context).deleteTask(existing.id);
                if (mounted) {
                  Navigator.pop(context);
                }
              },
              child: const Text(Copy.delete),
            ),
        ],
      ),
    );
  }
}

class _EventForm extends StatefulWidget {
  const _EventForm({this.existing});

  final CalendarEvent? existing;

  @override
  State<_EventForm> createState() => _EventFormState();
}

class _EventFormState extends State<_EventForm> {
  late final TextEditingController _title;
  late final TextEditingController _detail;
  late DateTime _day;
  late TimeOfDay _start;
  late TimeOfDay _end;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _title = TextEditingController(text: existing?.title ?? '');
    _detail = TextEditingController(text: existing?.detail ?? '');
    _day = dateOnly(existing?.startsAt ?? DateTime.now());
    _start = TimeOfDay.fromDateTime(existing?.startsAt ?? DateTime.now());
    _end = TimeOfDay.fromDateTime(
      existing?.endsAt ?? DateTime.now().add(const Duration(hours: 1)),
    );
  }

  @override
  void dispose() {
    _title.dispose();
    _detail.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final store = NovaScope.read(context);
    final title = _title.text;
    final detail = _detail.text;
    final startsAt = DateTime(
      _day.year,
      _day.month,
      _day.day,
      _start.hour,
      _start.minute,
    );
    final endsAt = DateTime(
      _day.year,
      _day.month,
      _day.day,
      _end.hour,
      _end.minute,
    );
    final existing = widget.existing;
    Navigator.pop(context);
    try {
      if (existing == null) {
        await store.addEvent(
          title: title,
          detail: detail,
          startsAt: startsAt,
          endsAt: endsAt,
        );
      } else {
        await store.updateEvent(
          existing.copyWith(
            title: title,
            detail: detail,
            startsAt: startsAt,
            endsAt: endsAt,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        _showFailure(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    return _SheetFrame(
      title: existing == null ? Copy.addEvent : Copy.agendaTile,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('event_title_field'),
            controller: _title,
            decoration: const InputDecoration(labelText: Copy.titleLabel),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _detail,
            decoration: const InputDecoration(
              labelText: Copy.detailLabel,
              hintText: Copy.detailHint,
            ),
          ),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(formatDayHeading(_day)),
            trailing: const Icon(Icons.calendar_today_outlined),
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _day,
                firstDate: DateTime.now().subtract(const Duration(days: 365)),
                lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
              );
              if (picked != null) {
                setState(() => _day = dateOnly(picked));
              }
            },
          ),
          Row(
            children: [
              Expanded(
                child: _TimeTile(
                  label: Copy.startLabel,
                  value: _start.format(context),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: _start,
                    );
                    if (picked != null) {
                      setState(() => _start = picked);
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TimeTile(
                  label: Copy.endLabel,
                  value: _end.format(context),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: _end,
                    );
                    if (picked != null) {
                      setState(() => _end = picked);
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _SaveButton(buttonKey: const Key('save_event_button'), onPressed: _save),
          if (existing != null)
            TextButton(
              onPressed: () async {
                final confirmed = await confirmAction(
                  context,
                  title: Copy.deleteTitle,
                  body: Copy.deleteBody,
                  confirmLabel: Copy.delete,
                  confirmKey: const Key('confirm_delete_button'),
                );
                if (!confirmed || !mounted) {
                  return;
                }
                await NovaScope.read(context).deleteEvent(existing.id);
                if (mounted) {
                  Navigator.pop(context);
                }
              },
              child: const Text(Copy.delete),
            ),
        ],
      ),
    );
  }
}

class _MemoryForm extends StatefulWidget {
  const _MemoryForm();

  @override
  State<_MemoryForm> createState() => _MemoryFormState();
}

class _MemoryFormState extends State<_MemoryForm> {
  late final TextEditingController _title;
  late final TextEditingController _body;
  var _category = memoryCategories.first;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController();
    _body = TextEditingController();
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final store = NovaScope.read(context);
    final title = _title.text;
    final body = _body.text;
    final category = _category;
    Navigator.pop(context);
    try {
      await store.addMemory(title: title, body: body, category: category);
    } catch (_) {
      if (mounted) {
        _showFailure(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      title: Copy.addMemory,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('memory_title_field'),
            controller: _title,
            decoration: const InputDecoration(labelText: Copy.titleLabel),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: Copy.categoryLabel),
            items: [
              for (final item in memoryCategories)
                DropdownMenuItem(value: item, child: Text(item)),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() => _category = value);
              }
            },
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('memory_body_field'),
            controller: _body,
            minLines: 3,
            maxLines: 5,
            decoration: const InputDecoration(labelText: Copy.noteLabel),
          ),
          const SizedBox(height: 12),
          _SaveButton(
            buttonKey: const Key('save_memory_button'),
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}

class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.onPressed, required this.buttonKey});

  final VoidCallback onPressed;
  final Key buttonKey;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      key: buttonKey,
      onPressed: onPressed,
      child: const Text(Copy.save),
    );
  }
}

class _TimeTile extends StatelessWidget {
  const _TimeTile({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: Text(value),
      onTap: onTap,
    );
  }
}

void _showFailure(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text(Copy.saveFailed)),
  );
}
