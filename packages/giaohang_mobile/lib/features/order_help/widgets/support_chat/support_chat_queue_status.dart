import 'dart:async';

import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../core/theme/mobile_ui_style.dart';
import '../../data/customer_support_ticket_repository.dart';
import '../../order_help_strings.dart';

class SupportChatQueueStatus extends StatefulWidget {
  const SupportChatQueueStatus({
    required this.ticketId,
    required this.repository,
    super.key,
  });

  final String ticketId;
  final ParticipantSupportQueueRepository? repository;

  @override
  State<SupportChatQueueStatus> createState() => _SupportChatQueueStatusState();
}

class _SupportChatQueueStatusState extends State<SupportChatQueueStatus> {
  Timer? _poll;
  int? _position;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.repository == null) return;
    unawaited(_refresh());
    _poll = Timer.periodic(
      const Duration(seconds: 10),
      (_) => unawaited(_refresh()),
    );
  }

  Future<void> _refresh() async {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    final repository = widget.repository;
    if (_loading ||
        repository == null ||
        (lifecycle != null && lifecycle != AppLifecycleState.resumed)) {
      return;
    }
    _loading = true;
    int? position;
    try {
      position = await repository
          .fetchQueuePosition(widget.ticketId)
          .timeout(const Duration(seconds: 8));
    } catch (_) {
      // The conversation can continue even when the position is unavailable.
    } finally {
      _loading = false;
    }
    if (mounted && position != _position) {
      setState(() => _position = position);
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final position = _position;
    final theme = MobileUiStyle.of(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: theme.info.withValues(alpha: 0.08),
          borderRadius: AppRadius.full,
        ),
        child: Text(
          position != null && position > 1
              ? OrderHelpStrings.supportQueuePosition(position)
              : OrderHelpStrings.connectingToSupport,
          style: AppTextStyles.labelSmall.copyWith(color: theme.info),
        ),
      ),
    );
  }
}
