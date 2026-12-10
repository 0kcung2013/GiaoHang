import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_work_theme.dart';
import '../models/system_announcement.dart';
import '../system_announcement_strings.dart';
import 'system_announcement_hud.dart';
import 'system_announcement_panel.dart';

class SystemAnnouncementHistory extends StatefulWidget {
  const SystemAnnouncementHistory({
    super.key,
    required this.items,
    required this.loading,
    required this.failed,
    required this.hasMore,
    required this.onRefresh,
    required this.onLoadMore,
    this.onReuse,
  });

  final List<SystemAnnouncement> items;
  final bool loading;
  final bool failed;
  final bool hasMore;
  final VoidCallback onRefresh;
  final VoidCallback onLoadMore;
  final ValueChanged<SystemAnnouncement>? onReuse;

  @override
  State<SystemAnnouncementHistory> createState() =>
      _SystemAnnouncementHistoryState();
}

class _SystemAnnouncementHistoryState extends State<SystemAnnouncementHistory> {
  final _search = TextEditingController();
  AnnouncementTarget? _targetFilter;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<SystemAnnouncement> get _filteredItems {
    final normalized = _query.trim().toLowerCase();
    return widget.items.where((item) {
      if (_targetFilter != null && item.target != _targetFilter) return false;
      if (normalized.isEmpty) return true;
      return item.title.toLowerCase().contains(normalized) ||
          item.body.toLowerCase().contains(normalized) ||
          item.senderName.toLowerCase().contains(normalized);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredItems;
    final customerCount = widget.items
        .where((item) => item.target == AnnouncementTarget.customer)
        .length;
    final driverCount = widget.items
        .where((item) => item.target == AnnouncementTarget.driver)
        .length;
    final bothCount = widget.items
        .where((item) => item.target == AnnouncementTarget.all)
        .length;

    final customerPalette = announcementTargetPalette(
      AnnouncementTarget.customer,
    );
    final driverPalette = announcementTargetPalette(AnnouncementTarget.driver);
    final allPalette = announcementTargetPalette(AnnouncementTarget.all);

    return SystemAnnouncementPanel(
      title: SystemAnnouncementStrings.history,
      subtitle: widget.items.isEmpty
          ? null
          : 'Đang hiển thị ${filtered.length}/${widget.items.length} thông báo đã phát',
      action: IconButton(
        tooltip: SystemAnnouncementStrings.refresh,
        onPressed: widget.loading ? null : widget.onRefresh,
        color: SupportWorkColors.textSecondary,
        icon: const Icon(Icons.refresh_rounded),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.items.isNotEmpty) ...[
            TextField(
              key: const Key('announcement-history-search'),
              controller: _search,
              onChanged: (value) => setState(() => _query = value),
              style: SupportWorkText.sans(
                fontSize: 13,
                color: SupportWorkColors.text,
              ),
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Tìm tiêu đề, nội dung hoặc người gửi...',
                hintStyle: SupportWorkText.sans(
                  fontSize: 13,
                  color: SupportWorkColors.textMuted,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 18,
                  color: SupportWorkColors.textMuted,
                ),
                filled: true,
                fillColor: SupportWorkColors.bgPage,
                border: const OutlineInputBorder(
                  borderRadius: SupportWorkRadius.controlBorder,
                  borderSide: BorderSide(color: SupportWorkColors.borderStrong),
                ),
                enabledBorder: const OutlineInputBorder(
                  borderRadius: SupportWorkRadius.controlBorder,
                  borderSide: BorderSide(color: SupportWorkColors.borderStrong),
                ),
                focusedBorder: const OutlineInputBorder(
                  borderRadius: SupportWorkRadius.controlBorder,
                  borderSide: BorderSide(
                    color: SupportWorkColors.cyan,
                    width: 1.5,
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _HistoryFilterChip(
                  label: 'Tất cả · ${widget.items.length}',
                  selected: _targetFilter == null,
                  foreground: SupportWorkColors.cyan,
                  background: SupportWorkColors.cyanSoft,
                  border: SupportWorkColors.cyanBorder,
                  onTap: () => setState(() => _targetFilter = null),
                ),
                _HistoryFilterChip(
                  label: 'Khách hàng · $customerCount',
                  selected: _targetFilter == AnnouncementTarget.customer,
                  foreground: customerPalette.fg,
                  background: customerPalette.bg,
                  border: customerPalette.border,
                  onTap: () => setState(
                    () => _targetFilter =
                        _targetFilter == AnnouncementTarget.customer
                        ? null
                        : AnnouncementTarget.customer,
                  ),
                ),
                _HistoryFilterChip(
                  label: 'Tài xế · $driverCount',
                  selected: _targetFilter == AnnouncementTarget.driver,
                  foreground: driverPalette.fg,
                  background: driverPalette.bg,
                  border: driverPalette.border,
                  onTap: () => setState(
                    () => _targetFilter =
                        _targetFilter == AnnouncementTarget.driver
                        ? null
                        : AnnouncementTarget.driver,
                  ),
                ),
                _HistoryFilterChip(
                  label: 'Cả hai · $bothCount',
                  selected: _targetFilter == AnnouncementTarget.all,
                  foreground: allPalette.fg,
                  background: allPalette.bg,
                  border: allPalette.border,
                  onTap: () => setState(
                    () =>
                        _targetFilter = _targetFilter == AnnouncementTarget.all
                        ? null
                        : AnnouncementTarget.all,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          if (widget.loading)
            const LinearProgressIndicator(
              minHeight: 2,
              color: SupportWorkColors.cyan,
              backgroundColor: SupportWorkColors.cyanSoft,
            ),
          if (widget.items.isEmpty && !widget.loading && !widget.failed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Text(
                SystemAnnouncementStrings.empty,
                style: SupportWorkText.sans(
                  fontSize: 13.5,
                  color: SupportWorkColors.textSecondary,
                ),
              ),
            )
          else if (filtered.isEmpty && !widget.loading && !widget.failed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Text(
                'Không có thông báo phù hợp bộ lọc.',
                style: SupportWorkText.sans(
                  fontSize: 13.5,
                  color: SupportWorkColors.textSecondary,
                ),
              ),
            ),
          for (final item in filtered)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _HistoryEntry(
                key: ValueKey(item.sequence),
                item: item,
                onReuse: widget.onReuse,
              ),
            ),
          if (widget.failed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Wrap(
                spacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    SystemAnnouncementStrings.loadFailed,
                    style: SupportWorkText.sans(
                      fontSize: 13.5,
                      color: SupportWorkColors.error,
                    ),
                  ),
                  TextButton(
                    onPressed: widget.onRefresh,
                    child: const Text(SystemAnnouncementStrings.retry),
                  ),
                ],
              ),
            )
          else if (widget.hasMore)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: widget.loading ? null : widget.onLoadMore,
                child: const Text(SystemAnnouncementStrings.more),
              ),
            ),
        ],
      ),
    );
  }
}

class _HistoryFilterChip extends StatelessWidget {
  const _HistoryFilterChip({
    required this.label,
    required this.selected,
    required this.foreground,
    required this.background,
    required this.border,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color foreground;
  final Color background;
  final Color border;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? background : SupportWorkColors.panel,
    borderRadius: SupportWorkRadius.pillBorder,
    child: InkWell(
      onTap: onTap,
      borderRadius: SupportWorkRadius.pillBorder,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: SupportWorkRadius.pillBorder,
          border: Border.all(color: selected ? border : SupportWorkColors.border),
        ),
        child: Text(
          label,
          style: SupportWorkText.sans(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? foreground : SupportWorkColors.textSecondary,
          ),
        ),
      ),
    ),
  );
}

class _HistoryEntry extends StatelessWidget {
  const _HistoryEntry({super.key, required this.item, this.onReuse});

  final SystemAnnouncement item;
  final ValueChanged<SystemAnnouncement>? onReuse;

  @override
  Widget build(BuildContext context) {
    final palette = announcementTargetPalette(item.target);
    final date = item.createdAt.toLocal();
    final localization = MaterialLocalizations.of(context);
    final dateLabel = localization.formatShortDate(date);
    final timeLabel = localization.formatTimeOfDay(
      TimeOfDay.fromDateTime(date),
      alwaysUse24HourFormat: true,
    );
    final metaStyle = SupportWorkText.sans(
      fontSize: 12,
      color: SupportWorkColors.textMuted,
    );

    return Container(
      decoration: BoxDecoration(
        color: SupportWorkColors.bgPage,
        borderRadius: SupportWorkRadius.controlBorder,
        border: Border.all(color: SupportWorkColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        iconColor: SupportWorkColors.cyan,
        collapsedIconColor: SupportWorkColors.textMuted,
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text(
          item.title,
          style: SupportWorkText.sans(
            fontSize: 13.5,
            color: SupportWorkColors.text,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SupportWorkTag(
                    label: item.target.label,
                    foreground: palette.fg,
                    background: palette.bg,
                    border: palette.border,
                  ),
                  Text(
                    SystemAnnouncementStrings.recipients(item.recipientCount),
                    style: SupportWorkText.sans(
                      fontSize: 12,
                      color: SupportWorkColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${item.senderName} · ${item.senderRole} · $dateLabel · $timeLabel',
                style: metaStyle,
              ),
            ],
          ),
        ),
        children: [
          const Divider(height: 16, color: SupportWorkColors.border),
          SelectableText(
            item.body,
            style: SupportWorkText.sans(
              fontSize: 13.5,
              color: SupportWorkColors.textSecondary,
              height: 1.5,
            ),
          ),
          if (onReuse != null) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => onReuse!(item),
                style: TextButton.styleFrom(
                  foregroundColor: SupportWorkColors.cyan,
                ),
                icon: const Icon(Icons.copy_all_rounded, size: 16),
                label: const Text('Soạn lại từ mẫu này'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
