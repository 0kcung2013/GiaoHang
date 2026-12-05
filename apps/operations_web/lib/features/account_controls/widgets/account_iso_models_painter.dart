import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import 'account_group_hub.dart';

/// Kích thước bán trục của bệ kim cương 3D trên sân khấu 4D.
const double kAccountIsoPadRx = 46.0;
const double kAccountIsoPadRy = 24.0;

/// Tọa độ tâm của 4 bệ mô hình 3D isometric đảm bảo không chồng lấn thẻ callout ở mọi độ rộng >= 620px.
Offset accountGroupPlatformCenter(AccountUserGroup group, Size size) {
  final leftX = (size.width * 0.34).clamp(210.0, size.width * 0.36);
  final rightX = size.width - leftX;
  return switch (group) {
    AccountUserGroup.individual => Offset(leftX, size.height * 0.31),
    AccountUserGroup.business => Offset(rightX, size.height * 0.31),
    AccountUserGroup.unclassified => Offset(leftX, size.height * 0.74),
    AccountUserGroup.driver => Offset(rightX, size.height * 0.74),
  };
}

/// Chiều rộng thẻ callout nổi bám sát mép ngoài bệ 3D.
double accountGroupCalloutWidth(Size size) {
  final leftX = accountGroupPlatformCenter(
    AccountUserGroup.individual,
    size,
  ).dx;
  return (leftX - kAccountIsoPadRx - 18.0).clamp(146.0, 196.0);
}

/// CustomPainter vẽ sân khấu mô hình giả lập 4D (3D isometric + chuyển động thời gian thực):
/// - Lưới isometric có chiều sâu
/// - Lõi năng lượng 3D trung tâm quay & phát sóng
/// - 4 đường ống mạch isometric nối chính xác tới 4 bệ kim cương 3D kèm hạt năng lượng chuyển động
/// - 4 mô hình kiến trúc/vận hành 3D riêng biệt lơ lửng theo pha thời gian thực
class AccountIso4DPainter extends CustomPainter {
  const AccountIso4DPainter({
    required this.phase,
    required this.selectedGroup,
    required this.hoveredGroup,
    required this.activeRatio,
  });

  final double phase;
  final AccountUserGroup? selectedGroup;
  final AccountUserGroup? hoveredGroup;
  final double activeRatio;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.52);
    final accent = selectedGroup?.color ?? ReviewHudColors.cyan;
    final t = phase * math.pi * 2;

    // 1. Nền lưới isometric có chiều sâu
    _drawIsometricFloorGrid(canvas, size, center, accent);

    // 2. Đường mạch năng lượng 3D nối chính xác từ lõi trung tâm đến từng bệ 3D
    //    và đường chỉ dẫn (leader line) nối từ bệ 3D ra thẻ callout nổi.
    final calloutWidth = accountGroupCalloutWidth(size);
    for (final group in AccountUserGroup.values) {
      final target = accountGroupPlatformCenter(group, size);
      final isSelected = selectedGroup == group;
      final isHovered = hoveredGroup == group;
      _drawEnergyConduit(
        canvas: canvas,
        start: center,
        end: target.translate(0, 12),
        color: group.color,
        highlighted: isSelected || isHovered,
        strongGlow: isSelected,
        phase: phase,
      );
      final isLeft =
          group == AccountUserGroup.individual ||
          group == AccountUserGroup.unclassified;
      final padEdge = Offset(
        isLeft ? target.dx - kAccountIsoPadRx : target.dx + kAccountIsoPadRx,
        target.dy + 10,
      );
      final calloutEdge = Offset(
        isLeft ? 10.0 + calloutWidth : size.width - 10.0 - calloutWidth,
        target.dy - 4,
      );
      _drawCalloutLeader(
        canvas: canvas,
        from: padEdge,
        to: calloutEdge,
        color: group.color,
        highlighted: isSelected || isHovered,
      );
    }

    // 3. Vẽ 2 bệ phía trên trước (đúng thứ tự chiều sâu Z isometric)
    _drawPlatformAndModel(
      canvas: canvas,
      center: accountGroupPlatformCenter(AccountUserGroup.individual, size),
      group: AccountUserGroup.individual,
      t: t,
    );
    _drawPlatformAndModel(
      canvas: canvas,
      center: accountGroupPlatformCenter(AccountUserGroup.business, size),
      group: AccountUserGroup.business,
      t: t,
    );

    // 4. Vẽ lõi năng lượng 3D ở giữa
    _drawCentralCore3D(canvas: canvas, center: center, accent: accent, t: t);

    // 5. Vẽ 2 bệ phía dưới sau cùng (đứng trước lõi trung tâm theo phối cảnh)
    _drawPlatformAndModel(
      canvas: canvas,
      center: accountGroupPlatformCenter(AccountUserGroup.unclassified, size),
      group: AccountUserGroup.unclassified,
      t: t,
    );
    _drawPlatformAndModel(
      canvas: canvas,
      center: accountGroupPlatformCenter(AccountUserGroup.driver, size),
      group: AccountUserGroup.driver,
      t: t,
    );
  }

  void _drawIsometricFloorGrid(
    Canvas canvas,
    Size size,
    Offset center,
    Color accent,
  ) {
    final gridPaint = Paint()
      ..color = const Color(0x1300D4FF)
      ..strokeWidth = 0.9;

    const spacing = 34.0;
    const slope = 0.52;
    for (
      double x = -size.height * 2;
      x < size.width + size.height * 2;
      x += spacing
    ) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height / slope, size.height),
        gridPaint,
      );
      canvas.drawLine(
        Offset(x, 0),
        Offset(x - size.height / slope, size.height),
        gridPaint,
      );
    }

    // Vùng sáng trung tâm trên mặt sàn
    final spotlight = Rect.fromCenter(
      center: center,
      width: size.width * 0.65,
      height: size.height * 0.72,
    );
    canvas.drawOval(
      spotlight,
      Paint()
        ..shader = RadialGradient(
          colors: [
            accent.withValues(alpha: 0.14),
            const Color(0x0800B8FF),
            Colors.transparent,
          ],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(spotlight),
    );
  }

  void _drawEnergyConduit({
    required Canvas canvas,
    required Offset start,
    required Offset end,
    required Color color,
    required bool highlighted,
    required bool strongGlow,
    required double phase,
  }) {
    // Đường gãy góc isometric chạy từ lõi ra khớp vào cạnh bệ
    final elbow = Offset(start.dx + (end.dx - start.dx) * 0.46, end.dy);
    final points = [start, elbow, end];
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..lineTo(elbow.dx, elbow.dy)
      ..lineTo(end.dx, end.dy);

    // Ống nền tối tạo cảm giác rãnh cáp chìm trên sàn
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xAA030B18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strongGlow ? 7.5 : 5.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    if (highlighted) {
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: strongGlow ? 0.34 : 0.18)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strongGlow ? 10 : 6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(
          alpha: strongGlow
              ? 0.95
              : highlighted
              ? 0.72
              : 0.36,
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = strongGlow ? 2.2 : 1.3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Chấm khớp nối tại điểm gãy góc
    canvas.drawCircle(
      elbow,
      strongGlow ? 3.5 : 2.3,
      Paint()..color = color.withValues(alpha: strongGlow ? 1.0 : 0.65),
    );

    // Hạt năng lượng 4D di chuyển liên tục dọc theo đường mạch
    final pulseCount = strongGlow ? 3 : 1;
    final speed = strongGlow ? 2.0 : 1.0;
    for (var i = 0; i < pulseCount; i++) {
      final p = ((phase * speed) + i / pulseCount) % 1.0;
      final pos = _samplePolyline(points, p);
      canvas.drawCircle(
        pos,
        strongGlow ? 7.0 : 4.5,
        Paint()..color = color.withValues(alpha: strongGlow ? 0.38 : 0.22),
      );
      canvas.drawCircle(
        pos,
        strongGlow ? 3.0 : 2.0,
        Paint()
          ..color = Colors.white.withValues(alpha: strongGlow ? 0.96 : 0.78),
      );
    }
  }

  void _drawCalloutLeader({
    required Canvas canvas,
    required Offset from,
    required Offset to,
    required Color color,
    required bool highlighted,
  }) {
    final midX = (from.dx + to.dx) / 2;
    final path = Path()
      ..moveTo(from.dx, from.dy)
      ..lineTo(midX, to.dy)
      ..lineTo(to.dx, to.dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: highlighted ? 0.85 : 0.38)
        ..style = PaintingStyle.stroke
        ..strokeWidth = highlighted ? 1.6 : 1.0,
    );
    canvas.drawCircle(
      from,
      highlighted ? 3.0 : 2.0,
      Paint()..color = color.withValues(alpha: highlighted ? 1.0 : 0.6),
    );
  }

  Offset _samplePolyline(List<Offset> pts, double t) {
    final segs = <double>[];
    var total = 0.0;
    for (var i = 0; i < pts.length - 1; i++) {
      final d = (pts[i + 1] - pts[i]).distance;
      segs.add(d);
      total += d;
    }
    if (total <= 0) return pts.first;
    var dist = t * total;
    for (var i = 0; i < segs.length; i++) {
      if (dist <= segs[i] || i == segs.length - 1) {
        final localT = segs[i] <= 0 ? 0.0 : (dist / segs[i]).clamp(0.0, 1.0);
        return Offset.lerp(pts[i], pts[i + 1], localT)!;
      }
      dist -= segs[i];
    }
    return pts.last;
  }

  void _drawCentralCore3D({
    required Canvas canvas,
    required Offset center,
    required Color accent,
    required double t,
  }) {
    final hoverFloat = math.sin(t * 2) * 2.5;

    // Vòng sonar giãn nở 4D trên mặt sàn trung tâm
    final ripplePhase = (phase * 1.5) % 1.0;
    final rippleRx = 42 + ripplePhase * 32;
    final rippleRy = rippleRx * 0.52;
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(0, 14),
        width: rippleRx * 2,
        height: rippleRy * 2,
      ),
      Paint()
        ..color = accent.withValues(alpha: (1 - ripplePhase) * 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // Đế trụ tròn isometric 2 tầng
    _drawIsoDisc(
      canvas: canvas,
      center: center.translate(0, 16),
      rx: 46,
      ry: 24,
      depth: 8,
      topColor: const Color(0xFF0C223F),
      sideColor: const Color(0xFF051126),
      rimColor: accent.withValues(alpha: 0.72),
    );
    _drawIsoDisc(
      canvas: canvas,
      center: center.translate(0, 9),
      rx: 34,
      ry: 17,
      depth: 5,
      topColor: Color.lerp(const Color(0xFF0E294A), accent, 0.25)!,
      sideColor: const Color(0xFF07172E),
      rimColor: accent,
    );

    // Vòng quỹ đạo dữ liệu xoay quanh trục 3D
    canvas.save();
    canvas.translate(center.dx, center.dy + 2);
    final orbitRect = Rect.fromCenter(
      center: Offset.zero,
      width: 84,
      height: 42,
    );
    for (var i = 0; i < 4; i++) {
      final startAngle = t + i * (math.pi / 2);
      canvas.drawArc(
        orbitRect,
        startAngle,
        math.pi / 4,
        false,
        Paint()
          ..color = accent.withValues(alpha: 0.58)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.restore();

    // Cột ánh sáng hologram phát từ đế lên quả cầu lõi
    final beamPath = Path()
      ..moveTo(center.dx - 22, center.dy + 8)
      ..lineTo(center.dx - 16, center.dy - 36 + hoverFloat)
      ..lineTo(center.dx + 16, center.dy - 36 + hoverFloat)
      ..lineTo(center.dx + 22, center.dy + 8)
      ..close();
    canvas.drawPath(
      beamPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            accent.withValues(alpha: 0.34),
            accent.withValues(alpha: 0.04),
          ],
        ).createShader(Rect.fromLTWH(center.dx - 24, center.dy - 40, 48, 52)),
    );

    // Quả cầu lõi phát sáng 3D (như quả cầu năng lượng trung tâm trong ảnh mẫu)
    final orbCenter = Offset(center.dx, center.dy - 14 + hoverFloat);
    canvas.drawCircle(
      orbCenter,
      30,
      Paint()..color = accent.withValues(alpha: 0.26),
    );
    canvas.drawCircle(
      orbCenter,
      23,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.4),
          colors: [
            Colors.white.withValues(alpha: 0.92),
            accent,
            Color.lerp(accent, const Color(0xFF04142B), 0.72)!,
          ],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(Rect.fromCircle(center: orbCenter, radius: 23)),
    );
    // Vòng tỷ lệ hoạt động quanh quả cầu
    canvas.drawArc(
      Rect.fromCircle(center: orbCenter, radius: 27),
      -math.pi / 2,
      math.pi * 2 * activeRatio.clamp(0.05, 1.0),
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawPlatformAndModel({
    required Canvas canvas,
    required Offset center,
    required AccountUserGroup group,
    required double t,
  }) {
    final isSelected = selectedGroup == group;
    final isHovered = hoveredGroup == group;
    final color = group.color;
    final phaseOffset = group.index * 1.4;
    final bob = math.sin(t * 2 + phaseOffset) * (isSelected ? 3.5 : 1.8);
    final lift =
        (isSelected
            ? -7.0
            : isHovered
            ? -3.5
            : 0.0) +
        bob;

    final padCenter = Offset(center.dx, center.dy + 12);

    // Hào quang phát sáng mạnh dưới bệ khi được chọn (giống bệ xanh rực trong ảnh mẫu)
    if (isSelected || isHovered) {
      final glowRect = Rect.fromCenter(
        center: padCenter.translate(0, 6),
        width: isSelected ? 142 : 124,
        height: isSelected ? 78 : 66,
      );
      canvas.drawOval(
        glowRect,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: isSelected ? 0.52 : 0.25),
              color.withValues(alpha: isSelected ? 0.16 : 0.06),
              Colors.transparent,
            ],
          ).createShader(glowRect),
      );
    }

    // Sóng radar mở rộng quanh bệ đang chọn
    if (isSelected) {
      final wave = (phase * 2) % 1.0;
      _drawIsoDiamondOutline(
        canvas: canvas,
        center: padCenter.translate(0, 4),
        rx: 56 + wave * 18,
        ry: 30 + wave * 10,
        color: color.withValues(alpha: (1 - wave) * 0.6),
        strokeWidth: 1.5,
      );
    }

    // Bệ kim cương 3D isometric có độ dày & viền neon
    _drawIsoDiamondSlab(
      canvas: canvas,
      center: padCenter,
      rx: kAccountIsoPadRx,
      ry: kAccountIsoPadRy,
      thickness: 10,
      color: color,
      lit: isSelected,
      hovered: isHovered,
    );

    // Bóng đổ mềm trên mặt bệ
    canvas.drawOval(
      Rect.fromCenter(
        center: padCenter.translate(0, -1),
        width: 62,
        height: 28,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.42),
    );

    // Mô hình 3D đặc trưng cho từng nhóm người dùng (nổi lên theo trục Z)
    final modelOrigin = Offset(padCenter.dx, padCenter.dy - 4 + lift);
    switch (group) {
      case AccountUserGroup.individual:
        _drawIndividualModel3D(canvas, modelOrigin, color, t, isSelected);
      case AccountUserGroup.business:
        _drawBusinessTowersModel3D(canvas, modelOrigin, color, t, isSelected);
      case AccountUserGroup.unclassified:
        _drawUnclassifiedVaultModel3D(
          canvas,
          modelOrigin,
          color,
          t,
          isSelected,
        );
      case AccountUserGroup.driver:
        _drawDriverFleetModel3D(canvas, modelOrigin, color, t, isSelected);
    }
  }

  /// 1. Mô hình 3D Khách cá nhân: Ngôi nhà thông minh + khối kiện hàng hologram lơ lửng
  void _drawIndividualModel3D(
    Canvas canvas,
    Offset o,
    Color color,
    double t,
    bool lit,
  ) {
    // Khối nhà chính
    _drawIsoBox(
      canvas: canvas,
      base: o.translate(-2, 4),
      rx: 22,
      ry: 12,
      height: 24,
      color: color,
      lit: lit,
      windows: 2,
    );
    // Khối nhà phụ (hiên / garage)
    _drawIsoBox(
      canvas: canvas,
      base: o.translate(18, 9),
      rx: 11,
      ry: 6,
      height: 13,
      color: color,
      lit: lit,
    );
    // Kiện hàng hologram lơ lửng phía trên mái
    final parcelLift = math.sin(t * 3) * 3.0;
    _drawIsoBox(
      canvas: canvas,
      base: o.translate(-2, -26 + parcelLift),
      rx: 10,
      ry: 5.5,
      height: 11,
      color: Colors.white,
      edgeOverride: color,
      lit: true,
    );
  }

  /// 2. Mô hình 3D Doanh nghiệp / shop: Cụm cao ốc thương mại phát sáng (như ảnh mẫu!)
  void _drawBusinessTowersModel3D(
    Canvas canvas,
    Offset o,
    Color color,
    double t,
    bool lit,
  ) {
    // 5 tòa tháp xếp tầng theo chiều sâu isometric
    _drawIsoBox(
      canvas: canvas,
      base: o.translate(-14, -2),
      rx: 10,
      ry: 5.5,
      height: 30,
      color: color,
      lit: lit,
      windows: 4,
    );
    _drawIsoBox(
      canvas: canvas,
      base: o.translate(6, -5),
      rx: 11,
      ry: 6,
      height: 38,
      color: color,
      lit: lit,
      windows: 5,
    );
    _drawIsoBox(
      canvas: canvas,
      base: o.translate(-22, 9),
      rx: 9,
      ry: 5,
      height: 19,
      color: color,
      lit: lit,
      windows: 2,
    );
    _drawIsoBox(
      canvas: canvas,
      base: o.translate(0, 8),
      rx: 12,
      ry: 6.5,
      height: 26,
      color: color,
      lit: lit,
      windows: 3,
    );
    _drawIsoBox(
      canvas: canvas,
      base: o.translate(20, 7),
      rx: 9,
      ry: 5,
      height: 21,
      color: color,
      lit: lit,
      windows: 2,
    );
    // Đèn hải đăng trên đỉnh tháp cao nhất
    final beacon = o.translate(6, -50);
    canvas.drawLine(
      o.translate(6, -43),
      beacon,
      Paint()
        ..color = color
        ..strokeWidth = 1.4,
    );
    final pulse = 0.55 + 0.45 * math.sin(t * 4);
    canvas.drawCircle(
      beacon,
      5.5 * pulse,
      Paint()..color = color.withValues(alpha: 0.4),
    );
    canvas.drawCircle(beacon, 2.2, Paint()..color = Colors.white);
  }

  /// 3. Mô hình 3D Chưa phân loại: Cụm khối dữ liệu hologram 3D + vòng quét định danh
  void _drawUnclassifiedVaultModel3D(
    Canvas canvas,
    Offset o,
    Color color,
    double t,
    bool lit,
  ) {
    // 2 khối máy chủ dữ liệu thấp bên cạnh
    _drawIsoBox(
      canvas: canvas,
      base: o.translate(-17, 6),
      rx: 9,
      ry: 5,
      height: 15,
      color: color,
      lit: lit,
      windows: 2,
    );
    _drawIsoBox(
      canvas: canvas,
      base: o.translate(17, 6),
      rx: 9,
      ry: 5,
      height: 15,
      color: color,
      lit: lit,
      windows: 2,
    );
    // Khối lõi định danh trung tâm nổi lên + vòng quét hologram 4D
    final floatY = math.sin(t * 2.5) * 3.0;
    _drawIsoBox(
      canvas: canvas,
      base: o.translate(0, -4 + floatY),
      rx: 14,
      ry: 7.5,
      height: 24,
      color: color,
      lit: true,
      windows: 3,
    );
    // Vòng quét ngang di chuyển lên xuống dọc khối lõi
    final scanY = -4 + floatY - ((phase * 2) % 1.0) * 24;
    _drawIsoDiamondOutline(
      canvas: canvas,
      center: o.translate(0, scanY),
      rx: 19,
      ry: 10,
      color: Colors.white.withValues(alpha: 0.85),
      strokeWidth: 1.5,
    );
  }

  /// 4. Mô hình 3D Tài xế vận hành: Trạm điều phối đội xe (3 khoang xe giao hàng + mái vòm)
  void _drawDriverFleetModel3D(
    Canvas canvas,
    Offset o,
    Color color,
    double t,
    bool lit,
  ) {
    // 3 khối xe / khoang điều phối xếp hàng ngang theo phối cảnh isometric
    for (var i = -1; i <= 1; i++) {
      final dx = i * 16.0;
      final dy = i * 6.0;
      _drawIsoBox(
        canvas: canvas,
        base: o.translate(dx, 6 + dy * 0.4),
        rx: 7.5,
        ry: 4.5,
        height: 12,
        color: color,
        lit: lit,
      );
      // Đèn pha mini trước mũi xe
      canvas.drawCircle(
        o.translate(dx + 5, 4 + dy * 0.4),
        1.8,
        Paint()..color = Colors.white.withValues(alpha: 0.9),
      );
    }
    // Mái vòm trạm điều phối phía trên (giống mái trạm sạc trong ảnh mẫu)
    _drawIsoBox(
      canvas: canvas,
      base: o.translate(0, -14),
      rx: 26,
      ry: 13,
      height: 4,
      color: color,
      lit: true,
    );
    // Trụ chống mái
    final pillarPaint = Paint()
      ..color = color.withValues(alpha: 0.75)
      ..strokeWidth = 1.6;
    canvas.drawLine(o.translate(-18, -10), o.translate(-18, 6), pillarPaint);
    canvas.drawLine(o.translate(18, -10), o.translate(18, 6), pillarPaint);

    // Tín hiệu GPS nhấp nháy trên mái trạm
    final gpsPulse = 0.5 + 0.5 * math.sin(t * 3.5);
    canvas.drawOval(
      Rect.fromCenter(
        center: o.translate(0, -23),
        width: 14 + gpsPulse * 10,
        height: 7 + gpsPulse * 5,
      ),
      Paint()
        ..color = color.withValues(alpha: 0.45 * (1 - gpsPulse * 0.4))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawCircle(o.translate(0, -23), 2.5, Paint()..color = Colors.white);
  }

  void _drawIsoDisc({
    required Canvas canvas,
    required Offset center,
    required double rx,
    required double ry,
    required double depth,
    required Color topColor,
    required Color sideColor,
    required Color rimColor,
  }) {
    final sideRect = Rect.fromCenter(
      center: center.translate(0, depth),
      width: rx * 2,
      height: ry * 2,
    );
    canvas.drawOval(sideRect, Paint()..color = sideColor);
    canvas.drawRect(
      Rect.fromLTRB(
        center.dx - rx,
        center.dy,
        center.dx + rx,
        center.dy + depth,
      ),
      Paint()..color = sideColor,
    );
    final topRect = Rect.fromCenter(
      center: center,
      width: rx * 2,
      height: ry * 2,
    );
    canvas.drawOval(topRect, Paint()..color = topColor);
    canvas.drawOval(
      topRect,
      Paint()
        ..color = rimColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  void _drawIsoDiamondSlab({
    required Canvas canvas,
    required Offset center,
    required double rx,
    required double ry,
    required double thickness,
    required Color color,
    required bool lit,
    required bool hovered,
  }) {
    final top = Offset(center.dx, center.dy - ry);
    final right = Offset(center.dx + rx, center.dy);
    final bottom = Offset(center.dx, center.dy + ry);
    final left = Offset(center.dx - rx, center.dy);

    final leftSide = Path()
      ..moveTo(left.dx, left.dy)
      ..lineTo(bottom.dx, bottom.dy)
      ..lineTo(bottom.dx, bottom.dy + thickness)
      ..lineTo(left.dx, left.dy + thickness)
      ..close();
    final rightSide = Path()
      ..moveTo(bottom.dx, bottom.dy)
      ..lineTo(right.dx, right.dy)
      ..lineTo(right.dx, right.dy + thickness)
      ..lineTo(bottom.dx, bottom.dy + thickness)
      ..close();
    final topFace = Path()
      ..moveTo(top.dx, top.dy)
      ..lineTo(right.dx, right.dy)
      ..lineTo(bottom.dx, bottom.dy)
      ..lineTo(left.dx, left.dy)
      ..close();

    canvas.drawPath(
      leftSide,
      Paint()
        ..color = lit
            ? Color.lerp(const Color(0xFF0A1D36), color, 0.36)!
            : const Color(0xFF071429),
    );
    canvas.drawPath(
      rightSide,
      Paint()
        ..color = lit
            ? Color.lerp(const Color(0xFF07152B), color, 0.24)!
            : const Color(0xFF040D1E),
    );
    canvas.drawPath(
      topFace,
      Paint()
        ..shader =
            LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: lit
                  ? [
                      Color.lerp(const Color(0xFF102B4D), color, 0.42)!,
                      Color.lerp(const Color(0xFF07162E), color, 0.18)!,
                    ]
                  : [const Color(0xFF0F2544), const Color(0xFF08162D)],
            ).createShader(
              Rect.fromCenter(center: center, width: rx * 2, height: ry * 2),
            ),
    );

    canvas.drawPath(
      topFace,
      Paint()
        ..color = color.withValues(
          alpha: lit
              ? 0.98
              : hovered
              ? 0.72
              : 0.45,
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = lit ? 2.0 : 1.2,
    );
  }

  void _drawIsoDiamondOutline({
    required Canvas canvas,
    required Offset center,
    required double rx,
    required double ry,
    required Color color,
    required double strokeWidth,
  }) {
    final path = Path()
      ..moveTo(center.dx, center.dy - ry)
      ..lineTo(center.dx + rx, center.dy)
      ..lineTo(center.dx, center.dy + ry)
      ..lineTo(center.dx - rx, center.dy)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );
  }

  /// Vẽ 1 khối hộp 3D isometric có đủ mặt đỉnh, mặt trái, mặt phải, viền sáng và cửa sổ.
  void _drawIsoBox({
    required Canvas canvas,
    required Offset base,
    required double rx,
    required double ry,
    required double height,
    required Color color,
    Color? edgeOverride,
    required bool lit,
    int windows = 0,
  }) {
    final edgeColor = edgeOverride ?? color;
    final bTop = Offset(base.dx, base.dy - ry);
    final bRight = Offset(base.dx + rx, base.dy);
    final bBottom = Offset(base.dx, base.dy + ry);
    final bLeft = Offset(base.dx - rx, base.dy);

    final tTop = bTop.translate(0, -height);
    final tRight = bRight.translate(0, -height);
    final tBottom = bBottom.translate(0, -height);
    final tLeft = bLeft.translate(0, -height);

    final leftFace = Path()
      ..moveTo(tLeft.dx, tLeft.dy)
      ..lineTo(tBottom.dx, tBottom.dy)
      ..lineTo(bBottom.dx, bBottom.dy)
      ..lineTo(bLeft.dx, bLeft.dy)
      ..close();
    final rightFace = Path()
      ..moveTo(tBottom.dx, tBottom.dy)
      ..lineTo(tRight.dx, tRight.dy)
      ..lineTo(bRight.dx, bRight.dy)
      ..lineTo(bBottom.dx, bBottom.dy)
      ..close();
    final topFace = Path()
      ..moveTo(tTop.dx, tTop.dy)
      ..lineTo(tRight.dx, tRight.dy)
      ..lineTo(tBottom.dx, tBottom.dy)
      ..lineTo(tLeft.dx, tLeft.dy)
      ..close();

    canvas.drawPath(
      leftFace,
      Paint()
        ..color = Color.lerp(
          const Color(0xFF0C1E38),
          color,
          lit ? 0.42 : 0.24,
        )!,
    );
    canvas.drawPath(
      rightFace,
      Paint()
        ..color = Color.lerp(
          const Color(0xFF071428),
          color,
          lit ? 0.28 : 0.14,
        )!,
    );
    canvas.drawPath(
      topFace,
      Paint()
        ..color = Color.lerp(
          const Color(0xFF1A3A60),
          color,
          lit ? 0.65 : 0.40,
        )!,
    );

    // Đường cửa sổ sáng ngang trên mặt trái/phải tạo độ chi tiết kiến trúc
    if (windows > 0) {
      final winPaint = Paint()
        ..color = Colors.white.withValues(alpha: lit ? 0.52 : 0.28)
        ..strokeWidth = 1.2;
      for (var i = 1; i <= windows; i++) {
        final frac = i / (windows + 1);
        final y = height * frac;
        final l1 = Offset.lerp(bLeft, bBottom, 0.2)!.translate(0, -y);
        final l2 = Offset.lerp(bLeft, bBottom, 0.8)!.translate(0, -y);
        canvas.drawLine(l1, l2, winPaint);
        final r1 = Offset.lerp(bBottom, bRight, 0.2)!.translate(0, -y);
        final r2 = Offset.lerp(bBottom, bRight, 0.8)!.translate(0, -y);
        canvas.drawLine(r1, r2, winPaint);
      }
    }

    final borderPaint = Paint()
      ..color = edgeColor.withValues(alpha: lit ? 0.9 : 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.95;
    canvas.drawPath(topFace, borderPaint);
    canvas.drawLine(tLeft, bLeft, borderPaint);
    canvas.drawLine(tBottom, bBottom, borderPaint);
    canvas.drawLine(tRight, bRight, borderPaint);
  }

  @override
  bool shouldRepaint(covariant AccountIso4DPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.selectedGroup != selectedGroup ||
      oldDelegate.hoveredGroup != hoveredGroup ||
      oldDelegate.activeRatio != activeRatio;
}
