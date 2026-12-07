import 'package:flutter/material.dart';

import '../../core/copy.dart';
import '../../data/local/records.dart';
import '../../theme/nova_theme.dart';
import '../../ui/confirm_dialog.dart';
import '../../ui/nova_card.dart';
import '../shell/nova_scope.dart';
import 'item_sheet.dart';

class MemoryScreen extends StatefulWidget {
  const MemoryScreen({super.key});

  @override
  State<MemoryScreen> createState() => _MemoryScreenState();
}

class _MemoryScreenState extends State<MemoryScreen> {
  final _search = TextEditingController();
  String? _category;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = NovaScope.of(context);
    final query = _search.text.trim().toLowerCase();
    final notes = store.memories.where((note) {
      final categoryMatches = _category == null || note.category == _category;
      final textMatches =
          query.isEmpty ||
          note.title.toLowerCase().contains(query) ||
          note.body.toLowerCase().contains(query);
      return categoryMatches && textMatches;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text(Copy.memoryTile),
        actions: [
          IconButton(
            key: const Key('add_memory_button'),
            tooltip: Copy.addMemory,
            onPressed: () => showMemorySheet(context),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              key: const Key('memory_search_field'),
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: Copy.searchMemory,
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('Toutes'),
                    selected: _category == null,
                    onSelected: (_) => setState(() => _category = null),
                  ),
                ),
                for (final category in memoryCategories)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(category),
                      selected: _category == category,
                      onSelected: (_) => setState(() => _category = category),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: notes.isEmpty
                ? const Center(child: Text(Copy.emptyMemory))
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    itemCount: notes.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final note = notes[index];
                      return NovaCard(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => MemoryDetailScreen(noteId: note.id),
                            ),
                          );
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              note.category,
                              style: const TextStyle(
                                color: NovaColors.blue,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              note.title,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            if (note.body.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                note.body,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: NovaColors.textMuted),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class MemoryDetailScreen extends StatelessWidget {
  const MemoryDetailScreen({super.key, required this.noteId});

  final String noteId;

  @override
  Widget build(BuildContext context) {
    final store = NovaScope.of(context);
    final matches = store.memories.where((note) => note.id == noteId);
    if (matches.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text(Copy.memoryTile)),
        body: const Center(child: Text(Copy.emptyMemory)),
      );
    }
    final note = matches.first;
    return Scaffold(
      appBar: AppBar(
        title: Text(note.title),
        actions: [
          IconButton(
            key: const Key('delete_memory_button'),
            tooltip: Copy.delete,
            onPressed: () async {
              final confirmed = await confirmAction(
                context,
                title: Copy.deleteTitle,
                body: Copy.deleteDataBody,
                confirmLabel: Copy.delete,
                confirmKey: const Key('confirm_delete_button'),
              );
              if (!confirmed || !context.mounted) {
                return;
              }
              await NovaScope.read(context).deleteMemory(note.id);
              if (context.mounted) {
                Navigator.pop(context);
              }
            },
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(note.category, style: const TextStyle(color: NovaColors.blue)),
          const SizedBox(height: 12),
          Text(note.body.isEmpty ? Copy.emptyMemory : note.body),
        ],
      ),
    );
  }
}
