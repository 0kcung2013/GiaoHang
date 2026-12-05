import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../support_reviews/twin/review_hud_theme.dart';
import '../../../constants/admin_twin_strings.dart';
import '../../../models/admin_twin_snapshot.dart';
import '../../../models/vietnam_province_models.dart';
import '../admin_twin_panel.dart';
import 'admin_scifi_frame.dart';

/// GIỮA DƯỚI — Panel 4: Biểu đồ kết hợp Cột gradient phát sáng + Đường xu hướng cyan
/// với cột đỉnh cao nhất phát sáng vàng kim nổi bật (khớp 1-1 biểu đồ dưới bản đồ trong ảnh mẫu!).
class AdminComboBarLinePanel extends StatelessWidget {
  const AdminComboBarLinePanel({
    required this.snapshot,
    required this.selectedProvince,
    super.key,
  });

  final AdminTwinSnapshot snapshot;
  final VietnamProvinceStats? selectedProvince;

  @override
  Widget build(BuildContext context) {
    final hours = selectedProvince != null
        ? selectedProvince!.hourly
        : snapshot.hourly;

    // 12 cột tương ứng 12 khung 2-giờ trong ngày (00h..22h)
    final labels = const [
      '00h',
      '02h',
      '04h',
      '06h',
      '08h',
      '10h',
      '12h',
      '14h',
      '16h',
      '18h',
      '20h',
      '22h',
    ];
    final bars = List<int>.filled(12, 0);
    for (final h in hours) {
      final idx = (h.hour ~/ 2).clamp(0, 11);
      bars[idx] += h.orders;
    }
    final hasData = bars.any((v) => v > 0);
    var peakIdx = 0;
    for (var i = 1; i < bars.length; i++) {
      if (bars[i] > bars[peakIdx]) peakIdx = i;
    }

    return AdminSciFiPanel(
      title: 'BIẾN ĐỘNG VẬN ĐƠN THEO KHUNG GIỜ',
      subtitle: selectedProvince?.geo.name,
      trailing: hasData
          ? Text(
              'Đỉnh ${labels[peakIdx]}: ${bars[peakIdx]}',
              style: AppTextStyles.mono.copyWith(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: const Color(0xFFFFD166),
              ),
            )
          : null,
      child: !hasData
          ? const SizedBox(
              height: 126,
              child: Center(child: AdminTwinNote(AdminTwinStrings.noData)),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 122,
                  child: CustomPaint(
                    painter: _ComboBarLinePainter(
                      values: bars,
                      peakIndex: peakIdx,
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    for (var i = 0; i < labels.length; i++)
                      Expanded(
                        child: Text(
                          labels[i],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.mono.copyWith(
                            fontSize: 8.5,
                            fontWeight: i == peakIdx
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: i == peakIdx
                                ? const Color(0xFFFFD166)
                                : ReviewHudColors.textMuted,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
    );
  }
}

class _ComboBarLinePainter extends CustomPainter {
  const _ComboBarLinePainter({required this.values, required this.peakIndex});

  final List<int> values;
  final int peakIndex;

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 26.0;
    const topPad = 12.0;
    const bottomPad = 4.0;
    final chartW = math.max(20.0, size.width - leftPad - 4);
    final chartH = math.max(20.0, size.height - topPad - bottomPad);
    final peak = math.max(1, values.fold<int>(1, math.max));

    // Lưới ngang + trục Y
    final gridPaint = Paint()
      ..color = const Color(0x1C00D4FF)
      ..strokeWidth = 0.7;
    for (var i = 0; i <= 3; i++) {
      final y = topPad + chartH * (i / 3);
      canvas.drawLine(Offset(leftPad, y), Offset(size.width, y), gridPaint);
      final val = ((1 - i / 3) * peak).round();
      final tp = TextPainter(
        text: TextSpan(
          text: '$val',
          style: const TextStyle(
            fontSize: 8.5,
            color: ReviewHudColors.textMuted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    final slotW = chartW / values.length;
    final barW = (slotW * 0.44).clamp(6.0, 16.0);
    final linePts = <Offset>[];

    for (var i = 0; i < values.length; i++) {
      final v = values[i];
      final cx = leftPad + i * slotW + slotW / 2;
      final h = (v / peak) * (chartH - 6);
      final topY = topPad + chartH - h;
      linePts.add(Offset(cx, topY));

      if (h > 1) {
        final isPeak = i == peakIndex;
        final rect = Rect.fromLTWH(cx - barW / 2, topY, barW, h);
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            rect,
            topLeft: const Radius.circular(3),
            topRight: const Radius.circular(3),
          ),
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isPeak
                  ? const [
                      Color(0xE8FFD166),
                      Color(0x70F59E0B),
                      Color(0x08F59E0B),
                    ]
                  : const [
                      Color(0xD600F0FF),
                      Color(0x5200B4D8),
                      Color(0x050077B6),
                    ],
            ).createShader(rect),
        );
      }
    }

    // Đường xu hướng cyan phát sáng đi qua đỉnh các cột
    if (linePts.length > 1) {
      final path = Path()..moveTo(linePts.first.dx, linePts.first.dy);
      for (final p in linePts.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = ReviewHudColors.cyan.withValues(alpha: 0.32)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.2
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF7AF6FF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeJoin = StrokeJoin.round,
      );

      for (var i = 0; i < linePts.length; i++) {
        final pt = linePts[i];
        final isPeak = i == peakIndex;
        final c = isPeak ? const Color(0xFFFFD166) : ReviewHudColors.cyan;
        canvas.drawCircle(
          pt,
          isPeak ? 6.5 : 4.8,
          Paint()..color = c.withValues(alpha: 0.28),
        );
        canvas.drawCircle(
          pt,
          isPeak ? 3.4 : 2.6,
          Paint()..color = const Color(0xFF041122),
        );
        canvas.drawCircle(
          pt,
          isPeak ? 3.4 : 2.6,
          Paint()
            ..color = c
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ComboBarLinePainter old) =>
      !listEquals(old.values, values) || old.peakIndex != peakIndex;
}
