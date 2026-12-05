import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../support_reviews/twin/review_hud_theme.dart';
import '../../../constants/admin_strings.dart';
import '../../../constants/admin_twin_strings.dart';
import '../../../../support_orders/utils/support_order_ui.dart';

/// Khung panel Sci-Fi phong cách nền tảng dữ liệu lớn:
/// 4 góc ngoặc neon cyan, tiêu đề phát sáng căn giữa kèm thanh sáng trung tâm.
class AdminSciFiPanel extends StatelessWidget {
  const AdminSciFiPanel({
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
    this.accent = ReviewHudColors.cyan,
    this.padding = const EdgeInsets.fromLTRB(12, 10, 12, 12),
    super.key,
  });

  final String title;
  final Widget child;
  final String? subtitle;
  final Widget? trailing;
  final Color accent;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      foregroundPainter: _SciFiCornerBracketPainter(accent: accent),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xE8071B39), Color(0xF0041024)],
          ),
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: const Color(0x5200C8FF)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header phát sáng chính giữa kiểu ảnh mẫu
            Container(
              padding: const EdgeInsets.fromLTRB(10, 7, 10, 6),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x2800D8FF), Color(0x0000D8FF)],
                ),
                border: Border(bottom: BorderSide(color: Color(0x3600D4FF))),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      if (subtitle != null)
                        Flexible(
                          child: Text(
                            subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.mono.copyWith(
                              fontSize: 9,
                              color: const Color(0xFFFFE598),
                            ),
                          ),
                        )
                      else
                        const Spacer(),
                      Flexible(
                        flex: 4,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: AppTextStyles.mono.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.9,
                              color: const Color(0xFFECF9FF),
                            ),
                          ),
                        ),
                      ),
                      if (trailing != null)
                        Flexible(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: trailing!,
                          ),
                        )
                      else
                        const Spacer(),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Center(
                    child: Container(
                      width: 68,
                      height: 2,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            accent,
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    ),
  );
}

class _SciFiCornerBracketPainter extends CustomPainter {
  const _SciFiCornerBracketPainter({required this.accent});
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = accent
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke;
    const len = 9.0;
    // Top-left
    canvas.drawLine(Offset.zero, const Offset(len, 0), p);
    canvas.drawLine(Offset.zero, const Offset(0, len), p);
    // Top-right
    canvas.drawLine(Offset(size.width, 0), Offset(size.width - len, 0), p);
    canvas.drawLine(Offset(size.width, 0), Offset(size.width, len), p);
    // Bottom-left
    canvas.drawLine(Offset(0, size.height), Offset(len, size.height), p);
    canvas.drawLine(Offset(0, size.height), Offset(0, size.height - len), p);
    // Bottom-right
    canvas.drawLine(
      Offset(size.width, size.height),
      Offset(size.width - len, size.height),
      p,
    );
    canvas.drawLine(
      Offset(size.width, size.height),
      Offset(size.width, size.height - len),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant _SciFiCornerBracketPainter old) =>
      old.accent != accent;
}

enum AdminOverviewLiveStatus { connecting, live, retrying, snapshot }

/// Thanh tiêu đề trung tâm kiểu Command Center Big-Screen giống phần đỉnh ảnh mẫu.
class AdminCommandCenterHeader extends StatelessWidget {
  const AdminCommandCenterHeader({
    required this.range,
    required this.loading,
    required this.syncedAt,
    required this.province,
    required this.subtitle,
    required this.status,
    required this.onRangeChanged,
    required this.onBack,
    this.onRetry,
    super.key,
  });

  final String range;
  final bool loading;
  final DateTime? syncedAt;
  final String? province, subtitle;
  final AdminOverviewLiveStatus status;
  final ValueChanged<String> onRangeChanged;
  final VoidCallback onBack;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final (liveLabel, liveColor) = switch (status) {
      AdminOverviewLiveStatus.live => (
        AdminTwinStrings.live,
        ReviewHudColors.emerald,
      ),
      AdminOverviewLiveStatus.retrying => (
        AdminTwinStrings.retrying,
        ReviewHudColors.amber,
      ),
      AdminOverviewLiveStatus.connecting => (
        AdminTwinStrings.connecting,
        ReviewHudColors.cyan,
      ),
      AdminOverviewLiveStatus.snapshot => (
        AdminTwinStrings.snapshot,
        ReviewHudColors.textMuted,
      ),
    };
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 760 || largeText;
        return Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xF0082044), Color(0xE8041126)],
            ),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: ReviewHudColors.borderStrong),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Dải cánh HUD trên cùng + bảng tiêu đề trung tâm phát sáng
              CustomPaint(
                painter: _HeaderWingsPainter(compact: compact),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    compact ? 12 : 20,
                    10,
                    compact ? 12 : 20,
                    8,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        province ?? AdminStrings.overview,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.headingLarge.copyWith(
                          fontSize: compact ? 18 : 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle ?? AdminTwinStrings.bannerSubtitle,
                        textAlign: TextAlign.center,
                        maxLines: compact ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 9.5,
                          letterSpacing: 1.1,
                          color: ReviewHudColors.cyan.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Thanh điều khiển lọc mốc thời gian + trạng thái đồng bộ trực tiếp
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: const BoxDecoration(
                  color: Color(0x88030B19),
                  border: Border(top: BorderSide(color: Color(0x3600D4FF))),
                ),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (province != null)
                      Tooltip(
                        message: AdminTwinStrings.backToNational,
                        child: TextButton.icon(
                          key: const ValueKey('admin-overview-back-national'),
                          onPressed: onBack,
                          icon: const Icon(Icons.arrow_back_rounded, size: 15),
                          label: const Text(AdminTwinStrings.national),
                        ),
                      ),
                    Semantics(
                      liveRegion: true,
                      child: Container(
                        key: const ValueKey('admin-overview-live-status'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: liveColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: liveColor.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Text(
                          liveLabel,
                          style: AppTextStyles.mono.copyWith(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: liveColor,
                          ),
                        ),
                      ),
                    ),
                    // Bộ chọn mốc thời gian
                    Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF040D1E),
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: ReviewHudColors.border),
                      ),
                      child: Wrap(
                        spacing: 2,
                        runSpacing: 2,
                        children: [
                          for (final entry in AdminTwinStrings.ranges.entries)
                            ReviewHudPillButton(
                              key: ValueKey('admin-twin-range-${entry.key}'),
                              label: entry.value,
                              selected: range == entry.key,
                              onTap: () {
                                if (range != entry.key) {
                                  onRangeChanged(entry.key);
                                }
                              },
                            ),
                        ],
                      ),
                    ),
                    if (syncedAt != null)
                      Text(
                        AdminTwinStrings.synced(
                          SupportOrderUi.formatDateTime(syncedAt!),
                        ),
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 10,
                          color: ReviewHudColors.textMuted,
                        ),
                      ),
                    if (onRetry != null)
                      OutlinedButton.icon(
                        onPressed: loading ? null : onRetry,
                        icon: const Icon(Icons.refresh_rounded, size: 14),
                        label: const Text(AdminTwinStrings.retry),
                      ),
                  ],
                ),
              ),
              SizedBox(
                height: 2,
                child: loading
                    ? const LinearProgressIndicator(
                        minHeight: 2,
                        color: ReviewHudColors.cyan,
                        backgroundColor: Colors.transparent,
                      )
                    : const ColoredBox(color: Colors.transparent),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HeaderWingsPainter extends CustomPainter {
  const _HeaderWingsPainter({required this.compact});
  final bool compact;

  @override
  void paint(Canvas canvas, Size size) {
    if (compact || size.width < 600) return;
    final midX = size.width / 2;
    const plaqueHalf = 195.0;

    // Đường cánh góc cạnh phát sáng hai bên bảng tiêu đề
    final linePaint = Paint()
      ..color = const Color(0xAA00E5FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final leftWing = Path()
      ..moveTo(14, 10)
      ..lineTo(midX - plaqueHalf - 24, 10)
      ..lineTo(midX - plaqueHalf, size.height - 6)
      ..lineTo(midX + plaqueHalf, size.height - 6)
      ..lineTo(midX + plaqueHalf + 24, 10)
      ..lineTo(size.width - 14, 10);
    canvas.drawPath(leftWing, linePaint);

    // Các thanh LED micro trang trí 2 bên giống góc trên ảnh mẫu
    const colors = [
      ReviewHudColors.cyan,
      ReviewHudColors.amber,
      ReviewHudColors.blue,
      ReviewHudColors.emerald,
      ReviewHudColors.cyan,
    ];
    for (var i = 0; i < 5; i++) {
      final w = 10.0 + (i % 2) * 5;
      final lx = 22.0 + i * 18.0;
      final rx = size.width - 22.0 - i * 18.0 - w;
      final c = colors[i];
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(lx, 18, w, 4),
          const Radius.circular(1),
        ),
        Paint()..color = c.withValues(alpha: 0.78),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(rx, 18, w, 4),
          const Radius.circular(1),
        ),
        Paint()..color = c.withValues(alpha: 0.78),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HeaderWingsPainter old) =>
      old.compact != compact;
}
