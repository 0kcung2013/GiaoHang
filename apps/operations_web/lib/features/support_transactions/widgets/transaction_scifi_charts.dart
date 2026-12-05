import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../models/support_transaction.dart';
import '../utils/transaction_ui.dart';

/// Bảng màu Sci-Fi Big-Screen đồng bộ ảnh mẫu (Deep Navy + Neon Cyan + Hot Pink + Electric Blue).
abstract final class TxSciFiColors {
  static const frameBg = Color(0xE8040E24);
  static const cardBg = Color(0xD9061430);
  static const digitBgTop = Color(0xFF0A2E4D);
  static const digitBgBottom = Color(0xFF051832);
  static const border = Color(0x591E90FF);
  static const cornerCyan = Color(0xFF00E5FF);

  static const pink = Color(0xFFFF5C8D);
  static const pinkGlow = Color(0x55FF5C8D);
  static const cyan = Color(0xFF00E5FF);
  static const blue = Color(0xFF3B82F6);
  static const emerald = Color(0xFF10E89B);
  static const amber = Color(0xFFF59E0B);
}

/// Khung panel Sci-Fi có 4 góc bracket neon và tiêu đề căn giữa giữa 2 gạch ngang.
class SciFiFramePanel extends StatelessWidget {
  const SciFiFramePanel({
    required this.title,
    required this.child,
    this.trailing,
    this.padding = const EdgeInsets.all(12),
    super.key,
  });

  final String title;
  final Widget child;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: const _CornerBracketPainter(),
    child: Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xEB07193B), TxSciFiColors.frameBg],
        ),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: TxSciFiColors.border),
        boxShadow: const [
          BoxShadow(color: Color(0x2200B8FF), blurRadius: 16, spreadRadius: -4),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Divider(height: 1, color: TxSciFiColors.border),
              ),
              Flexible(
                flex: 6,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.labelSmall.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.9,
                      color: ReviewHudColors.text,
                      shadows: const [
                        Shadow(color: Color(0x6600E5FF), blurRadius: 8),
                      ],
                    ),
                  ),
                ),
              ),
              const Expanded(
                child: Divider(height: 1, color: TxSciFiColors.border),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    ),
  );
}

class _CornerBracketPainter extends CustomPainter {
  const _CornerBracketPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = TxSciFiColors.cornerCyan
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    const len = 10.0;
    // Top-left
    canvas.drawLine(Offset.zero, const Offset(len, 0), paint);
    canvas.drawLine(Offset.zero, const Offset(0, len), paint);
    // Top-right
    canvas.drawLine(Offset(size.width, 0), Offset(size.width - len, 0), paint);
    canvas.drawLine(Offset(size.width, 0), Offset(size.width, len), paint);
    // Bottom-left
    canvas.drawLine(Offset(0, size.height), Offset(len, size.height), paint);
    canvas.drawLine(
      Offset(0, size.height),
      Offset(0, size.height - len),
      paint,
    );
    // Bottom-right
    canvas.drawLine(
      Offset(size.width, size.height),
      Offset(size.width - len, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(size.width, size.height),
      Offset(size.width, size.height - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Bộ đếm tổng giá trị giao dịch dạng chữ số LED lật từng ô (`[5][8][3][7][8][6][4]`).
class DigitalFlipAmountCounter extends StatelessWidget {
  const DigitalFlipAmountCounter({
    required this.totalAmount,
    required this.pendingAmount,
    required this.completedAmount,
    required this.failedAmount,
    super.key,
  });

  final int totalAmount;
  final int pendingAmount;
  final int completedAmount;
  final int failedAmount;

  @override
  Widget build(BuildContext context) {
    final raw = totalAmount.abs().toString().padLeft(6, '0');
    final chars = <String>[];
    for (var i = 0; i < raw.length; i++) {
      final fromRight = raw.length - i;
      if (i > 0 && fromRight % 3 == 0) chars.add('.');
      chars.add(raw[i]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Wrap(
            spacing: 4,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.end,
            alignment: WrapAlignment.center,
            children: [
              for (final ch in chars)
                ch == '.'
                    ? Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '.',
                          style: AppTextStyles.mono.copyWith(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: TxSciFiColors.cyan,
                          ),
                        ),
                      )
                    : _FlipDigitBox(digit: ch),
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 5),
                child: Text(
                  'VND',
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: ReviewHudColors.textSecondary,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Thanh 3 cột tổng giá trị theo màu Hồng - Cyan - Xanh dương giống ảnh mẫu
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xCC041028),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: TxSciFiColors.border),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final items = [
                _TriAmountStat(
                  label: 'Đang chờ / Cần hoàn',
                  amount: pendingAmount,
                  color: TxSciFiColors.pink,
                ),
                _TriAmountStat(
                  label: 'Thành công / Đã hoàn',
                  amount: completedAmount,
                  color: TxSciFiColors.cyan,
                ),
                _TriAmountStat(
                  label: 'Thất bại / Hết hạn',
                  amount: failedAmount,
                  color: TxSciFiColors.blue,
                ),
              ];
              if (constraints.maxWidth < 430) {
                return Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceAround,
                  children: items,
                );
              }
              return Row(
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0)
                      Container(
                        width: 1,
                        height: 28,
                        color: TxSciFiColors.border,
                      ),
                    Expanded(child: items[i]),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _FlipDigitBox extends StatelessWidget {
  const _FlipDigitBox({required this.digit});

  final String digit;

  @override
  Widget build(BuildContext context) => Container(
    width: 32,
    height: 44,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [TxSciFiColors.digitBgTop, TxSciFiColors.digitBgBottom],
      ),
      borderRadius: BorderRadius.circular(4),
      border: Border.all(color: TxSciFiColors.cyan.withValues(alpha: 0.72)),
      boxShadow: const [
        BoxShadow(color: Color(0x3800E5FF), blurRadius: 10, spreadRadius: -2),
      ],
    ),
    child: Stack(
      alignment: Alignment.center,
      children: [
        // Đường gấp ngang mô phỏng bảng số lật kỹ thuật số
        Container(height: 1, color: const Color(0x66020814)),
        Text(
          digit,
          style: AppTextStyles.mono.copyWith(
            fontSize: 25,
            fontWeight: FontWeight.w700,
            color: TxSciFiColors.cyan,
            height: 1.0,
            shadows: const [Shadow(color: Color(0xAA00E5FF), blurRadius: 10)],
          ),
        ),
      ],
    ),
  );
}

class _TriAmountStat extends StatelessWidget {
  const _TriAmountStat({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final int amount;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.bodySmall.copyWith(
          fontSize: 10.5,
          color: ReviewHudColors.textSecondary,
        ),
      ),
      const SizedBox(height: 2),
      Text(
        TransactionUi.money(amount),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.mono.copyWith(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: color,
          shadows: [
            Shadow(color: color.withValues(alpha: 0.55), blurRadius: 8),
          ],
        ),
      ),
    ],
  );
}

/// Quả cầu Hologram 3D cảnh báo đối soát trung tâm (giống quả cầu xanh-đỏ ở giữa ảnh mẫu).
class HolographicAlertSphere extends StatefulWidget {
  const HolographicAlertSphere({
    required this.alertCount,
    required this.overdueCount,
    required this.topAlertTx,
    required this.onTapAlert,
    super.key,
  });

  final int alertCount;
  final int overdueCount;
  final SupportTransaction? topAlertTx;
  final VoidCallback? onTapAlert;

  @override
  State<HolographicAlertSphere> createState() => _HolographicAlertSphereState();
}

class _HolographicAlertSphereState extends State<HolographicAlertSphere>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
      value: 0.25,
    );
    if (WidgetsBinding.instance is WidgetsFlutterBinding) {
      _anim.repeat();
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasAlert = widget.alertCount > 0;
    final alertColor = widget.overdueCount > 0
        ? TxSciFiColors.pink
        : hasAlert
        ? TxSciFiColors.amber
        : TxSciFiColors.cyan;
    final tx = widget.topAlertTx;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onTapAlert,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 176,
          height: 176,
          child: Stack(
            alignment: Alignment.center,
            children: [
              AnimatedBuilder(
                animation: _anim,
                builder: (context, _) => CustomPaint(
                  size: const Size.square(176),
                  painter: _HoloSpherePainter(
                    phase: _anim.value,
                    hasAlert: hasAlert,
                    alertColor: alertColor,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: alertColor,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(color: alertColor, blurRadius: 8),
                            ],
                          ),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            hasAlert
                                ? 'CẢNH BÁO ĐỐI SOÁT'
                                : 'DÒNG TIỀN ỔN ĐỊNH',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelSmall.copyWith(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: alertColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    if (tx != null && hasAlert) ...[
                      Text(
                        '${tx.displayReference} · ${TransactionUi.status(tx.status)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        TransactionUi.money(tx.amount),
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: TxSciFiColors.cyan,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${widget.alertCount} cần chú ý · ${widget.overdueCount} quá hạn',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          fontSize: 9.5,
                          color: ReviewHudColors.textSecondary,
                        ),
                      ),
                    ] else ...[
                      Text(
                        '100% KHỚP',
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '0 giao dịch quá hạn',
                        style: AppTextStyles.bodySmall.copyWith(
                          fontSize: 10,
                          color: ReviewHudColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HoloSpherePainter extends CustomPainter {
  const _HoloSpherePainter({
    required this.phase,
    required this.hasAlert,
    required this.alertColor,
  });

  final double phase;
  final bool hasAlert;
  final Color alertColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.width * 0.44;
    final t = phase * math.pi * 2;

    // Quầng sáng ngoài cùng
    canvas.drawCircle(
      center,
      r + 8,
      Paint()
        ..shader = RadialGradient(
          colors: [
            TxSciFiColors.cyan.withValues(alpha: 0.28),
            Colors.transparent,
          ],
          stops: const [0.7, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: r + 8)),
    );

    // Nền quả cầu pha ánh sáng xanh + điểm đỏ cảnh báo phía trên trái (giống ảnh mẫu)
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0.15, 0.25),
          colors: const [
            Color(0xFF0A2E5C),
            Color(0xFF061B3D),
            Color(0xFF040F26),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );

    if (hasAlert) {
      final pulse = 0.72 + 0.28 * math.sin(t * 3);
      final hotspot = center.translate(-r * 0.34, -r * 0.34);
      canvas.drawCircle(
        hotspot,
        r * 0.56 * pulse,
        Paint()
          ..shader = RadialGradient(
            colors: [
              alertColor.withValues(alpha: 0.65),
              alertColor.withValues(alpha: 0.14),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: hotspot, radius: r * 0.56)),
      );
    }

    // Các vòng kinh tuyến & vĩ tuyến hologram xoay nhẹ
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: r)),
    );
    final meshPaint = Paint()
      ..color = TxSciFiColors.cyan.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    for (var i = -2; i <= 2; i++) {
      final y = center.dy + i * (r * 0.34);
      final halfW = math.sqrt(
        math.max(0, r * r - (y - center.dy) * (y - center.dy)),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(center.dx, y),
          width: halfW * 2,
          height: 14,
        ),
        meshPaint,
      );
    }
    for (var i = 0; i < 4; i++) {
      final angle = t + i * (math.pi / 4);
      final widthFactor = math.cos(angle).abs().clamp(0.15, 1.0);
      canvas.drawOval(
        Rect.fromCenter(
          center: center,
          width: r * 2 * widthFactor,
          height: r * 2,
        ),
        meshPaint,
      );
    }
    canvas.restore();

    // Viền khí quyển phát sáng quanh cầu
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = TxSciFiColors.cyan.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // Vòng cung xoay bên ngoài quả cầu
    final outerRect = Rect.fromCircle(center: center, radius: r + 5);
    canvas.drawArc(
      outerRect,
      t,
      math.pi * 0.45,
      false,
      Paint()
        ..color = TxSciFiColors.cyan
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      outerRect,
      t + math.pi,
      math.pi * 0.35,
      false,
      Paint()
        ..color = hasAlert ? alertColor : TxSciFiColors.blue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _HoloSpherePainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.hasAlert != hasAlert ||
      oldDelegate.alertColor != alertColor;
}

/// Đồng hồ tròn chia vạch LED giống cặp đồng hồ góc trên trái ảnh mẫu (`78256`).
class SegmentedTickGauge extends StatelessWidget {
  const SegmentedTickGauge({
    required this.valueText,
    required this.label,
    required this.ratio,
    required this.color,
    super.key,
  });

  final String valueText;
  final String label;
  final double ratio;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        width: 88,
        height: 88,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: const Size.square(88),
              painter: _TickGaugePainter(ratio: ratio, color: color),
            ),
            Text(
              valueText,
              style: AppTextStyles.mono.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                shadows: [
                  Shadow(color: color.withValues(alpha: 0.7), blurRadius: 8),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 6),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.labelSmall.copyWith(
            fontSize: 10,
            letterSpacing: 0,
            color: ReviewHudColors.text,
          ),
        ),
      ),
    ],
  );
}

class _TickGaugePainter extends CustomPainter {
  const _TickGaugePainter({required this.ratio, required this.color});

  final double ratio;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outerR = size.width / 2 - 2;
    final innerR = outerR - 8;
    const ticks = 32;
    final litTicks = (ticks * ratio.clamp(0.0, 1.0)).round();

    for (var i = 0; i < ticks; i++) {
      final angle = -math.pi / 2 + (i / ticks) * math.pi * 2;
      final isLit = i < litTicks;
      final p1 = Offset(
        center.dx + math.cos(angle) * innerR,
        center.dy + math.sin(angle) * innerR,
      );
      final p2 = Offset(
        center.dx + math.cos(angle) * outerR,
        center.dy + math.sin(angle) * outerR,
      );
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = isLit
              ? color
              : ReviewHudColors.border.withValues(alpha: 0.45)
          ..strokeWidth = isLit ? 2.1 : 1.4
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawCircle(
      center,
      innerR - 4,
      Paint()
        ..color = color.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant _TickGaugePainter oldDelegate) =>
      oldDelegate.ratio != ratio || oldDelegate.color != color;
}

/// Biểu đồ sóng diện tích hồng-tím phát sáng giống góc dưới trái ảnh mẫu.
class SciFiAreaWaveChart extends StatelessWidget {
  const SciFiAreaWaveChart({
    required this.labels,
    required this.values,
    this.color = TxSciFiColors.pink,
    super.key,
  });

  final List<String> labels;
  final List<double> values;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) {
      return SizedBox(
        height: 120,
        child: Center(
          child: Text(
            'Chưa có dữ liệu xu hướng trong bộ lọc.',
            style: AppTextStyles.bodySmall.copyWith(
              color: ReviewHudColors.textMuted,
            ),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 112,
          child: CustomPaint(
            painter: _AreaWavePainter(values: values, color: color),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final label in labels)
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 9.5,
                    color: ReviewHudColors.textMuted,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _AreaWavePainter extends CustomPainter {
  const _AreaWavePainter({required this.values, required this.color});

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = TxSciFiColors.border.withValues(alpha: 0.35)
      ..strokeWidth = 0.8;
    for (var i = 0; i <= 3; i++) {
      final y = (size.height - 6) * (i / 3) + 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final maxVal = values.fold<double>(1, (m, v) => v > m ? v : m);
    final pts = <Offset>[];
    if (values.length == 1) {
      final y = size.height - 10 - (values.first / maxVal) * (size.height - 22);
      pts.addAll([
        Offset(0, y),
        Offset(size.width * 0.5, y),
        Offset(size.width, y),
      ]);
    } else {
      for (var i = 0; i < values.length; i++) {
        final x = (i / (values.length - 1)) * size.width;
        final y = size.height - 8 - (values[i] / maxVal) * (size.height - 20);
        pts.add(Offset(x, y));
      }
    }

    final line = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 0; i < pts.length - 1; i++) {
      final midX = (pts[i].dx + pts[i + 1].dx) / 2;
      line.cubicTo(
        midX,
        pts[i].dy,
        midX,
        pts[i + 1].dy,
        pts[i + 1].dx,
        pts[i + 1].dy,
      );
    }

    final area = Path.from(line)
      ..lineTo(pts.last.dx, size.height)
      ..lineTo(pts.first.dx, size.height)
      ..close();

    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.55),
            color.withValues(alpha: 0.06),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    for (final p in pts) {
      canvas.drawCircle(p, 2.8, Paint()..color = Colors.white);
      canvas.drawCircle(p, 5.0, Paint()..color = color.withValues(alpha: 0.35));
    }
  }

  @override
  bool shouldRepaint(covariant _AreaWavePainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.color != color;
}

/// Biểu đồ đa đường neon so sánh Thành công vs Chờ/Lỗi giống dưới quả cầu trong ảnh mẫu.
class SciFiMultiLineChart extends StatelessWidget {
  const SciFiMultiLineChart({
    required this.labels,
    required this.completedSeries,
    required this.pendingSeries,
    required this.failedSeries,
    super.key,
  });

  final List<String> labels;
  final List<double> completedSeries;
  final List<double> pendingSeries;
  final List<double> failedSeries;

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty) {
      return SizedBox(
        height: 120,
        child: Center(
          child: Text(
            'Chưa có điểm so sánh trong bộ lọc hiện tại.',
            style: AppTextStyles.bodySmall.copyWith(
              color: ReviewHudColors.textMuted,
            ),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: const [
            _SeriesDotLabel(label: 'Thành công', color: TxSciFiColors.cyan),
            _SeriesDotLabel(label: 'Đang chờ', color: TxSciFiColors.pink),
            _SeriesDotLabel(label: 'Lỗi / Hết hạn', color: TxSciFiColors.blue),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 98,
          child: CustomPaint(
            painter: _MultiLinePainter(
              series: [
                (completedSeries, TxSciFiColors.cyan),
                (pendingSeries, TxSciFiColors.pink),
                (failedSeries, TxSciFiColors.blue),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final label in labels)
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 9.5,
                    color: ReviewHudColors.textMuted,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _SeriesDotLabel extends StatelessWidget {
  const _SeriesDotLabel({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 8,
        height: 3,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 4),
      Text(
        label,
        style: AppTextStyles.bodySmall.copyWith(
          fontSize: 10,
          color: ReviewHudColors.textSecondary,
        ),
      ),
    ],
  );
}

class _MultiLinePainter extends CustomPainter {
  const _MultiLinePainter({required this.series});

  final List<(List<double>, Color)> series;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = TxSciFiColors.border.withValues(alpha: 0.35)
      ..strokeWidth = 0.8;
    for (var i = 0; i <= 3; i++) {
      final y = (size.height - 6) * (i / 3) + 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    var maxVal = 1.0;
    for (final (vals, _) in series) {
      for (final v in vals) {
        if (v > maxVal) maxVal = v;
      }
    }

    for (final (vals, color) in series) {
      if (vals.isEmpty) continue;
      final pts = <Offset>[];
      if (vals.length == 1) {
        final y = size.height - 8 - (vals.first / maxVal) * (size.height - 16);
        pts.addAll([Offset(8, y), Offset(size.width - 8, y)]);
      } else {
        for (var i = 0; i < vals.length; i++) {
          final x = 6 + (i / (vals.length - 1)) * (size.width - 12);
          final y = size.height - 8 - (vals[i] / maxVal) * (size.height - 16);
          pts.add(Offset(x, y));
        }
      }
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 1; i < pts.length; i++) {
        path.lineTo(pts[i].dx, pts[i].dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: 0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
      for (final p in pts) {
        canvas.drawCircle(p, 2.5, Paint()..color = color);
        canvas.drawCircle(p, 1.2, Paint()..color = Colors.white);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MultiLinePainter oldDelegate) =>
      oldDelegate.series != series;
}

/// Biểu đồ cột đứng neon 3 màu (Hồng / Cyan / Xanh dương) giống cột giữa bên phải ảnh mẫu.
class SciFiGroupedBarChart extends StatelessWidget {
  const SciFiGroupedBarChart({required this.items, super.key});

  final List<({String label, int count, int amount, Color color})> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Text(
        'Chưa có dữ liệu giao dịch trong bộ lọc hiện tại.',
        style: AppTextStyles.bodySmall.copyWith(
          color: ReviewHudColors.textMuted,
        ),
      );
    }
    final maxAmount = items.fold<int>(
      1,
      (peak, item) => item.amount > peak ? item.amount : peak,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 112,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final item in items.take(5))
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          '${item.count}',
                          style: AppTextStyles.mono.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: item.color,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: FractionallySizedBox(
                              heightFactor: (item.amount / maxAmount).clamp(
                                0.14,
                                1.0,
                              ),
                              widthFactor: 0.56,
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      item.color,
                                      item.color.withValues(alpha: 0.25),
                                    ],
                                  ),
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(3),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: item.color.withValues(alpha: 0.4),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodySmall.copyWith(
                            fontSize: 10,
                            color: ReviewHudColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Thanh mini-sparkline cột nhỏ đặt bên phải mỗi dòng chỉ số trạng thái (giống khối giữa trái ảnh mẫu).
class MiniSparkBar extends StatelessWidget {
  const MiniSparkBar({required this.color, required this.ratio, super.key});

  final Color color;
  final double ratio;

  @override
  Widget build(BuildContext context) {
    final weights = [0.35, 0.55, 0.45, 0.72, 0.62, 0.88, 1.0];
    final scale = ratio.clamp(0.18, 1.0);
    return SizedBox(
      width: 44,
      height: 20,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (final w in weights)
            Container(
              width: 4,
              height: (20 * w * scale).clamp(3.0, 20.0),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(1.5),
              ),
            ),
        ],
      ),
    );
  }
}
