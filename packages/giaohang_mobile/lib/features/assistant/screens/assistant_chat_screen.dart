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
import '../widgets/assistant_order_picker.dart';
import '../widgets/assistant_quick_chips.dart';

class AssistantChatScreen extends StatefulWidget {
  const AssistantChatScreen({
    super.key,
    required this.role,
    this.service,
    this.screenContext,
    this.lockedSupportOrder,
    this.onOpenSupport,
  });

  final MobileAppRole role;
  final AssistantService? service;
  final String? screenContext;
  final AssistantSupportOrder? lockedSupportOrder;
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
  late AssistantSupportOrder? _supportOrder = widget.lockedSupportOrder;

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
    if (_supportOrder != null) {
      for (final ex in _exchanges) {
        if (!ex.question.startsWith(
          '${AssistantStrings.orderSupportPrompt}:',
        )) {
          return ex.question;
        }
      }
      return 'Cần CSKH hỗ trợ đơn ${_supportOrder!.trackingCode}.';
    }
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
    final selected = _supportOrder?.id;
    if (selected != null && selected.isNotEmpty) return selected;
    for (final ex in _exchanges) {
      final id = ex.firstOrderId;
      if (id != null) return id;
    }
    return null;
  }

  /// Loại sự cố gần nhất đã được nhận diện (chỉ trong luồng Hỗ trợ đơn hàng).
  String? _latestIssueType() {
    if (_supportOrder == null) return null;
    for (final ex in _exchanges) {
      final type = ex.reply?.issueType;
      if (type != null && type.isNotEmpty) return type;
    }
    return null;
  }

  void _onPrompt(String prompt) {
    if (widget.lockedSupportOrder != null) {
      _send(prompt);
      return;
    }
    if (prompt == AssistantStrings.orderSupportPrompt) {
      _startOrderSupport();
      return;
    }
    // Chip hỏi nhanh (khóa nhận đơn, vi phạm, ví, KYC...) không ép vào ngữ cảnh đơn đang ghim.
    _send(prompt, bypassOrderContext: true);
  }

  Future<void> _startOrderSupport() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final active = await _service.listActiveOrders();
      if (!mounted) return;
      if (active.orders.isEmpty) {
        setState(() {
          _exchanges.insert(
            0,
            const AssistantExchange(
              question: AssistantStrings.orderSupportPrompt,
              reply: AssistantReply(
                answer: AssistantStrings.orderSupportEmpty,
                cards: [],
                toolsUsed: [],
                needsSupport: true,
              ),
            ),
          );
        });
        return;
      }
      final picked = await showAssistantOrderPicker(context, active.orders);
      if (!mounted || picked == null) return;
      final options = picked.issueOptions.isNotEmpty
          ? picked.issueOptions
          : active.issueOptions;
      setState(() {
        _supportOrder = picked;
        _exchanges.insert(
          0,
          AssistantExchange(
            question:
                '${AssistantStrings.orderSupportPrompt}: ${picked.trackingCode}',
            reply: AssistantReply(
              answer: AssistantStrings.orderSupportIntro,
              cards: const [],
              toolsUsed: const [],
              needsSupport: false,
              suggestions: options,
            ),
          ),
        );
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AssistantStrings.orderSupportLoadFailed)),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _send(
    String text, {
    bool retry = false,
    String? issueType,
    bool bypassOrderContext = false,
  }) async {
    final question = text.trim();
    if (question.isEmpty || _loading) return;
    final history = _buildHistory();
    if (!retry) _controller.clear();

    setState(() {
      _loading = true;
      final pending = AssistantExchange(
        question: question,
        issueType: issueType,
      );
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
        orderId: bypassOrderContext ? null : _supportOrder?.id,
        issueType: issueType,
      );
      if (!mounted) return;
      setState(() {
        if (_supportOrder == null && reply.selectedOrder != null) {
          _supportOrder = reply.selectedOrder;
        }
        _exchanges[0] = AssistantExchange(
          question: question,
          reply: reply,
          issueType: issueType,
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _exchanges[0] = AssistantExchange(
          question: question,
          failed: true,
          issueType: issueType,
        );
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
        issueType: _latestIssueType(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AssistantStrings.handoffSuccess)),
      );
      _openSupport(
        summary,
        ticketId: result.ticketId,
        orderId: orderId,
        subject: result.subject,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AssistantStrings.handoffFallback)),
      );
      _openSupport(summary, orderId: orderId);
    } finally {
      if (mounted) setState(() => _handoffBusy = false);
    }
  }

  void _openSupport(
    String summary, {
    String? ticketId,
    String? orderId,
    String? subject,
  }) {
    if (widget.onOpenSupport != null) {
      widget.onOpenSupport!(summary, ticketId: ticketId);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GeneralSupportChatScreen(
          role: widget.role,
          initialTicketId: ticketId,
          orderId: orderId,
          orderCode: _supportOrder?.trackingCode,
          subject: subject ?? 'Yêu cầu hỗ trợ từ Trợ lý AI',
          initialBody: ticketId == null ? summary : null,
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
    final hasLockedOrder = widget.lockedSupportOrder != null;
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
                    hasLockedOrder
                        ? AssistantStrings.orderChatTitle
                        : AssistantStrings.title,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.headingSmall.copyWith(
                      color: style.primary,
                    ),
                  ),
                  if (!hasLockedOrder)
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
          if (hasLockedOrder)
            TextButton(
              key: const Key('assistant-order-handoff'),
              onPressed: _handoffBusy ? null : _handoff,
              child: const Text(AssistantStrings.handoffButton),
            )
          else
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
                if (_supportOrder == null && contextLabel != null)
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
                if (_supportOrder != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenH,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: style.bgWarm,
                      border: Border(bottom: BorderSide(color: style.border)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 15,
                          color: style.accentInk,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            _supportOrder!.statusLabel.isNotEmpty
                                ? 'Hỗ trợ đơn ${_supportOrder!.trackingCode} · ${_supportOrder!.statusLabel}'
                                : 'Hỗ trợ đơn ${_supportOrder!.trackingCode}',
                            key: const Key('assistant-support-order'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelSmall.copyWith(
                              color: style.accentInk,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (!hasLockedOrder) ...[
                          TextButton(
                            onPressed: _loading ? null : _startOrderSupport,
                            child: const Text(
                              AssistantStrings.orderSupportChange,
                            ),
                          ),
                          IconButton(
                            key: const Key('assistant-clear-support-order'),
                            tooltip: 'Thoát hỗ trợ đơn',
                            visualDensity: VisualDensity.compact,
                            onPressed: _loading
                                ? null
                                : () => setState(() => _supportOrder = null),
                            icon: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: style.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                Expanded(
                  child: _exchanges.isEmpty
                      ? AssistantQuickChips(
                          role: widget.role,
                          screenContext: widget.screenContext,
                          forCurrentOrder: hasLockedOrder,
                          onSelect: _onPrompt,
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
                                  ? () => _send(
                                      exchange.question,
                                      retry: true,
                                      issueType: exchange.issueType,
                                    )
                                  : null,
                              onSuggestion: index == 0 && !_loading
                                  ? (s) => _send(s.label, issueType: s.id)
                                  : null,
                            );
                          },
                        ),
                ),
                if (_exchanges.isNotEmpty && !hasLockedOrder)
                  AssistantQuickChipBar(
                    role: widget.role,
                    screenContext: widget.screenContext,
                    disabled: _loading,
                    onSelect: _onPrompt,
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
