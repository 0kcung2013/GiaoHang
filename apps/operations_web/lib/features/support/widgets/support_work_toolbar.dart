import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../constants/support_ticket_strings.dart';
import '../models/support_queue_scope.dart';
import '../utils/support_ticket_ui.dart';
import 'support_ops_style.dart';

class SupportWorkToolbar extends StatelessWidget {
  const SupportWorkToolbar({
    required this.search,
    required this.scope,
    required this.onSearch,
    required this.onScope,
    required this.onCreate,
    required this.onRefresh,
    this.lastSync,
    super.key,
  });

  final TextEditingController search;
  final SupportQueueScope scope;
  final ValueChanged<String> onSearch;
  final ValueChanged<SupportQueueScope> onScope;
  final VoidCallback onCreate;
  final VoidCallback? onRefresh;
  final DateTime? lastSync;

  static const _scopes = [
    SupportQueueScope.workInbox,
    SupportQueueScope.mine,
    SupportQueueScope.waiting,
    SupportQueueScope.finished,
  ];

  String _label(SupportQueueScope value) => value == SupportQueueScope.finished
      ? SupportTicketStrings.shortFinished
      : value.label;

  @override
  Widget build(BuildContext context) {
    final sync = lastSync;
    return Container(
      color: SupportOpsColors.cardBg,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  SupportTicketStrings.workTitle,
                  style: AppTextStyles.headingMedium.copyWith(
                    color: SupportOpsColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: sync == null
                    ? SupportTicketStrings.refreshQueue
                    : '${SupportTicketStrings.refreshQueue} · ${SupportTicketStrings.workSyncedAt(SupportTicketUi.dateTimeLabel(sync))}',
                onPressed: onRefresh,
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.refresh_rounded,
                  size: 19,
                  color: SupportOpsColors.inkSecondary,
                ),
              ),
              IconButton(
                key: const Key('create-support-ticket-button'),
                tooltip: SupportTicketStrings.createTicket,
                onPressed: onCreate,
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.add_circle_outline_rounded,
                  size: 20,
                  color: SupportOpsColors.accentDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            key: const Key('support-ticket-search'),
            controller: search,
            onChanged: onSearch,
            style: AppTextStyles.bodySmall.copyWith(
              color: SupportOpsColors.ink,
            ),
            decoration: InputDecoration(
              isDense: true,
              hintText: SupportTicketStrings.workSearchHint,
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 18,
                color: SupportOpsColors.inkMuted,
              ),
              suffixIcon: search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: SupportTicketStrings.clearSearch,
                      onPressed: () {
                        search.clear();
                        onSearch('');
                      },
                      icon: const Icon(Icons.close_rounded, size: 16),
                    ),
              fillColor: SupportOpsColors.workspaceBg,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: PopupMenuButton<SupportQueueScope>(
              key: const Key('support-work-scope'),
              tooltip: SupportTicketStrings.filterWork,
              initialValue: scope,
              onSelected: onScope,
              itemBuilder: (_) => [
                for (final value in _scopes)
                  PopupMenuItem(
                    key: ValueKey('support-queue-${value.name}'),
                    value: value,
                    child: Text(_label(value)),
                  ),
              ],
              child: Container(
                constraints: const BoxConstraints(minHeight: 36),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: SupportOpsColors.accentSoft,
                  borderRadius: AppRadius.sm,
                  border: Border.all(color: SupportOpsColors.accentBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        _label(scope),
                        style: AppTextStyles.labelSmall.copyWith(
                          color: SupportOpsColors.accentDark,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.expand_more_rounded,
                      size: 16,
                      color: SupportOpsColors.accentDark,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
