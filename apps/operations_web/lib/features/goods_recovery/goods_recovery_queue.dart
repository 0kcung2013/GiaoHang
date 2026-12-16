import 'dart:async';

import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support_reviews/twin/review_hud_theme.dart';
import 'goods_recovery_dialog.dart';
import 'goods_recovery_queue_list.dart';
import 'goods_recovery_repository.dart';
import 'goods_recovery_strings.dart';

class GoodsRecoveryQueue extends StatefulWidget {
  const GoodsRecoveryQueue({
    super.key,
    required this.repository,
    required this.filters,
    this.initialFilter,
  });

  final GoodsRecoveryRepository repository;
  final List<GoodsRecoveryQueueFilter> filters;
  final GoodsRecoveryQueueFilter? initialFilter;

  @override
  State<GoodsRecoveryQueue> createState() => _GoodsRecoveryQueueState();
}

class _GoodsRecoveryQueueState extends State<GoodsRecoveryQueue> {
  static const _pageSize = 24;

  late var _filter = widget.initialFilter ?? widget.filters.first;
  late final RealtimeChannel _channel;
  late Future<List<RecoveryRow>> _rows;
  int _page = 0;

  Future<List<RecoveryRow>> _load() => widget.repository.queue(
    filter: _filter,
    offset: _page * _pageSize,
    pageSize: _pageSize,
  );

  void _refresh() {
    if (!mounted) return;
    final rows = _load();
    setState(() {
      _rows = rows;
    });
  }

  @override
  void initState() {
    super.initState();
    _rows = _load();
    _channel = widget.repository.watch(
      'queue:${identityHashCode(this)}',
      _refresh,
    );
  }

  @override
  void dispose() {
    unawaited(widget.repository.client.removeChannel(_channel));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
          child: Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final filter in widget.filters)
                      _FilterPill(
                        label: filter.label,
                        selected: _filter == filter,
                        isDark: isDark,
                        onTap: () {
                          if (_filter == filter) return;
                          _filter = filter;
                          _page = 0;
                          _refresh();
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              IconButton(
                tooltip: GoodsRecoveryStrings.refresh,
                onPressed: _refresh,
                style: isDark
                    ? IconButton.styleFrom(
                        foregroundColor: ReviewHudColors.cyan,
                        backgroundColor: ReviewHudColors.surfaceSubtle,
                        side: const BorderSide(color: ReviewHudColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      )
                    : null,
                icon: const Icon(Icons.refresh_rounded, size: 20),
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<List<RecoveryRow>>(
            future: _rows,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(
                  child: CircularProgressIndicator(
                    color: isDark ? ReviewHudColors.cyan : null,
                  ),
                );
              }
              if (snapshot.hasError) {
                return _QueueFeedback(
                  isDark: isDark,
                  icon: Icons.cloud_off_rounded,
                  iconColor: isDark
                      ? ReviewHudColors.amber
                      : Theme.of(context).colorScheme.error,
                  message: GoodsRecoveryStrings.retry,
                  action: OutlinedButton.icon(
                    onPressed: _refresh,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text(GoodsRecoveryStrings.retry),
                  ),
                );
              }
              final rows = snapshot.data ?? const <RecoveryRow>[];
              final visibleRows = rows.length > _pageSize
                  ? rows.sublist(0, _pageSize)
                  : rows;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: visibleRows.isEmpty
                        ? _QueueFeedback(
                            isDark: isDark,
                            icon: Icons.inventory_2_outlined,
                            iconColor: isDark
                                ? ReviewHudColors.cyan
                                : Theme.of(context).colorScheme.primary,
                            message: GoodsRecoveryStrings.empty,
                          )
                        : Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 0),
                            child: GoodsRecoveryQueueList(
                              rows: visibleRows,
                              onOpen: (orderId) async {
                                await showGoodsRecovery(
                                  context,
                                  widget.repository,
                                  orderId,
                                );
                                _refresh();
                              },
                            ),
                          ),
                  ),
                  if (_page > 0 || rows.length > _pageSize)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(
                            color: isDark
                                ? ReviewHudColors.borderSubtle
                                : Theme.of(context).colorScheme.outlineVariant,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          IconButton(
                            tooltip: GoodsRecoveryStrings.previous,
                            icon: const Icon(Icons.chevron_left),
                            onPressed: _page == 0
                                ? null
                                : () => _goToPage(_page - 1),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              GoodsRecoveryStrings.page(_page + 1),
                              style: AppTextStyles.labelMedium.copyWith(
                                color: isDark
                                    ? ReviewHudColors.textSecondary
                                    : null,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: GoodsRecoveryStrings.next,
                            icon: const Icon(Icons.chevron_right),
                            onPressed: rows.length <= _pageSize
                                ? null
                                : () => _goToPage(_page + 1),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  void _goToPage(int page) {
    _page = page;
    _refresh();
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (!isDark) {
      return ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (value) {
          if (value) onTap();
        },
      );
    }
    return Material(
      color: selected
          ? ReviewHudColors.cyan.withValues(alpha: 0.16)
          : ReviewHudColors.surfaceSubtle,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        hoverColor: ReviewHudColors.surfaceHover,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected
                  ? ReviewHudColors.cyan.withValues(alpha: 0.72)
                  : ReviewHudColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                const Icon(
                  Icons.check_rounded,
                  size: 15,
                  color: ReviewHudColors.cyan,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: AppTextStyles.labelMedium.copyWith(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? ReviewHudColors.cyan
                      : ReviewHudColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QueueFeedback extends StatelessWidget {
  const _QueueFeedback({
    required this.isDark,
    required this.icon,
    required this.iconColor,
    required this.message,
    this.action,
  });

  final bool isDark;
  final IconData icon;
  final Color iconColor;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: isDark ? 0.12 : 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: iconColor.withValues(alpha: isDark ? 0.35 : 0.2),
              ),
            ),
            child: Icon(icon, size: 26, color: iconColor),
          ),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(
              color: isDark
                  ? ReviewHudColors.textSecondary
                  : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          if (action != null) ...[const SizedBox(height: 14), action!],
        ],
      ),
    ),
  );
}
