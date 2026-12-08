import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../support/widgets/support_work_theme.dart';
import 'monitoring_iso_radar_banner.dart';

enum MonitoringWorkspaceMode { incidents, journeys }

/// Thanh KPI 4 ô nhỏ gọn + thanh chuyển chế độ (Sự cố giám sát | Hành trình GPS).
class MonitoringHudHeader extends StatelessWidget {
  const MonitoringHudHeader({
    required this.mode,
    required this.onModeChanged,
    required this.interventionCount,
    required this.trackingCount,
    required this.automaticCount,
    required this.archiveCount,
    this.loadingIncidents = false,
    this.loadingArchives = false,
    this.activeKpi,
    this.onTapIntervention,
    this.onTapTracking,
    this.onTapAutomatic,
    this.onTapArchives,
    super.key,
  });

  final MonitoringWorkspaceMode mode;
  final ValueChanged<MonitoringWorkspaceMode> onModeChanged;
  final int interventionCount;
  final int trackingCount;
  final int automaticCount;
  final int archiveCount;
  final bool loadingIncidents;
  final bool loadingArchives;
  final String? activeKpi;
  final VoidCallback? onTapIntervention;
  final VoidCallback? onTapTracking;
  final VoidCallback? onTapAutomatic;
  final VoidCallback? onTapArchives;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final narrow = constraints.maxWidth < 720;
      final veryShort = MediaQuery.sizeOf(context).height < 620;
      final cards = [
        _MonitoringKpiTile(
          key: const Key('monitoring-kpi-intervention'),
          icon: CupertinoIcons.exclamationmark_shield_fill,
          label: 'Cần can thiệp',
          value: loadingIncidents ? null : '$interventionCount',
          danger: interventionCount > 0,
          selected: activeKpi == 'intervention',
          compact: narrow || veryShort,
          onTap: onTapIntervention,
        ),
        _MonitoringKpiTile(
          key: const Key('monitoring-kpi-tracking'),
          icon: CupertinoIcons.eye_fill,
          label: 'Đang theo dõi',
          value: loadingIncidents ? null : '$trackingCount',
          selected: activeKpi == 'tracking',
          compact: narrow || veryShort,
          onTap: onTapTracking,
        ),
        _MonitoringKpiTile(
          key: const Key('monitoring-kpi-automatic'),
          icon: CupertinoIcons.arrow_2_circlepath_circle_fill,
          label: 'Thu hồi tự động',
          value: loadingIncidents ? null : '$automaticCount',
          selected: activeKpi == 'automatic',
          compact: narrow || veryShort,
          onTap: onTapAutomatic,
        ),
        _MonitoringKpiTile(
          key: const Key('monitoring-kpi-archives'),
          icon: CupertinoIcons.map_pin_ellipse,
          label: 'Hành trình GPS 14 ngày',
          value: loadingArchives ? null : '$archiveCount',
          selected: activeKpi == 'archives',
          compact: narrow || veryShort,
          onTap: onTapArchives,
        ),
      ];

      final Widget kpiBar;
      if (narrow && veryShort) {
        kpiBar = SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                SizedBox(width: 152, child: cards[i]),
              ],
            ],
          ),
        );
      } else if (narrow) {
        kpiBar = Column(
          children: [
            Row(
              children: [
                Expanded(child: cards[0]),
                const SizedBox(width: 8),
                Expanded(child: cards[1]),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: cards[2]),
                const SizedBox(width: 8),
                Expanded(child: cards[3]),
              ],
            ),
          ],
        );
      } else {
        kpiBar = Row(
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(child: cards[i]),
            ],
          ],
        );
      }

      final showBanner = !veryShort && constraints.maxWidth >= 720;

      return Padding(
        padding: EdgeInsets.fromLTRB(10, veryShort ? 6 : 10, 10, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showBanner) ...[
              MonitoringIsoRadarBanner(
                mode: mode,
                interventionCount: interventionCount,
                trackingCount: trackingCount,
                automaticCount: automaticCount,
                archiveCount: archiveCount,
              ),
              const SizedBox(height: 10),
            ],
            kpiBar,
            SizedBox(height: veryShort ? 6 : 10),
            Align(
              alignment: Alignment.centerLeft,
              child: _ModeSegmentedControl(
                mode: mode,
                onChanged: onModeChanged,
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _MonitoringKpiTile extends StatefulWidget {
  const _MonitoringKpiTile({
    required this.icon,
    required this.label,
    required this.value,
    this.danger = false,
    this.selected = false,
    this.compact = false,
    this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final String? value;
  final bool danger;
  final bool selected;
  final bool compact;
  final VoidCallback? onTap;

  @override
  State<_MonitoringKpiTile> createState() => _MonitoringKpiTileState();
}

class _MonitoringKpiTileState extends State<_MonitoringKpiTile> {
  bool _focused = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tone = widget.danger
        ? SupportWorkColors.error
        : SupportWorkColors.cyan;
    final borderColor = _focused
        ? SupportWorkColors.cyan
        : widget.danger
        ? SupportWorkColors.errorBorder
        : widget.selected
        ? SupportWorkColors.cyanBorder
        : _hovered
        ? SupportWorkColors.borderStrong
        : SupportWorkColors.border;
    final bgColor = widget.selected
        ? SupportWorkColors.panelElevated
        : widget.danger
        ? Color.alphaBlend(
            SupportWorkColors.errorSoft,
            SupportWorkColors.panel,
          )
        : SupportWorkColors.panel;

    return Container(
      decoration: BoxDecoration(
        borderRadius: SupportWorkRadius.controlBorder,
        boxShadow: [
          // Đế khối 3D isometric tạo độ nổi cho thẻ KPI.
          BoxShadow(
            color: (widget.danger
                    ? SupportWorkColors.error
                    : widget.selected
                    ? SupportWorkColors.cyan
                    : const Color(0xFF020712))
                .withValues(alpha: widget.danger || widget.selected ? 0.28 : 0.72),
            offset: const Offset(0, 3),
            blurRadius: 0,
          ),
          if (widget.danger || widget.selected)
            BoxShadow(
              color: tone.withValues(alpha: 0.16),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: CustomPaint(
        foregroundPainter: _SmallHudCornerPainter(color: tone),
        child: Material(
          color: bgColor,
          borderRadius: SupportWorkRadius.controlBorder,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            onHover: (v) => setState(() => _hovered = v),
            onFocusChange: (v) => setState(() => _focused = v),
            hoverColor: SupportWorkColors.panelElevated,
            focusColor: SupportWorkColors.cyanSoft,
            child: Container(
              constraints: BoxConstraints(minHeight: widget.compact ? 54 : 66),
              padding: EdgeInsets.symmetric(
                horizontal: widget.compact ? 10 : 12,
                vertical: widget.compact ? 6 : 8,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.alphaBlend(
                      tone.withValues(
                        alpha: widget.selected ? 0.12 : 0.05,
                      ),
                      bgColor,
                    ),
                    bgColor,
                  ],
                ),
                borderRadius: SupportWorkRadius.controlBorder,
                border: Border.all(
                  color: borderColor,
                  width: _focused ? 2 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Icon(widget.icon, size: 12.5, color: tone),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          widget.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SupportWorkText.sans(
                            fontSize: widget.compact ? 11.5 : 12,
                            fontWeight: FontWeight.w600,
                            color: SupportWorkColors.textSecondary,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  if (widget.value == null)
                    Container(
                      width: 44,
                      height: 20,
                      decoration: BoxDecoration(
                        color: SupportWorkColors.panelElevated,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    )
                  else
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        widget.value!,
                        maxLines: 1,
                        style: SupportWorkText.mono(
                          fontSize: widget.compact ? 20 : 24,
                          fontWeight: FontWeight.w700,
                          color: tone,
                          height: 1.05,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SmallHudCornerPainter extends CustomPainter {
  const _SmallHudCornerPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;
    const len = 8.0;
    canvas.drawPath(
      Path()
        ..moveTo(0, len)
        ..lineTo(0, 0)
        ..lineTo(len, 0),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width - len, size.height)
        ..lineTo(size.width, size.height)
        ..lineTo(size.width, size.height - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _SmallHudCornerPainter old) => old.color != color;
}

class _ModeSegmentedControl extends StatelessWidget {
  const _ModeSegmentedControl({required this.mode, required this.onChanged});

  final MonitoringWorkspaceMode mode;
  final ValueChanged<MonitoringWorkspaceMode> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: SupportWorkColors.panel,
      borderRadius: SupportWorkRadius.controlBorder,
      border: Border.all(color: SupportWorkColors.border),
    ),
    child: Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        _SegmentButton(
          key: const Key('monitoring-mode-incidents'),
          icon: CupertinoIcons.exclamationmark_shield,
          label: 'Sự cố giám sát',
          selected: mode == MonitoringWorkspaceMode.incidents,
          onTap: () => onChanged(MonitoringWorkspaceMode.incidents),
        ),
        _SegmentButton(
          key: const Key('monitoring-mode-journeys'),
          icon: CupertinoIcons.location_north,
          label: 'Hành trình GPS',
          selected: mode == MonitoringWorkspaceMode.journeys,
          onTap: () => onChanged(MonitoringWorkspaceMode.journeys),
        ),
      ],
    ),
  );
}

class _SegmentButton extends StatefulWidget {
  const _SegmentButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_SegmentButton> createState() => _SegmentButtonState();
}

class _SegmentButtonState extends State<_SegmentButton> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: widget.selected,
    child: Material(
      color: widget.selected ? SupportWorkColors.cyanSoft : Colors.transparent,
      borderRadius: SupportWorkRadius.controlBorder,
      child: InkWell(
        onTap: widget.onTap,
        onFocusChange: (v) => setState(() => _focused = v),
        borderRadius: SupportWorkRadius.controlBorder,
        hoverColor: SupportWorkColors.panelElevated,
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: SupportWorkRadius.controlBorder,
            border: Border.all(
              color: _focused
                  ? SupportWorkColors.cyan
                  : widget.selected
                  ? SupportWorkColors.cyanBorder
                  : SupportWorkColors.border,
              width: _focused ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 14, color: SupportWorkColors.cyan),
              const SizedBox(width: 6),
              Text(
                widget.label,
                style: SupportWorkText.sans(
                  fontSize: 12.5,
                  fontWeight: widget.selected
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: widget.selected
                      ? SupportWorkColors.cyan
                      : SupportWorkColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Khung skeleton tối gọn gàng cho trạng thái đang tải (không dùng spinner lớn).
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
          color: SupportWorkColors.bgPage.withValues(alpha: 0.65),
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
