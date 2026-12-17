import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../support/widgets/support_work_theme.dart';

enum MonitoringWorkspaceMode { incidents, journeys }

abstract final class _MonitoringTabAssets {
  static const interventionAlert =
      'assets/journeys/tab_intervention_alert.webp';
  static const interventionCalm = 'assets/journeys/tab_intervention_calm.webp';
  static const gpsJourney = 'assets/journeys/tab_gps_journey.webp';
}

/// Thanh Top Bar gọn 1 tầng (High-Contrast Light Ops):
/// Trạng thái GPS live + Tiêu đề | 2 tab chính có icon minh họa linh động (Cần xử lý / Hành trình GPS) | Làm mới.
class MonitoringHudHeader extends StatelessWidget {
  const MonitoringHudHeader({
    required this.mode,
    required this.interventionCount,
    required this.archiveCount,
    required this.onModeChanged,
    this.loadingIncidents = false,
    this.loadingArchives = false,
    this.refreshing = false,
    this.onRefresh,
    super.key,
  });

  final MonitoringWorkspaceMode mode;
  final int interventionCount;
  final int archiveCount;
  final ValueChanged<MonitoringWorkspaceMode> onModeChanged;
  final bool loadingIncidents;
  final bool loadingArchives;
  final bool refreshing;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final hasAlert = interventionCount > 0;
    final statusColor = hasAlert
        ? SupportWorkColors.error
        : SupportWorkColors.success;
    final statusBg = hasAlert
        ? SupportWorkColors.errorSoft
        : SupportWorkColors.successSoft;
    final statusBorder = hasAlert
        ? SupportWorkColors.errorBorder
        : SupportWorkColors.successBorder;
    final statusLabel = hasAlert
        ? '$interventionCount CẦN CAN THIỆP'
        : 'GPS ỔN ĐỊNH';

    final brandBlock = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          key: const Key('monitoring-live-status-pill'),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: statusBg,
            borderRadius: SupportWorkRadius.pillBorder,
            border: Border.all(color: statusBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                statusLabel,
                style: SupportWorkText.mono(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: statusColor,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            'Giám sát hành trình',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: SupportWorkText.sans(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: SupportWorkColors.text,
            ),
          ),
        ),
      ],
    );

    final tabStrip = Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: SupportWorkColors.panelElevated,
        borderRadius: SupportWorkRadius.controlBorder,
        border: Border.all(color: SupportWorkColors.border),
      ),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          _TopTabButton(
            key: const Key('monitoring-mode-incidents'),
            assetPath: hasAlert
                ? _MonitoringTabAssets.interventionAlert
                : _MonitoringTabAssets.interventionCalm,
            fallbackIcon: CupertinoIcons.exclamationmark_shield_fill,
            label: 'Cần xử lý',
            count: loadingIncidents ? null : interventionCount,
            urgent: hasAlert,
            selected: mode == MonitoringWorkspaceMode.incidents,
            onTap: () => onModeChanged(MonitoringWorkspaceMode.incidents),
          ),
          _TopTabButton(
            key: const Key('monitoring-mode-journeys'),
            assetPath: _MonitoringTabAssets.gpsJourney,
            fallbackIcon: CupertinoIcons.map_pin_ellipse,
            label: 'Hành trình GPS',
            count: loadingArchives ? null : archiveCount,
            urgent: false,
            selected: mode == MonitoringWorkspaceMode.journeys,
            onTap: () => onModeChanged(MonitoringWorkspaceMode.journeys),
          ),
        ],
      ),
    );

    final refreshButton = onRefresh == null
        ? const SizedBox.shrink()
        : Tooltip(
            message: 'Làm mới dữ liệu giám sát',
            child: Material(
              color: SupportWorkColors.panel,
              borderRadius: SupportWorkRadius.controlBorder,
              child: InkWell(
                key: const Key('monitoring-topbar-refresh'),
                onTap: refreshing ? null : onRefresh,
                borderRadius: SupportWorkRadius.controlBorder,
                hoverColor: SupportWorkColors.panelElevated,
                child: Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: SupportWorkRadius.controlBorder,
                    border: Border.all(color: SupportWorkColors.borderStrong),
                  ),
                  child: Icon(
                    CupertinoIcons.arrow_2_circlepath,
                    size: 15,
                    color: refreshing
                        ? SupportWorkColors.textMuted
                        : SupportWorkColors.textSecondary,
                  ),
                ),
              ),
            ),
          );

    return Container(
      key: const Key('monitoring-top-bar'),
      decoration: const BoxDecoration(
        color: SupportWorkColors.panel,
        border: Border(bottom: BorderSide(color: SupportWorkColors.border)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 860;
          if (wide) {
            return Row(
              children: [
                Expanded(child: brandBlock),
                const SizedBox(width: 12),
                tabStrip,
                const SizedBox(width: 12),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: refreshButton,
                  ),
                ),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: brandBlock),
                  const SizedBox(width: 8),
                  refreshButton,
                ],
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: tabStrip,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TopTabButton extends StatefulWidget {
  const _TopTabButton({
    required this.assetPath,
    required this.fallbackIcon,
    required this.label,
    required this.count,
    required this.urgent,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String assetPath;
  final IconData fallbackIcon;
  final String label;
  final int? count;
  final bool urgent;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_TopTabButton> createState() => _TopTabButtonState();
}

class _TopTabButtonState extends State<_TopTabButton> {
  bool _focused = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final badgeBg = widget.urgent
        ? SupportWorkColors.error
        : widget.selected
        ? SupportWorkColors.cyanSoft
        : SupportWorkColors.panel;
    final badgeFg = widget.urgent
        ? Colors.white
        : widget.selected
        ? SupportWorkColors.cyan
        : SupportWorkColors.textSecondary;
    final fallbackColor = widget.urgent
        ? SupportWorkColors.error
        : widget.selected
        ? SupportWorkColors.cyan
        : SupportWorkColors.textSecondary;
    final lively = widget.selected || _hovered || widget.urgent;

    return Semantics(
      button: true,
      selected: widget.selected,
      child: Material(
        color: widget.selected ? SupportWorkColors.panel : Colors.transparent,
        borderRadius: BorderRadius.circular(7),
        elevation: widget.selected ? 0.6 : 0,
        shadowColor: const Color(0x180F172A),
        child: InkWell(
          onTap: widget.onTap,
          onHover: (v) => setState(() => _hovered = v),
          onFocusChange: (v) => setState(() => _focused = v),
          borderRadius: BorderRadius.circular(7),
          hoverColor: SupportWorkColors.panel.withValues(alpha: 0.72),
          child: AnimatedContainer(
            duration: supportWorkMotion(context, 150),
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(7),
              border: Border.all(
                color: _focused
                    ? SupportWorkColors.cyan
                    : widget.selected
                    ? (widget.urgent
                          ? SupportWorkColors.errorBorder
                          : SupportWorkColors.borderStrong)
                    : Colors.transparent,
                width: _focused ? 1.8 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  scale: _hovered ? 1.12 : (widget.selected ? 1.05 : 0.96),
                  duration: supportWorkMotion(context, 160),
                  curve: Curves.easeOutBack,
                  child: AnimatedOpacity(
                    opacity: lively ? 1.0 : 0.82,
                    duration: supportWorkMotion(context, 140),
                    child: AnimatedSwitcher(
                      duration: supportWorkMotion(context, 180),
                      child: Image.asset(
                        widget.assetPath,
                        key: ValueKey(widget.assetPath),
                        width: 22,
                        height: 22,
                        filterQuality: FilterQuality.medium,
                        errorBuilder: (_, _, _) => Icon(
                          widget.fallbackIcon,
                          size: 16,
                          color: fallbackColor,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  widget.label,
                  style: SupportWorkText.sans(
                    fontSize: 13,
                    fontWeight: widget.selected
                        ? FontWeight.w700
                        : FontWeight.w600,
                    color: widget.selected
                        ? SupportWorkColors.text
                        : SupportWorkColors.textSecondary,
                  ),
                ),
                if (widget.count != null) ...[
                  const SizedBox(width: 7),
                  Container(
                    height: 20,
                    constraints: const BoxConstraints(minWidth: 22),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: SupportWorkRadius.pillBorder,
                      border: widget.urgent
                          ? null
                          : Border.all(
                              color: widget.selected
                                  ? SupportWorkColors.cyanBorder
                                  : SupportWorkColors.border,
                            ),
                    ),
                    child: Text(
                      '${widget.count}',
                      style: SupportWorkText.mono(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: badgeFg,
                        height: 1.0,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Khung skeleton gọn gàng cho trạng thái đang tải (không dùng spinner lớn).
class MonitoringSkeletonList extends StatelessWidget {
  const MonitoringSkeletonList({
    this.count = 5,
    this.shrinkWrap = false,
    super.key,
  });

  final int count;
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: 'Đang tải dữ liệu giám sát',
    child: ListView.separated(
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
      padding: const EdgeInsets.all(8),
      itemCount: count,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, index) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: SupportWorkColors.panel,
          borderRadius: SupportWorkRadius.controlBorder,
          border: Border.all(color: SupportWorkColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SkeletonBar(width: index.isEven ? 180 : 150, height: 13),
            const SizedBox(height: 8),
            Row(
              children: [
                const _SkeletonBar(width: 84, height: 11),
                const Spacer(),
                _SkeletonBar(width: index.isEven ? 70 : 56, height: 16),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _SkeletonBar extends StatelessWidget {
  const _SkeletonBar({required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: SupportWorkColors.panelElevated,
      borderRadius: BorderRadius.circular(4),
    ),
  );
}
