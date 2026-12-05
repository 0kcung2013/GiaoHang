import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../support_reviews/twin/review_hud_theme.dart';
import '../../constants/admin_twin_strings.dart';
import '../../models/admin_section.dart';
import '../../models/admin_snapshot.dart';
import '../../models/admin_twin_snapshot.dart';
import 'admin_twin_nodes.dart';
import 'admin_twin_stage_painter.dart';

/// Sân khấu Digital Twin của Admin: 6 phân hệ kết nối tới lõi điều hành trung tâm.
/// Tách lớp vẽ tĩnh và lớp nhịp động thành 2 `RepaintBoundary` độc lập để mượt 60fps trên Web.
class AdminTwinStage extends StatefulWidget {
  const AdminTwinStage({
    required this.twin,
    required this.admin,
    required this.onNavigate,
    super.key,
  });

  final AdminTwinSnapshot twin;
  final AdminSnapshot? admin;
  final ValueChanged<AdminSection> onNavigate;

  @override
  State<AdminTwinStage> createState() => _AdminTwinStageState();
}

class _AdminTwinStageState extends State<AdminTwinStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  AdminTwinNode? _hovered;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
      value: 0.25,
    );
    // Giữ pha tĩnh để không phát khung hình 60fps liên tục gây giật lag trên Flutter Web.
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  void _setHover(AdminTwinNode? node) {
    if (_hovered != node) setState(() => _hovered = node);
  }

  @override
  Widget build(BuildContext context) {
    final vitals = {
      for (final node in AdminTwinNode.values)
        node: AdminTwinVitals.of(node, widget.twin, widget.admin),
    };
    final visuals = {
      for (final node in AdminTwinNode.values)
        node: AdminTwinVisual(
          color: vitals[node]!.colorFor(node),
          alert: vitals[node]!.alertLevel,
        ),
    };
    final health = ((widget.twin.successRatePct ?? 100) / 100).clamp(0.0, 1.0);
    final coreColor = adminTwinCoreColor(visuals.values);
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF061226), Color(0xFF030A18)],
          ),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: ReviewHudColors.borderStrong),
        ),
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 860 && !largeText;
            if (!wide) return _compact(vitals);
            final size = Size(constraints.maxWidth, AdminTwinStageLayout.height);
            final layout = AdminTwinStageLayout(size);
            return SizedBox(
              height: size.height,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: AdminTwinStageStaticPainter(
                          visuals: visuals,
                          selected: null,
                          hovered: _hovered,
                          health: health,
                          coreColor: coreColor,
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: AdminTwinStagePulsePainter(
                          animation: _anim,
                          visuals: visuals,
                          hovered: _hovered,
                          coreColor: coreColor,
                        ),
                      ),
                    ),
                  ),
                  _badge(),
                  _coreReadout(layout, coreColor, health),
                  for (final node in AdminTwinNode.values)
                    ..._zone(node, layout, vitals[node]!),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _badge() => Positioned(
    top: 10,
    left: 0,
    right: 0,
    child: IgnorePointer(
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xE0051126),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: ReviewHudColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: ReviewHudColors.emerald,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                AdminTwinStrings.stageBadge,
                style: AppTextStyles.mono.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.9,
                  color: ReviewHudColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _coreReadout(
    AdminTwinStageLayout layout,
    Color color,
    double health,
  ) {
    final actionableAlerts = widget.twin.actionableAlerts.length;
    final pct = widget.twin.successRatePct == null
        ? '—'
        : '${(health * 100).round()}%';

    return Stack(
      children: [
        // Chỉ số sức khỏe ngay trong cầu lõi.
        Positioned(
          left: layout.core.dx - 28,
          top: layout.core.dy - 32,
          width: 56,
          height: 28,
          child: IgnorePointer(
            child: Center(
              child: Text(
                pct,
                style: AppTextStyles.mono.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
        // Nhãn lõi & cảnh báo bên dưới bệ lõi.
        Positioned(
          left: layout.core.dx - 92,
          top: layout.core.dy + 56,
          width: 184,
          child: IgnorePointer(
            child: Column(
              children: [
                Text(
                  AdminTwinStrings.coreLabel,
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xEB051226),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: color.withValues(alpha: 0.72)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          actionableAlerts > 0
                              ? AdminTwinStrings.alertCount(actionableAlerts)
                              : AdminTwinStrings.coreStable,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.mono.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _zone(
    AdminTwinNode node,
    AdminTwinStageLayout layout,
    AdminTwinVitals vitals,
  ) {
    final platform = layout.platform(node);
    void enter(PointerEvent _) => _setHover(node);
    void exit(PointerEvent _) {
      if (_hovered == node) _setHover(null);
    }

    return [
      Positioned(
        left: platform.dx - AdminTwinStageLayout.padRx - 6,
        top: platform.dy - 58,
        width: (AdminTwinStageLayout.padRx + 6) * 2,
        height: 92,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: enter,
          onExit: exit,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => widget.onNavigate(node.section),
          ),
        ),
      ),
      Positioned(
        left: layout.cardLeft(node),
        top: layout.cardTop(node),
        width: layout.cardWidth,
        height: AdminTwinStageLayout.cardHeight,
        child: MouseRegion(
          onEnter: enter,
          onExit: exit,
          child: AdminTwinNodeCard(
            node: node,
            vitals: vitals,
            hovered: _hovered == node,
            onTap: () => widget.onNavigate(node.section),
          ),
        ),
      ),
    ];
  }

  Widget _compact(Map<AdminTwinNode, AdminTwinVitals> vitals) => Padding(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(
              Icons.view_in_ar_rounded,
              size: 16,
              color: ReviewHudColors.cyan,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                AdminTwinStrings.stageBadge,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.mono.copyWith(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: ReviewHudColors.text,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 540 ? 2 : 1;
            final width = (constraints.maxWidth - 10 * (columns - 1)) / columns;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final node in AdminTwinNode.values)
                  SizedBox(
                    width: width,
                    child: AdminTwinNodeCard(
                      node: node,
                      vitals: vitals[node]!,
                      hovered: false,
                      compact: true,
                      onTap: () => widget.onNavigate(node.section),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    ),
  );
}

/// Thẻ telemetry sắc nét của từng phân hệ Digital Twin.
class AdminTwinNodeCard extends StatelessWidget {
  const AdminTwinNodeCard({
    required this.node,
    required this.vitals,
    required this.hovered,
    required this.onTap,
    this.compact = false,
    super.key,
  });

  final AdminTwinNode node;
  final AdminTwinVitals vitals;
  final bool hovered, compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = vitals.colorFor(node);
    final alert = vitals.alertLevel > 0;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: node.key,
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        hoverColor: node.color.withValues(alpha: 0.08),
        splashColor: node.color.withValues(alpha: 0.14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          decoration: BoxDecoration(
            color: hovered ? const Color(0xF00B1E3B) : const Color(0xE6071428),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: hovered || alert
                  ? color.withValues(alpha: hovered ? 0.95 : 0.72)
                  : node.color.withValues(alpha: 0.34),
              width: hovered ? 1.4 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
            children: [
              // Đường sáng trạng thái trên đỉnh thẻ.
              Container(
                height: 2,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      color.withValues(alpha: 0.9),
                      color.withValues(alpha: 0.15),
                    ],
                  ),
                ),
              ),
              if (compact)
                _cardBody(color, alert)
              else
                Expanded(child: _cardBody(color, alert)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cardBody(Color color, bool alert) => Padding(
    padding: const EdgeInsets.fromLTRB(11, 8, 11, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: node.color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: node.color.withValues(alpha: 0.35)),
              ),
              child: Icon(node.icon, size: 13, color: node.color),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                node.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelMedium.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
            Text(
              node.code,
              style: AppTextStyles.mono.copyWith(
                fontSize: 8.5,
                letterSpacing: 0.9,
                color: node.color.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
        if (compact) const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  vitals.primary,
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    height: 1.08,
                    color: color,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                vitals.primaryLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(
                  fontSize: 10.5,
                  color: ReviewHudColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
        if (compact) const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0x99040C1B),
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: ReviewHudColors.borderSubtle),
          ),
          child: Row(
            children: [
              for (var i = 0; i < vitals.facts.length; i++) ...[
                if (i > 0)
                  Container(
                    width: 1,
                    height: 20,
                    margin: const EdgeInsets.symmetric(horizontal: 5),
                    color: ReviewHudColors.borderSubtle,
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vitals.facts[i].value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: ReviewHudColors.text,
                        ),
                      ),
                      Text(
                        vitals.facts[i].label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          fontSize: 9.5,
                          color: ReviewHudColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        if (compact) const SizedBox(height: 6),
        Row(
          children: [
            if (alert) ...[
              Icon(Icons.warning_amber_rounded, size: 12, color: color),
              const SizedBox(width: 4),
            ],
            Expanded(
              child: Text(
                vitals.alertText ?? AdminTwinStrings.selectNode,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.mono.copyWith(
                  fontSize: 9.5,
                  fontWeight: alert ? FontWeight.w700 : FontWeight.w500,
                  color: alert ? color : ReviewHudColors.textMuted,
                ),
              ),
            ),
            Icon(
              Icons.arrow_outward_rounded,
              size: 12,
              color: hovered ? Colors.white : node.color,
            ),
          ],
        ),
      ],
    ),
  );
}
