import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:http/http.dart' as http;

import '../../../core/theme/mobile_ui_style.dart';
import '../data/support_rag_client.dart';
import '../help_center_strings.dart';
import '../widgets/support_rag_exchange.dart';

class SupportRagScreen extends StatefulWidget {
  const SupportRagScreen({required this.onSupport, this.ask, super.key});

  final VoidCallback onSupport;
  final Future<SupportRagReply> Function(String)? ask;

  @override
  State<SupportRagScreen> createState() => _SupportRagScreenState();
}

typedef _Exchange = ({String question, SupportRagReply? reply, bool failed});

class _SupportRagScreenState extends State<SupportRagScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final _exchanges = <_Exchange>[];
  late final _http = http.Client();
  bool _loading = false;

  @override
  void dispose() {
    _http.close();
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send(String text, {bool retry = false}) async {
    final question = text.trim();
    if (question.isEmpty || _loading) return;
    if (!retry) _controller.clear();
    setState(() {
      _loading = true;
      final pending = (question: question, reply: null, failed: false);
      if (retry) {
        _exchanges[0] = pending;
      } else {
        _exchanges.insert(0, pending);
      }
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    try {
      final reply = await (widget.ask ?? SupportRagClient(_http).ask)(question);
      if (!mounted) return;
      setState(
        () => _exchanges[0] = (question: question, reply: reply, failed: false),
      );
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _exchanges[0] = (question: question, reply: null, failed: true),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    return Scaffold(
      backgroundColor: style.bgLight,
      appBar: AppBar(
        backgroundColor: style.bgCard,
        title: const Text(HelpCenterStrings.assistant),
        actions: [
          IconButton(
            onPressed: widget.onSupport,
            tooltip: HelpCenterStrings.chat,
            icon: const Icon(Icons.support_agent_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              children: [
                Expanded(
                  child: _exchanges.isEmpty
                      ? _suggestions(style)
                      : _conversation(),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenH,
                    AppSpacing.sm,
                    AppSpacing.screenH,
                    AppSpacing.md,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          maxLength: 500,
                          textInputAction: TextInputAction.send,
                          onSubmitted: _send,
                          decoration: const InputDecoration(
                            labelText: HelpCenterStrings.assistantQuestion,
                            counterText: '',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _controller,
                        builder: (_, value, _) => IconButton.filled(
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          tooltip: HelpCenterStrings.assistantSend,
                          onPressed: _loading || value.text.trim().isEmpty
                              ? null
                              : () => _send(value.text),
                          icon: const Icon(Icons.send_rounded),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _suggestions(MobileUiStyle style) => ListView(
    padding: const EdgeInsets.all(AppSpacing.screenH),
    children: [
      Text(
        HelpCenterStrings.assistantScope,
        style: AppTextStyles.bodyMedium.copyWith(color: style.textSecondary),
      ),
      const SizedBox(height: AppSpacing.lg),
      for (final prompt in HelpCenterStrings.assistantPrompts)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => _send(prompt),
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            icon: const Icon(Icons.north_east_rounded, size: 18),
            label: Text(prompt),
          ),
        ),
    ],
  );

  Widget _conversation() => ListView.separated(
    controller: _scroll,
    reverse: true,
    padding: const EdgeInsets.all(AppSpacing.screenH),
    itemCount: _exchanges.length,
    separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.lg),
    itemBuilder: (_, index) {
      final exchange = _exchanges[index];
      return SupportRagExchange(
        question: exchange.question,
        reply: exchange.reply,
        failed: exchange.failed,
        onSupport: widget.onSupport,
        onRetry: index == 0 && exchange.failed && !_loading
            ? () => _send(exchange.question, retry: true)
            : null,
      );
    },
  );
}
