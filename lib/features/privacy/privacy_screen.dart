import 'package:flutter/material.dart';

import '../../core/copy.dart';
import '../../theme/nova_theme.dart';
import '../../ui/confirm_dialog.dart';
import '../notifications/notifications_screen.dart';
import '../shell/nova_scope.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _name;
  var _nameReady = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_nameReady) {
      return;
    }
    _nameReady = true;
    _name.text = NovaScope.read(context).preferences.profileName;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = NovaScope.of(context).preferences.profileName;
    final initial = name.isEmpty ? 'N' : name[0].toUpperCase();
    return Scaffold(
      appBar: AppBar(title: const Text(Copy.navProfile)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: NovaColors.primarySoft,
                child: Text(initial, style: const TextStyle(fontSize: 22)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  name,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('profile_name_field'),
            controller: _name,
            decoration: const InputDecoration(labelText: Copy.displayName),
            textInputAction: TextInputAction.done,
            onSubmitted: (value) {
              NovaScope.read(context).setProfileName(value);
            },
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              key: const Key('save_profile_button'),
              onPressed: () {
                NovaScope.read(context).setProfileName(_name.text);
              },
              child: const Text(Copy.save),
            ),
          ),
          const SizedBox(height: 12),
          ListTile(
            leading: const Icon(Icons.hub_outlined),
            title: const Text(Copy.sources),
            subtitle: const Text('Gmail, WhatsApp'),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const NotificationsScreen(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.shield_outlined),
            title: const Text(Copy.privacy),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const PrivacyScreen()),
              );
            },
          ),
        ],
      ),
    );
  }
}

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(Copy.privacy)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: const [
          Text(Copy.privacyIntro),
          SizedBox(height: 12),
          Text(Copy.privacyNoMic),
          SizedBox(height: 12),
          Text(Copy.privacyNoSend),
          SizedBox(height: 12),
          Text(Copy.privacyOptional),
          SizedBox(height: 24),
          _DeleteDataButton(),
          SizedBox(height: 8),
          _DisconnectButton(),
        ],
      ),
    );
  }
}

class _DeleteDataButton extends StatelessWidget {
  const _DeleteDataButton();

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      key: const Key('delete_data_button'),
      onPressed: () async {
        final confirmed = await confirmAction(
          context,
          title: Copy.deleteData,
          body: Copy.deleteDataBody,
          confirmLabel: Copy.delete,
          confirmKey: const Key('confirm_wipe_button'),
        );
        if (!confirmed || !context.mounted) {
          return;
        }
        await NovaScope.read(context).deletePersonalData();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text(Copy.deleteData)),
          );
        }
      },
      child: const Text(Copy.deleteData),
    );
  }
}

class _DisconnectButton extends StatelessWidget {
  const _DisconnectButton();

  @override
  Widget build(BuildContext context) {
    return TextButton(
      key: const Key('disconnect_button'),
      onPressed: () {
        showDialog<void>(
          context: context,
          builder: (context) {
            return AlertDialog(
              title: const Text(Copy.disconnect),
              content: const Text(Copy.disconnectBody),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(Copy.understood),
                ),
              ],
            );
          },
        );
      },
      child: const Text(Copy.disconnect),
    );
  }
}
