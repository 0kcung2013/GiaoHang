import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:go_router/go_router.dart';

import '../../../core/mobile_app_role.dart';
import '../../../core/theme/mobile_ui_style.dart';
import '../../help_center/screens/general_support_chat_screen.dart';
import '../assistant_strings.dart';
import '../data/assistant_service.dart';
import '../models/assistant_models.dart';
import '../utils/assistant_screen_context.dart';
import '../widgets/assistant_brand_icon.dart';
import '../widgets/assistant_message_bubble.dart';
import '../widgets/assistant_quick_chips.dart';

class AssistantChatScreen extends StatefulWidget {
  const AssistantChatScreen({
    super.key,
    required this.role,
    this.service,
    this.screenContext,
    this.onOpenSupport,
  });

  final MobileAppRole role;
  final AssistantService? service;
  final String? screenContext;
  final void Function(String summary, {String? ticketId})? onOpenSupport;

  @override
  State<AssistantChatScreen> createState() => _AssistantChatScreenState();
}

class _AssistantChatScreenState extends State<AssistantChatScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final _exchanges = <AssistantExchange>[];
  late final AssistantService _service = widget.service ?? AssistantService();
  bool _loading = false;
  bool _handoffBusy = false;

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  List<Map<String, String>> _buildHistory() {
    final turns = <Map<String, String>>[];
    for (final ex in _exchanges.reversed) {
      turns.add({'role': 'user', 'text': ex.question});
      if (ex.reply != null) {
        turns.add({'role': 'assistant', 'text': ex.reply!.answer});
      }
    }
    return turns.length > 6 ? turns.sublist(turns.length - 6) : turns;
  }

  String _buildHandoffSummary() {
    if (_exchanges.isEmpty) {
      return 'Người dùng yêu cầu gặp nhân viên CSKH từ màn hình Trợ lý AI.';
    }
    final buffer = StringBuffer();
    for (final ex in _exchanges.reversed.take(4)) {
      buffer.writeln('• Hỏi: ${ex.question}');
      if (ex.reply != null) {
        buffer.writeln('  Trợ lý: ${ex.reply!.answer}');
      }
    }
    return buffer.toString().trim();
  }

  String? _latestOrderId() {
    for (final ex in _exchanges) {
      final id = ex.firstOrderId;
      if (id != null) return id;
    }
    return null;
  }

  Future<void> _send(String text, {bool retry = false}) async {
    final question = text.trim();
    if (question.isEmpty || _loading) return;
    final history = _buildHistory();
    if (!retry) _controller.clear();

    setState(() {
      _loading = true;
      final pending = AssistantExchange(question: question);
      if (retry && _exchanges.isNotEmpty) {
        _exchanges[0] = pending;
      } else {
        _exchanges.insert(0, pending);
      }
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);

    try {
      final reply = await _service.ask(
        message: question,
        history: history,
        screenContext: widget.screenContext,
      );
      if (!mounted) return;
      setState(() {
        _exchanges[0] = AssistantExchange(question: question, reply: reply);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _exchanges[0] = AssistantExchange(question: question, failed: true);
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _handoff() async {
    if (_handoffBusy) return;
    setState(() => _handoffBusy = true);
    final summary = _buildHandoffSummary();
    final orderId = _latestOrderId();
    try {
      final result = await _service.handoffToSupport(
        summary: summary,
        orderId: orderId,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AssistantStrings.handoffSuccess)),
      );
      _openSupport(summary, ticketId: result.ticketId);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AssistantStrings.handoffFallback)),
      );
      _openSupport(summary);
    } finally {
      if (mounted) setState(() => _handoffBusy = false);
    }
  }

  void _openSupport(String summary, {String? ticketId}) {
    if (widget.onOpenSupport != null) {
      widget.onOpenSupport!(summary, ticketId: ticketId);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GeneralSupportChatScreen(
          role: widget.role,
          subject: 'Yêu cầu hỗ trợ từ Trợ lý AI',
          initialBody: summary,
        ),
      ),
    );
  }

  void _openTracking(String trackingCode) {
    if (widget.role != MobileAppRole.customer) return;
    context.go(
      '/customer-home?tab=tracking&code=${Uri.encodeComponent(trackingCode)}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    final contextLabel = assistantScreenContextLabel(widget.screenContext);
    return Scaffold(
      backgroundColor: style.bgLight,
      appBar: AppBar(
        backgroundColor: style.bgCard,
        surfaceTintColor: style.bgCard,
        titleSpacing: AppSpacing.xs,
        title: Row(
          children: [
            const AssistantBrandIcon(size: 32),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AssistantStrings.title,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.headingSmall.copyWith(
                      color: style.primary,
                    ),
                  ),
                  Text(
                    AssistantStrings.subtitle,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: style.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _handoffBusy ? null : _handoff,
            tooltip: AssistantStrings.handoffTooltip,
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
                if (contextLabel != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenH,
                      vertical: AppSpacing.xs + 2,
                    ),
                    decoration: BoxDecoration(
                      color: style.bgWarm,
                      border: Border(bottom: BorderSide(color: style.border)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.my_location_rounded,
                          size: 15,
                          color: style.accentInk,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            'Ngữ cảnh: $contextLabel',
                            key: const Key('assistant-screen-context'),
                            style: AppTextStyles.labelSmall.copyWith(
                              color: style.accentInk,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: _exchanges.isEmpty
                      ? AssistantQuickChips(
                          role: widget.role,
                          screenContext: widget.screenContext,
                          onSelect: _send,
                        )
                      : ListView.separated(
                          controller: _scroll,
                          reverse: true,
                          padding: const EdgeInsets.all(AppSpacing.screenH),
                          itemCount: _exchanges.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSpacing.lg),
                          itemBuilder: (_, index) {
                            final exchange = _exchanges[index];
                            return AssistantMessageBubble(
                              exchange: exchange,
                              handoffBusy: _handoffBusy,
                              onHandoff: _handoff,
                              onTrackOrder:
                                  widget.role == MobileAppRole.customer
                                  ? _openTracking
                                  : null,
                              onRetry:
                                  index == 0 && exchange.failed && !_loading
                                  ? () => _send(exchange.question, retry: true)
                                  : null,
                            );
                          },
                        ),
                ),
                if (_exchanges.isNotEmpty)
                  AssistantQuickChipBar(
                    role: widget.role,
                    screenContext: widget.screenContext,
                    disabled: _loading,
                    onSelect: _send,
                  ),
                Container(
                  decoration: BoxDecoration(
                    color: style.bgCard,
                    border: _exchanges.isEmpty
                        ? Border(top: BorderSide(color: style.border))
                        : null,
                  ),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenH,
                    AppSpacing.sm,
                    AppSpacing.screenH,
                    AppSpacing.md,
                  ),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.xs,
                      AppSpacing.xs,
                      AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: style.bgLight,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: style.border),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TextField(
                            key: const Key('assistant-input'),
                            controller: _controller,
                            maxLength: 500,
                            maxLines: 3,
                            minLines: 1,
                            textInputAction: TextInputAction.send,
                            onSubmitted: _send,
                            style: AppTextStyles.bodyMedium,
                            decoration: InputDecoration(
                              hintText: AssistantStrings.inputHint,
                              hintStyle: AppTextStyles.bodyMedium.copyWith(
                                color: style.textMuted,
                              ),
                              counterText: '',
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xs,
                                vertical: AppSpacing.sm + 2,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        ValueListenableBuilder<TextEditingValue>(
                          valueListenable: _controller,
                          builder: (_, value, _) {
                            final canSend =
                                !_loading && value.text.trim().isNotEmpty;
                            return IconButton.filled(
                              key: const Key('assistant-send'),
                              constraints: const BoxConstraints(
                                minWidth: 44,
                                minHeight: 44,
                              ),
                              style: IconButton.styleFrom(
                                backgroundColor: canSend
                                    ? style.accent
                                    : style.border,
                                foregroundColor: canSend
                                    ? style.textOnAccent
                                    : style.textMuted,
                                shape: const CircleBorder(),
                              ),
                              tooltip: AssistantStrings.sendTooltip,
                              onPressed: canSend
                                  ? () => _send(value.text)
                                  : null,
                              icon: const Icon(Icons.arrow_upward_rounded),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
