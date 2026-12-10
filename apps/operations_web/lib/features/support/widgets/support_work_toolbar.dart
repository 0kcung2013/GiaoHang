import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../constants/support_ticket_strings.dart';
import '../models/support_queue_scope.dart';
import '../utils/support_ticket_ui.dart';
import 'support_work_filter_menu.dart';
import 'support_work_hud.dart';
import 'support_work_theme.dart';

class SupportWorkToolbar extends StatefulWidget {
  const SupportWorkToolbar({
    required this.search,
    required this.scope,
    required this.onSearch,
    required this.onScope,
    required this.onCreate,
    required this.onRefresh,
    required this.sampleAction,
    this.filter = SupportWorkFilter.all,
    this.filterCounts = const {},
    this.onFilter,
    this.onOverview,
    this.onAcceptNext,
    this.acceptingNext = false,
    this.lastSync,
    this.showHeader = true,
    super.key,
  });

  final TextEditingController search;
  final SupportQueueScope scope;
  final ValueChanged<String> onSearch;
  final ValueChanged<SupportQueueScope> onScope;
  final VoidCallback onCreate;
  final VoidCallback? onRefresh;
  final Widget? sampleAction;
  final SupportWorkFilter filter;
  final Map<SupportWorkFilter, int> filterCounts;
  final ValueChanged<SupportWorkFilter>? onFilter;
  final VoidCallback? onOverview;
  final VoidCallback? onAcceptNext;
  final bool acceptingNext;
  final DateTime? lastSync;
  final bool showHeader;

  @override
  State<SupportWorkToolbar> createState() => _SupportWorkToolbarState();
}

class _SupportWorkToolbarState extends State<SupportWorkToolbar> {
  final _searchFocus = FocusNode();
  bool _searchFocused = false;

  static const _scopes = [
    SupportQueueScope.workInbox,
    SupportQueueScope.mine,
    SupportQueueScope.waiting,
    SupportQueueScope.finished,
  ];

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (mounted && _searchFocused != _searchFocus.hasFocus) {
      setState(() => _searchFocused = _searchFocus.hasFocus);
    }
  }

  @override
  void dispose() {
    _searchFocus
      ..removeListener(_onFocusChange)
      ..dispose();
    super.dispose();
  }

  String _label(SupportQueueScope value) => value == SupportQueueScope.finished
      ? SupportTicketStrings.shortFinished
      : value.label;

  @override
  Widget build(BuildContext context) {
    final sync = widget.lastSync;
    return Container(
      decoration: const BoxDecoration(
        color: SupportWorkColors.panel,
        border: Border(bottom: BorderSide(color: SupportWorkColors.border)),
      ),
      padding: EdgeInsets.fromLTRB(14, widget.showHeader ? 14 : 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.showHeader) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    SupportTicketStrings.workTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SupportWorkText.sans(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: SupportWorkColors.text,
                    ),
                  ),
                ),
                if (widget.onOverview != null) ...[
                  _OverviewButton(onPressed: widget.onOverview!),
                  const SizedBox(width: 4),
                ],
                _SquareHudIconButton(
                  tooltip: sync == null
                      ? SupportTicketStrings.refreshQueue
                      : '${SupportTicketStrings.refreshQueue} · ${SupportTicketStrings.workSyncedAt(SupportTicketUi.dateTimeLabel(sync))}',
                  onPressed: widget.onRefresh,
                  icon: CupertinoIcons.arrow_2_circlepath,
                ),
                const SizedBox(width: 4),
                _SquareHudIconButton(
                  buttonKey: const Key('create-support-ticket-button'),
                  tooltip: SupportTicketStrings.createTicket,
                  onPressed: widget.onCreate,
                  icon: CupertinoIcons.plus,
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            key: const Key('support-ticket-search'),
            focusNode: _searchFocus,
            controller: widget.search,
            onChanged: widget.onSearch,
            style: SupportWorkText.sans(
              fontSize: 13.5,
              color: SupportWorkColors.text,
            ),
            decoration: InputDecoration(
              isDense: true,
              hintText: SupportTicketStrings.workSearchHint,
              hintStyle: SupportWorkText.sans(
                fontSize: 13,
                color: SupportWorkColors.textMuted,
              ),
              prefixIcon: Icon(
                CupertinoIcons.search,
                size: 15,
                color: _searchFocused
                    ? SupportWorkColors.cyan
                    : SupportWorkColors.textMuted,
              ),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 36,
                minHeight: 38,
              ),
              suffixIcon: widget.search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: SupportTicketStrings.clearSearch,
                      onPressed: () {
                        widget.search.clear();
                        widget.onSearch('');
                      },
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        CupertinoIcons.xmark_circle_fill,
                        size: 15,
                        color: SupportWorkColors.textMuted,
                      ),
                    ),
              filled: true,
              fillColor: SupportWorkColors.bgPage,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 10,
              ),
              border: const OutlineInputBorder(
                borderRadius: SupportWorkRadius.controlBorder,
                borderSide: BorderSide(color: SupportWorkColors.border),
              ),
              enabledBorder: const OutlineInputBorder(
                borderRadius: SupportWorkRadius.controlBorder,
                borderSide: BorderSide(color: SupportWorkColors.border),
              ),
              focusedBorder: const OutlineInputBorder(
                borderRadius: SupportWorkRadius.controlBorder,
                borderSide: BorderSide(
                  color: SupportWorkColors.cyan,
                  width: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              PopupMenuButton<SupportQueueScope>(
                key: const Key('support-work-scope'),
                tooltip: SupportTicketStrings.filterWork,
                initialValue: widget.scope,
                onSelected: widget.onScope,
                offset: const Offset(0, 36),
                itemBuilder: (_) => [
                  for (final value in _scopes)
                    PopupMenuItem(
                      key: ValueKey('support-queue-${value.name}'),
                      value: value,
                      height: 38,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _label(value),
                              style: SupportWorkText.sans(
                                fontSize: 13.5,
                                color: value == widget.scope
                                    ? SupportWorkColors.cyan
                                    : SupportWorkColors.text,
                                fontWeight: value == widget.scope
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                          if (value == widget.scope)
                            const Icon(
                              CupertinoIcons.checkmark,
                              size: 14,
                              color: SupportWorkColors.cyan,
                            ),
                        ],
                      ),
                    ),
                ],
                child: Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: SupportWorkColors.panelElevated,
                    borderRadius: SupportWorkRadius.controlBorder,
                    border: Border.all(color: SupportWorkColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _label(widget.scope),
                        style: SupportWorkText.sans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: SupportWorkColors.text,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        CupertinoIcons.chevron_down,
                        size: 12,
                        color: SupportWorkColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
              if (widget.onFilter != null)
                SupportWorkFilterMenu<SupportWorkFilter>(
                  items: SupportWorkFilter.values,
                  selected: widget.filter,
                  onSelected: widget.onFilter!,
                  labelFor: (item) => item.label,
                  counts: widget.filterCounts,
                ),
              if (widget.filter != SupportWorkFilter.all)
                SupportWorkTag(
                  label: widget.filter.label,
                  foreground: SupportWorkColors.cyan,
                  background: SupportWorkColors.cyanSoft,
                ),
              ?widget.sampleAction,
            ],
          ),
          if (widget.onAcceptNext != null || widget.acceptingNext) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const Key('support-accept-next-ticket'),
              onPressed: widget.acceptingNext ? null : widget.onAcceptNext,
              style: ButtonStyle(
                minimumSize: WidgetStateProperty.all(
                  const Size(double.infinity, 38),
                ),
                backgroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.hovered)) {
                    return SupportWorkColors.cyan.withValues(alpha: 0.18);
                  }
                  return SupportWorkColors.cyanSoft;
                }),
                foregroundColor: WidgetStateProperty.all(
                  SupportWorkColors.cyan,
                ),
                side: supportWorkFocusSide(
                  SupportWorkColors.cyanBorder,
                  hoverColor: SupportWorkColors.cyan,
                ),
                shape: WidgetStateProperty.all(
                  const RoundedRectangleBorder(
                    borderRadius: SupportWorkRadius.controlBorder,
                  ),
                ),
                textStyle: WidgetStateProperty.all(
                  SupportWorkText.sans(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: SupportWorkColors.cyan,
                  ),
                ),
              ),
              icon: const Icon(
                CupertinoIcons.person_badge_plus,
                size: 15,
                color: SupportWorkColors.cyan,
              ),
              label: const Text(SupportTicketStrings.acceptNextCase),
            ),
          ],
        ],
      ),
    );
  }
}

class _OverviewButton extends StatelessWidget {
  const _OverviewButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: onPressed,
    style: ButtonStyle(
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.hovered)
            ? SupportWorkColors.text
            : SupportWorkColors.textSecondary,
      ),
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.hovered)
            ? SupportWorkColors.panelElevated
            : Colors.transparent,
      ),
      side: supportWorkFocusSide(Colors.transparent),
      minimumSize: WidgetStateProperty.all(const Size(0, 32)),
      padding: WidgetStateProperty.all(
        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
      shape: WidgetStateProperty.all(
        const RoundedRectangleBorder(
          borderRadius: SupportWorkRadius.controlBorder,
        ),
      ),
      textStyle: WidgetStateProperty.all(
        SupportWorkText.sans(fontSize: 12.5, fontWeight: FontWeight.w600),
      ),
    ),
    icon: const Icon(
      CupertinoIcons.square_grid_2x2,
      size: 14,
      color: SupportWorkColors.textSecondary,
    ),
    label: const Text(SupportTicketStrings.workOverview),
  );
}

class _SquareHudIconButton extends StatefulWidget {
  const _SquareHudIconButton({
    required this.tooltip,
    required this.onPressed,
    required this.icon,
    this.buttonKey,
  });

  final String tooltip;
  final VoidCallback? onPressed;
  final IconData icon;
  final Key? buttonKey;

  @override
  State<_SquareHudIconButton> createState() => _SquareHudIconButtonState();
}

class _SquareHudIconButtonState extends State<_SquareHudIconButton> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final highlight = enabled && (_hovered || _focused);
    return Tooltip(
      message: widget.tooltip,
      child: Material(
        key: widget.buttonKey,
        color: highlight ? SupportWorkColors.panelElevated : Colors.transparent,
        borderRadius: SupportWorkRadius.controlBorder,
        child: InkWell(
          onTap: widget.onPressed,
          onHover: (value) => setState(() => _hovered = value),
          onFocusChange: (value) => setState(() => _focused = value),
          borderRadius: SupportWorkRadius.controlBorder,
          child: Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: SupportWorkRadius.controlBorder,
              border: _focused
                  ? Border.all(color: SupportWorkColors.cyan, width: 2)
                  : null,
            ),
            child: Icon(
              widget.icon,
              size: 16,
              color: !enabled
                  ? SupportWorkColors.textMuted
                  : highlight
                  ? SupportWorkColors.text
                  : SupportWorkColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
