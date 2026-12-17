import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../models/support_ticket.dart';
import 'support_live_composer.dart';
import 'support_live_messages.dart';
import 'support_work_theme.dart';

typedef SupportMessageSender =
    Future<void> Function(String body, CaseMessageVisibility visibility);

class SupportLiveConversation extends StatefulWidget {
  const SupportLiveConversation({
    required this.messages,
    required this.currentUserId,
    required this.canReply,
    required this.onSend,
    this.recipientLabel = 'người yêu cầu',
    this.lockedMessage = 'Nhận xử lý hồ sơ để bắt đầu phản hồi',
    this.replyTemplate,
    this.workQueue = false,
    this.monitoring = false,
    this.claimOnReply = false,
    this.busy = false,
    super.key,
  });

  final List<CaseMessage>? messages;
  final String currentUserId;
  final bool canReply;
  final SupportMessageSender onSend;
  final String recipientLabel;
  final String lockedMessage;
  final String? replyTemplate;
  final bool workQueue;
  final bool monitoring;
  final bool claimOnReply;
  final bool busy;

  @override
  State<SupportLiveConversation> createState() =>
      _SupportLiveConversationState();
}

class _SupportLiveConversationState extends State<SupportLiveConversation> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  CaseMessageVisibility _visibility = CaseMessageVisibility.public;
  bool _sending = false;
  String? _error;

  bool get _canCompose =>
      widget.canReply &&
      !(widget.claimOnReply && _visibility == CaseMessageVisibility.internal);

  List<CaseMessage>? get _messages {
    final source = widget.messages;
    if (source == null) return null;
    return [...source]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  @override
  void initState() {
    super.initState();
    _scrollToLatest(animate: false);
  }

  @override
  void didUpdateWidget(covariant SupportLiveConversation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_latestId(oldWidget.messages) != _latestId(widget.messages)) {
      _scrollToLatest();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending || widget.busy || !_canCompose) return;
    final body = _controller.text.trim();
    if (body.isEmpty) {
      setState(() => _error = 'Vui lòng nhập nội dung.');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.onSend(
        body,
        widget.claimOnReply ? CaseMessageVisibility.public : _visibility,
      );
      if (!mounted) return;
      _controller.clear();
      _scrollToLatest();
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Chưa gửi được tin nhắn. Vui lòng thử lại.');
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _scrollToLatest({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final offset = _scrollController.position.maxScrollExtent;
      if (animate) {
        _scrollController.animateTo(
          offset,
          duration: AppDuration.normal,
          curve: AppCurve.decelerate,
        );
      } else {
        _scrollController.jumpTo(offset);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final darkHud =
        widget.workQueue || Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: widget.workQueue
          ? SupportWorkColors.bgPage
          : darkHud
          ? ReviewHudColors.bgBase
          : AppColors.bgLight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
          final workThreshold = constraints.maxWidth < 460
              ? 360 * scale
              : 240 * scale;
          final compact =
              constraints.maxHeight < (widget.workQueue ? workThreshold : 400);
          final messages = SupportLiveMessages(
            messages: _messages,
            currentUserId: widget.currentUserId,
            scrollController: _scrollController,
            workQueue: widget.workQueue,
          );
          final content = Column(
            children: [
              if (compact)
                SizedBox(height: widget.workQueue ? 120 : 220, child: messages)
              else
                Expanded(child: messages),
              Divider(
                height: 1,
                color: widget.workQueue
                    ? SupportWorkColors.border
                    : darkHud
                    ? ReviewHudColors.border
                    : AppColors.border,
              ),
              if (_canCompose)
                SupportLiveComposer(
                  workQueue: widget.workQueue,
                  monitoring: widget.monitoring,
                  claimOnReply: widget.claimOnReply,
                  replyTemplate: widget.replyTemplate,
                  recipientLabel: widget.recipientLabel,
                  controller: _controller,
                  visibility: widget.claimOnReply
                      ? CaseMessageVisibility.public
                      : _visibility,
                  sending: _sending || widget.busy,
                  error: _error,
                  onVisibilityChanged: (value) =>
                      setState(() => _visibility = value),
                  onSend: _send,
                )
              else
                SupportReplyLocked(
                  message: widget.lockedMessage,
                  darkHud: darkHud,
                ),
            ],
          );
          return compact ? SingleChildScrollView(child: content) : content;
        },
      ),
    );
  }

  static String? _latestId(List<CaseMessage>? messages) {
    if (messages == null || messages.isEmpty) return null;
    final sorted = [...messages]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return sorted.last.id;
  }
}
