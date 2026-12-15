import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/copy.dart';
import 'data/local/content_repository.dart';
import 'data/local/conversation_repository.dart';
import 'data/local/notification_repository.dart';
import 'features/shell/main_shell.dart';
import 'features/shell/nova_scope.dart';
import 'features/shell/nova_store.dart';
import 'features/splash/splash_screen.dart';
import 'services/ai_client.dart';
import 'services/notification_access.dart';
import 'services/reminder_scheduler.dart';
import 'theme/nova_theme.dart';

class AssistantApp extends StatefulWidget {
  const AssistantApp({
    super.key,
    required this.conversations,
    required this.content,
    this.notifications,
    this.reminders = const NoReminderScheduler(),
    this.notificationAccess = const UnsupportedNotificationAccess(),
    this.ai = const UnavailableAiClient(),
    this.splashDuration = const Duration(milliseconds: 900),
  });

  final ConversationRepository conversations;
  final ContentRepository content;
  final NotificationRepository? notifications;
  final ReminderScheduler reminders;
  final NotificationAccess notificationAccess;
  final AiClient ai;
  final Duration splashDuration;

  @override
  State<AssistantApp> createState() => _AssistantAppState();
}

class _AssistantAppState extends State<AssistantApp> {
  late final NovaStore _store = NovaStore(
    conversations: widget.conversations,
    content: widget.content,
    notificationRepository: widget.notifications,
    reminders: widget.reminders,
    notificationAccess: widget.notificationAccess,
    ai: widget.ai,
  );
  var _holdSplash = true;

  @override
  void initState() {
    super.initState();
    _store.load();
    if (widget.splashDuration == Duration.zero) {
      _holdSplash = false;
    } else {
      Future<void>.delayed(widget.splashDuration, () {
        if (mounted) {
          setState(() => _holdSplash = false);
        }
      });
    }
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return NovaScope(
      store: _store,
      child: MaterialApp(
        title: Copy.appName,
        locale: const Locale('fr'),
        supportedLocales: const [Locale('fr')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: buildNovaTheme(),
        home: RootScreen(holdSplash: _holdSplash),
      ),
    );
  }
}

class RootScreen extends StatelessWidget {
  const RootScreen({super.key, required this.holdSplash});

  final bool holdSplash;

  @override
  Widget build(BuildContext context) {
    final store = NovaScope.of(context);
    if (store.failed) {
      return const _ErrorScreen();
    }
    if (store.loading || holdSplash) {
      return SplashScreen(showSpinner: holdSplash);
    }
    return const MainShell();
  }
}

class _ErrorScreen extends StatelessWidget {
  const _ErrorScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(Copy.localDataError, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('retry_button'),
                onPressed: () => NovaScope.read(context).load(),
                child: const Text(Copy.retry),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
