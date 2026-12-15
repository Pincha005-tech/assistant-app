import 'package:flutter/material.dart';

import '../../core/agenda.dart';
import '../../core/copy.dart';
import '../../core/format_date.dart';
import '../../theme/nova_theme.dart';
import '../../ui/nova_card.dart';
import '../../ui/nova_logo.dart';
import '../chat/chat_screen.dart';
import '../notifications/summary_screen.dart';
import '../planner/memory_screen.dart';
import '../privacy/privacy_screen.dart';
import '../shell/nova_scope.dart';

/// Accueil : salutation, résumé du jour, aujourd'hui, et accès au chat.
/// Agenda, tâches et notifications sont dans la barre du bas ; le menu ne
/// contient que le reste (profil, mémoire, confidentialité).
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = NovaScope.of(context);
    final now = store.now;
    final name = store.preferences.profileName;
    final today = agendaFor(
      events: store.events,
      tasks: store.tasks,
      filter: AgendaFilter.today,
      now: now,
    );
    return NovaBackdrop(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Row(
              children: [
                IconButton(
                  key: const Key('open_menu'),
                  tooltip: 'Menu',
                  onPressed: () => _openMenu(context),
                  icon: const Icon(Icons.menu),
                ),
                const Spacer(),
                const NovaLogo(size: 36),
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
              onTap: () => _push(context, const SummaryScreen()),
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
            const SizedBox(height: 12),
            NovaCard(
              key: const Key('open_chat'),
              onTap: () => openChat(context),
              child: const Row(
                children: [
                  Icon(Icons.chat_bubble_outline, color: NovaColors.blue),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          Copy.chatTile,
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        SizedBox(height: 2),
                        Text(
                          Copy.chatTileDetail,
                          style: TextStyle(color: NovaColors.textFaint),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: NovaColors.textFaint),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              Copy.today,
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            if (today.isEmpty)
              const Text(
                Copy.emptyToday,
                style: TextStyle(color: NovaColors.textMuted),
              )
            else
              for (final entry in today)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: NovaCard(
                    child: Row(
                      children: [
                        Icon(
                          entry.kind == AgendaKind.task
                              ? (entry.done
                                    ? Icons.check_circle
                                    : Icons.radio_button_unchecked)
                              : Icons.schedule,
                          color: entry.kind == AgendaKind.task
                              ? NovaColors.success
                              : NovaColors.blue,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            entry.hasTime
                                ? '${formatClock(entry.start)} · ${entry.title}'
                                : entry.title,
                            style: TextStyle(
                              decoration: entry.done
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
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
                key: const Key('menu_profile'),
                leading: const Icon(Icons.person_outline),
                title: const Text(Copy.navProfile),
                onTap: () => open(const ProfileScreen()),
              ),
              ListTile(
                key: const Key('menu_memory'),
                leading: const Icon(Icons.psychology_outlined),
                title: const Text(Copy.memoryTile),
                onTap: () => open(const MemoryScreen()),
              ),
              ListTile(
                key: const Key('menu_privacy'),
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
