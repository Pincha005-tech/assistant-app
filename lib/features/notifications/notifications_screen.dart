import 'package:flutter/material.dart';

import '../../core/copy.dart';
import '../../data/local/records.dart';
import '../../theme/nova_theme.dart';
import '../../ui/nova_card.dart';
import '../shell/nova_scope.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = NovaScope.of(context);
    final preferences = store.preferences;
    return Scaffold(
      appBar: AppBar(title: const Text(Copy.navNotifications)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const NovaCard(child: Text(Copy.noCommunicationSummary)),
          const SizedBox(height: 16),
          NovaCard(
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.auto_awesome, color: NovaColors.blue),
              title: const Text(Copy.autoSummary),
              subtitle: const Text(Copy.autoSummaryDetail),
              value: preferences.autoSummaryRequested,
              onChanged: (value) {
                store.setAutoSummary(value);
              },
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            Copy.authorizedSources,
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          NovaCard(
            child: SwitchListTile(
              key: const Key('whatsapp_switch'),
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.chat_outlined, color: NovaColors.success),
              title: const Text(Copy.whatsapp),
              subtitle: Text(
                '${Copy.whatsappDetail}\n${sourceStatusLabel(preferences.whatsapp)}',
              ),
              value: preferences.whatsapp != SourceLink.off,
              onChanged: (value) {
                store.setWhatsappEnabled(value);
              },
            ),
          ),
          const SizedBox(height: 10),
          NovaCard(
            child: SwitchListTile(
              key: const Key('gmail_switch'),
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.mail_outline, color: NovaColors.blue),
              title: const Text(Copy.gmail),
              subtitle: Text(
                '${Copy.gmailDetail}\n${sourceStatusLabel(preferences.gmail)}',
              ),
              value: preferences.gmail != SourceLink.off,
              onChanged: (value) {
                store.setGmailEnabled(value);
              },
            ),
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
    );
  }
}

String sourceStatusLabel(SourceLink link) {
  return switch (link) {
    SourceLink.off => Copy.statusOff,
    SourceLink.authorizationRequired => Copy.statusAuthorization,
    SourceLink.connected => Copy.statusConnected,
  };
}
