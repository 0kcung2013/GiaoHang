import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../support_reviews/twin/review_hud_theme.dart';

/// Khung panel Digital Twin của Admin: viền sáng sắc nét, nhẹ GPU (không BoxShadow blur nặng).
class AdminTwinPanel extends StatelessWidget {
  const AdminTwinPanel({
    required this.title,
    required this.child,
    this.icon,
    this.trailing,
    this.accent = ReviewHudColors.cyan,
    this.padding = const EdgeInsets.all(14),
    super.key,
  });

  final String title;
  final Widget child;
  final IconData? icon;
  final Widget? trailing;
  final Color accent;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: const Color(0xEB071428),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: ReviewHudColors.border),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Đường sáng micro-accent mảnh phía trên tạo cảm giác HUD công nghệ cao.
        Container(
          height: 2,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                accent.withValues(alpha: 0.78),
                accent.withValues(alpha: 0.14),
                Colors.transparent,
              ],
              stops: const [0.0, 0.35, 1.0],
            ),
          ),
        ),
        Padding(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  if (icon != null) ...[
                    Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Icon(icon, size: 14, color: accent),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.mono.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                        color: ReviewHudColors.text,
                      ),
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 8),
                    trailing!,
                  ],
                ],
              ),
              const SizedBox(height: 12),
              child,
            ],
          ),
        ),
      ],
    ),
  );
}

/// Dòng thông báo trống/đang tải trong panel.
class AdminTwinNote extends StatelessWidget {
  const AdminTwinNote(this.text, {this.color, super.key});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: AppTextStyles.bodySmall.copyWith(
        color: color ?? ReviewHudColors.textMuted,
      ),
    ),
  );
}

/// Bố cục nhiều cột co giãn: Row khi đủ rộng, Column khi hẹp.
/// Không dùng IntrinsicHeight để tránh xung đột với LayoutBuilder bên trong.
class AdminTwinRow extends StatelessWidget {
  const AdminTwinRow({
    required this.children,
    this.flexes,
    this.breakpoint = 760,
    this.gap = 12,
    super.key,
  });

  final List<Widget> children;
  final List<int>? flexes;
  final double breakpoint;
  final double gap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < breakpoint) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) SizedBox(height: gap),
              children[i],
            ],
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(width: gap),
            Expanded(flex: flexes?[i] ?? 1, child: children[i]),
          ],
        ],
      );
    },
  );
}

/// Chấm màu + nhãn dùng cho chú giải biểu đồ (phẳng, không tạo blur shadow).
class AdminTwinLegendDot extends StatelessWidget {
  const AdminTwinLegendDot({
    required this.color,
    required this.label,
    super.key,
  });
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        ),
      ),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.bodySmall.copyWith(
            fontSize: 11,
            color: ReviewHudColors.textSecondary,
          ),
        ),
      ),
    ],
  );
}
