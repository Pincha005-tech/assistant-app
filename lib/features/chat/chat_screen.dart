import 'package:flutter/material.dart';

import '../../core/copy.dart';
import '../../data/local/models.dart';
import '../../theme/nova_theme.dart';
import '../../ui/confirm_dialog.dart';
import '../../ui/nova_logo.dart';
import '../shell/nova_scope.dart';
import '../shell/nova_store.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.conversationId});

  final String conversationId;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  late final NovaStore _store;

  var _started = false;
  var _loading = true;
  var _failed = false;
  var _sending = false;
  var _generating = false;
  var _messages = <StoredMessage>[];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _store = NovaScope.read(context);
    if (!_started) {
      _started = true;
      _load();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final messages = await _store.messagesFor(widget.conversationId);
      if (!mounted) {
        return;
      }
      setState(() {
        _messages = messages;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  Future<void> _send() async {
    final body = _controller.text.trim();
    if (body.isEmpty || _sending) {
      return;
    }
    setState(() {
      _sending = true;
      _generating = _store.ai.isReady;
    });
    try {
      final message = await _store.sendUserMessage(widget.conversationId, body);
      final StoredMessage? extra;
      if (_store.ai.isReady) {
        final reply = await _store.ai.reply([..._messages, message]);
        extra = await _store.addAssistantReply(widget.conversationId, reply);
      } else {
        extra = await _store.ensureUnavailableNotice(widget.conversationId);
      }
      if (!mounted) {
        return;
      }
      _controller.clear();
      setState(() {
        _messages = [
          ..._messages,
          message,
          if (extra != null) extra,
        ];
        _sending = false;
        _generating = false;
      });
      _scrollToEnd();
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _sending = false;
        _generating = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(Copy.saveFailed)),
      );
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) {
        return;
      }
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _delete() async {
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
    await _store.deleteConversation(widget.conversationId);
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop();
  }

  Future<void> _openHistory() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: NovaColors.card,
      builder: (context) {
        final conversations = _store.conversations;
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                key: const Key('history_new_conversation'),
                leading: const Icon(Icons.add),
                title: const Text(Copy.newConversation),
                onTap: () => Navigator.pop(context, 'new'),
              ),
              for (final conversation in conversations)
                ListTile(
                  title: Text(conversation.title),
                  onTap: () => Navigator.pop(context, conversation.id),
                ),
            ],
          ),
        );
      },
    );
    if (!mounted || selected == null || selected == widget.conversationId) {
      return;
    }
    final nextId = selected == 'new'
        ? (await _store.startConversation()).id
        : selected;
    if (!mounted) {
      return;
    }
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ChatScreen(conversationId: nextId),
      ),
    );
  }

  void _onPop(bool didPop) {
    final hasUserMessage = _messages.any((message) => message.role == MessageRole.user);
    if (didPop && !_loading && !_failed && !hasUserMessage) {
      _store.deleteConversation(widget.conversationId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) => _onPop(didPop),
      child: Scaffold(
        appBar: AppBar(
          title: const Row(
            children: [
              NovaLogo(size: 32),
              SizedBox(width: 8),
              Text(Copy.appName),
            ],
          ),
          actions: [
            IconButton(
              key: const Key('chat_history_button'),
              tooltip: Copy.history,
              onPressed: _openHistory,
              icon: const Icon(Icons.history),
            ),
            IconButton(
              key: const Key('delete_conversation_button'),
              tooltip: Copy.delete,
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(child: _buildMessages()),
            if (_generating) const _GeneratingIndicator(),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('message_field'),
                        controller: _controller,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => _send(),
                        decoration: const InputDecoration(
                          hintText: Copy.messageHint,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      key: const Key('send_button'),
                      tooltip: Copy.send,
                      onPressed: _controller.text.trim().isEmpty || _sending
                          ? null
                          : _send,
                      icon: const Icon(Icons.send_rounded),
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

  Widget _buildMessages() {
    if (_loading) {
      return const Center(child: Text(Copy.loading));
    }
    if (_failed) {
      return const Center(child: Text(Copy.messagesUnavailable));
    }
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final message = _messages[index];
        if (message.role == MessageRole.user) {
          return _UserBubble(text: message.body);
        }
        return _AssistantBubble(text: message.body);
      },
    );
  }
}

class _GeneratingIndicator extends StatelessWidget {
  const _GeneratingIndicator();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(left: 16, bottom: 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          'Audrey prépare une réponse…',
          key: Key('generating_indicator'),
          style: TextStyle(color: NovaColors.textMuted),
        ),
      ),
    );
  }
}

class _UserBubble extends StatelessWidget {
  const _UserBubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 320),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: NovaColors.userBubble,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(text),
      ),
    );
  }
}

class _AssistantBubble extends StatelessWidget {
  const _AssistantBubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 320),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: NovaColors.assistantBubble,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: NovaColors.cardBorder),
        ),
        child: Text(text),
      ),
    );
  }
}
