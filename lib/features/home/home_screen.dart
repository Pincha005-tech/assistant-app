import 'package:flutter/material.dart';

import '../../core/copy.dart';
import '../../core/format_date.dart';
import '../../theme/nova_theme.dart';
import '../../ui/nova_card.dart';
import '../../ui/nova_logo.dart';
import '../chat/chat_screen.dart';
import '../planner/agenda_screen.dart';
import '../planner/memory_screen.dart';
import '../planner/tasks_screen.dart';
import '../privacy/privacy_screen.dart';
import '../shell/nova_scope.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onOpenSummary});

  final VoidCallback onOpenSummary;

  @override
  Widget build(BuildContext context) {
    final store = NovaScope.of(context);
    final now = DateTime.now();
    final name = store.preferences.profileName;
    return NovaBackdrop(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Menu',
                  onPressed: () => _openMenu(context),
                  icon: const Icon(Icons.menu),
                ),
                const Spacer(),
                IconButton(
                  key: const Key('open_privacy'),
                  tooltip: Copy.privacy,
                  onPressed: () => _push(context, const PrivacyScreen()),
                  icon: const Icon(Icons.settings_outlined),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Bonjour, $name',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              Copy.welcomeQuestion,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: NovaColors.textMuted,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              formatLongDate(now),
              style: const TextStyle(color: NovaColors.textFaint),
            ),
            const SizedBox(height: 20),
            NovaCard(
              onTap: onOpenSummary,
              child: Row(
                children: [
                  const Icon(Icons.auto_awesome, color: NovaColors.blue),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          Copy.dailySummaryTitle,
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          dailySummaryText(
                            openTasks: store.openTaskCount,
                            todayEvents: store.todayEventCount(now),
                          ),
                          style: const TextStyle(color: NovaColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: NovaColors.textFaint),
                ],
              ),
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.15,
              children: [
                _Tile(
                  tileKey: const Key('open_chat'),
                  icon: Icons.chat_bubble_outline,
                  color: NovaColors.blue,
                  title: Copy.chatTile,
                  subtitle: Copy.chatTileDetail,
                  onTap: () => openChat(context),
                ),
                _Tile(
                  tileKey: const Key('open_agenda'),
                  icon: Icons.calendar_month_outlined,
                  color: NovaColors.violet,
                  title: Copy.agendaTile,
                  subtitle: Copy.agendaTileDetail,
                  onTap: () => _push(context, const AgendaScreen()),
                ),
                _Tile(
                  tileKey: const Key('open_tasks'),
                  icon: Icons.check_circle_outline,
                  color: NovaColors.success,
                  title: Copy.tasksTile,
                  subtitle: Copy.tasksTileDetail,
                  onTap: () => _push(context, const TasksScreen()),
                ),
                _Tile(
                  tileKey: const Key('open_memory'),
                  icon: Icons.psychology_outlined,
                  color: NovaColors.primary,
                  title: Copy.memoryTile,
                  subtitle: Copy.memoryTileDetail,
                  onTap: () => _push(context, const MemoryScreen()),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openMenu(BuildContext context) {
    final navigator = Navigator.of(context);
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: NovaColors.card,
      builder: (sheetContext) {
        void open(Widget screen) {
          Navigator.pop(sheetContext);
          navigator.push(MaterialPageRoute<void>(builder: (_) => screen));
        }

        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.calendar_month_outlined),
                title: const Text(Copy.agendaTile),
                onTap: () => open(const AgendaScreen()),
              ),
              ListTile(
                leading: const Icon(Icons.check_circle_outline),
                title: const Text(Copy.tasksTile),
                onTap: () => open(const TasksScreen()),
              ),
              ListTile(
                leading: const Icon(Icons.psychology_outlined),
                title: const Text(Copy.memoryTile),
                onTap: () => open(const MemoryScreen()),
              ),
              ListTile(
                leading: const Icon(Icons.shield_outlined),
                title: const Text(Copy.privacy),
                onTap: () => open(const PrivacyScreen()),
              ),
            ],
          ),
        );
      },
    );
  }
}

Future<void> openChat(BuildContext context) async {
  final store = NovaScope.read(context);
  final existing = store.conversations;
  final conversation = existing.isEmpty
      ? await store.startConversation()
      : existing.first;
  if (!context.mounted) {
    return;
  }
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ChatScreen(conversationId: conversation.id),
    ),
  );
}

void _push(BuildContext context, Widget screen) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.tileKey,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final Key tileKey;
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return NovaCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        key: tileKey,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const Spacer(),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(color: NovaColors.textFaint, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
