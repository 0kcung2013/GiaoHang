import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../models/system_announcement.dart';
import '../system_announcement_strings.dart';
import 'system_announcement_panel.dart';

class SystemAnnouncementHistory extends StatelessWidget {
  const SystemAnnouncementHistory({
    super.key,
    required this.items,
    required this.loading,
    required this.failed,
    required this.hasMore,
    required this.onRefresh,
    required this.onLoadMore,
  });

  final List<SystemAnnouncement> items;
  final bool loading;
  final bool failed;
  final bool hasMore;
  final VoidCallback onRefresh;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    return SystemAnnouncementPanel(
      title: SystemAnnouncementStrings.history,
      action: IconButton(
        tooltip: SystemAnnouncementStrings.refresh,
        onPressed: loading ? null : onRefresh,
        icon: const Icon(Icons.refresh_rounded),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (loading) const LinearProgressIndicator(),
          if (items.isEmpty && !loading && !failed)
            Text(
              SystemAnnouncementStrings.empty,
              style: AppTextStyles.bodyMedium,
            ),
          for (final item in items) ...[
            const Divider(height: 1, color: SoftMinimalismColors.outline),
            _HistoryEntry(key: ValueKey(item.sequence), item: item),
          ],
          if (failed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Wrap(
                spacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    SystemAnnouncementStrings.loadFailed,
                    style: AppTextStyles.bodyMedium,
                  ),
                  TextButton(
                    onPressed: onRefresh,
                    child: const Text(SystemAnnouncementStrings.retry),
                  ),
                ],
              ),
            )
          else if (hasMore)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: loading ? null : onLoadMore,
                child: const Text(SystemAnnouncementStrings.more),
              ),
            ),
        ],
      ),
    );
  }
}

class _HistoryEntry extends StatelessWidget {
  const _HistoryEntry({super.key, required this.item});

  final SystemAnnouncement item;

  @override
  Widget build(BuildContext context) {
    final date = item.createdAt.toLocal();
    final localization = MaterialLocalizations.of(context);
    final dateLabel = localization.formatShortDate(date);
    final timeLabel = localization.formatTimeOfDay(
      TimeOfDay.fromDateTime(date),
      alwaysUse24HourFormat: true,
    );
    final metaStyle = AppTextStyles.bodySmall.copyWith(
      color: SoftMinimalismColors.muted,
    );
    return ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      childrenPadding: const EdgeInsets.only(bottom: AppSpacing.lg),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      shape: const Border(),
      collapsedShape: const Border(),
      title: Text(item.title, style: AppTextStyles.labelLarge),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: SoftMinimalismColors.tint,
                  borderRadius: AppRadius.full,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  child: Text(
                    item.target.label,
                    style: AppTextStyles.labelSmall,
                  ),
                ),
              ),
              Text(
                SystemAnnouncementStrings.recipients(item.recipientCount),
                style: metaStyle,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text('${item.senderName} · ${item.senderRole}', style: metaStyle),
          Text('$dateLabel · $timeLabel', style: metaStyle),
        ],
      ),
      children: [SelectableText(item.body, style: AppTextStyles.bodyMedium)],
    );
  }
}
