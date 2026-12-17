import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/support_ticket_strings.dart';
import 'support_work_theme.dart';

/// Giữ hội thoại có đủ chỗ; màn hình ngắn cuộn cả hồ sơ.
class SupportTicketWorkspace extends StatefulWidget {
  const SupportTicketWorkspace({
    required this.header,
    required this.alerts,
    required this.chat,
    required this.contextPanel,
    required this.actions,
    required this.showContext,
    required this.onContextChanged,
    this.workQueue = false,
    this.desktopSplitBreakpoint = 760.0,
    this.hideChatColumn = false,
    this.chatHeaderExtra,
    super.key,
  });
  final Widget header;
  final List<Widget> alerts;
  final Widget chat;
  final Widget contextPanel;
  final Widget actions;
  final bool showContext;
  final ValueChanged<bool> onContextChanged;
  final bool workQueue;
  final double desktopSplitBreakpoint;
  final bool hideChatColumn;
  final Widget? chatHeaderExtra;

  @override
  State<SupportTicketWorkspace> createState() => _SupportTicketWorkspaceState();
}

class _SupportTicketWorkspaceState extends State<SupportTicketWorkspace> {
  final _scrollController = ScrollController();
  late bool _contextOpened = widget.showContext;

  @override
  void didUpdateWidget(covariant SupportTicketWorkspace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.showContext && widget.showContext) {
      _contextOpened = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scrollController.hasClients) {
          _scrollController.jumpTo(0);
        }
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.workQueue) {
      if (widget.hideChatColumn) {
        return ColoredBox(
          color: SupportWorkColors.bgPage,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              widget.header,
              ...widget.alerts,
              Expanded(child: widget.contextPanel),
            ],
          ),
        );
      }
      return LayoutBuilder(
        builder: (context, constraints) {
          final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
          // Dưới 1100px (detail < 760px khi có cột trái) cột tra cứu thành lớp phủ bên phải.
          final splitDesktop =
              constraints.maxWidth >= widget.desktopSplitBreakpoint * scale;
          final chatWidth = (constraints.maxWidth * 0.36).clamp(340.0, 410.0);
          final showSideBySide = splitDesktop && widget.showContext;
          final showOverlay = !splitDesktop && widget.showContext;
          final overlayWidth = math.min(380.0, constraints.maxWidth);

          final chatPanel = DecoratedBox(
            decoration: BoxDecoration(
              color: SupportWorkColors.panel,
              border: showSideBySide
                  ? const Border(
                      left: BorderSide(color: SupportWorkColors.border),
                    )
                  : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showSideBySide)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: const BoxDecoration(
                      color: SupportWorkColors.panel,
                      border: Border(
                        bottom: BorderSide(color: SupportWorkColors.border),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          CupertinoIcons.chat_bubble_2,
                          size: 15,
                          color: SupportWorkColors.textSecondary,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          'Trao đổi trực tiếp',
                          style: SupportWorkText.sans(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: SupportWorkColors.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (widget.chatHeaderExtra != null) widget.chatHeaderExtra!,
                Expanded(child: widget.chat),
              ],
            ),
          );

          final lookupPanel = DecoratedBox(
            decoration: BoxDecoration(
              color: SupportWorkColors.bgPage,
              border: showOverlay
                  ? const Border(
                      left: BorderSide(color: SupportWorkColors.borderStrong),
                    )
                  : null,
              boxShadow: showOverlay
                  ? const [
                      BoxShadow(
                        color: Color(0x1F0F172A),
                        blurRadius: 24,
                        offset: Offset(-6, 0),
                      ),
                    ]
                  : null,
            ),
            child: widget.contextPanel,
          );

          return ColoredBox(
            color: SupportWorkColors.bgPage,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                widget.header,
                ...widget.alerts,
                Expanded(
                  child: Stack(
                    children: [
                      Positioned(
                        key: const ValueKey('work-chat-slot'),
                        top: 0,
                        bottom: 0,
                        right: 0,
                        left: showSideBySide ? null : 0,
                        width: showSideBySide ? chatWidth : null,
                        child: chatPanel,
                      ),
                      if (showOverlay)
                        Positioned.fill(
                          key: const ValueKey('work-lookup-scrim'),
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => widget.onContextChanged(false),
                            child: const ColoredBox(color: Color(0x4D0F172A)),
                          ),
                        ),
                      if (_contextOpened)
                        Positioned(
                          key: const ValueKey('work-lookup-slot'),
                          top: 0,
                          bottom: 0,
                          left: showSideBySide ? 0 : null,
                          right: showSideBySide ? chatWidth : 0,
                          width: showSideBySide ? null : overlayWidth,
                          child: Visibility(
                            visible: widget.showContext,
                            maintainState: true,
                            child: lookupPanel,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      );
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dividerColor = isDark ? ReviewHudColors.border : AppColors.border;
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final short = constraints.maxHeight < 560 * scale;
        final pane = LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 800 * scale) {
              return Row(
                children: [
                  Expanded(child: widget.chat),
                  VerticalDivider(width: 1, color: dividerColor),
                  SizedBox(
                    width:
                        (constraints.maxWidth * .30).clamp(292.0, 360.0) *
                        scale.clamp(1.0, 1.2),
                    child: widget.contextPanel,
                  ),
                ],
              );
            }
            return Column(
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    _tab(
                      context,
                      SupportTicketStrings.conversation,
                      Icons.forum_outlined,
                      false,
                    ),
                    _tab(
                      context,
                      SupportTicketStrings.caseInfo,
                      Icons.inventory_2_outlined,
                      true,
                    ),
                  ],
                ),
                Divider(height: 1, color: dividerColor),
                Expanded(
                  child: IndexedStack(
                    index: widget.showContext ? 1 : 0,
                    children: [widget.chat, widget.contextPanel],
                  ),
                ),
              ],
            );
          },
        );
        final content = Column(
          children: [
            widget.header,
            ...widget.alerts,
            if (short)
              SizedBox(height: 420, child: pane)
            else
              Expanded(child: pane),
            widget.actions,
          ],
        );
        return short
            ? SingleChildScrollView(
                controller: _scrollController,
                child: content,
              )
            : content;
      },
    );
  }

  Widget _tab(
    BuildContext context,
    String label,
    IconData icon,
    bool contextSelected,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selected = widget.showContext == contextSelected;
    return Semantics(
      selected: selected,
      child: TextButton.icon(
        onPressed: () {
          FocusScope.of(context).unfocus();
          widget.onContextChanged(contextSelected);
        },
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          backgroundColor: selected
              ? (isDark
                    ? ReviewHudColors.cyan.withValues(alpha: 0.16)
                    : AppColors.accentLight)
              : Colors.transparent,
          foregroundColor: selected
              ? (isDark ? ReviewHudColors.cyan : AppColors.accent)
              : (isDark
                    ? ReviewHudColors.textSecondary
                    : AppColors.textSecondary),
          textStyle: AppTextStyles.labelMedium,
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.md),
        ),
        icon: Icon(icon),
        label: Text(label),
      ),
    );
  }
}
