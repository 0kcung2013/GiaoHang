import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

/// Bảng màu Command Center HUD đồng bộ với tab Giám sát (`command_center.css`).
abstract final class ReviewHudColors {
  static const bgBase = Color(0xFF050D1F);
  static const bgDeep = Color(0xFF030816);
  static const mapBg = Color(0xFF040C1D);
  static const radialGlow = Color(0x2400B8FF);
  static const gridLine = Color(0x0C00D4FF);

  static const surface = Color(0xD9081730);
  static const surfaceStrong = Color(0xEB061227);
  static const surfaceSubtle = Color(0xAD051023);
  static const surfaceHover = Color(0x1F00E5FF);

  static const border = Color(0x3D00D4FF);
  static const borderStrong = Color(0x8500D4FF);
  static const borderSubtle = Color(0x2194C5FF);

  static const cyan = Color(0xFF00E5FF);
  static const blue = Color(0xFF38BDF8);
  static const emerald = Color(0xFF10E89B);
  static const amber = Color(0xFFF59E0B);
  static const red = Color(0xFFFF4D6A);
  static const violet = Color(0xFFA78BFA);
  static const slate = Color(0xFF94A3B8);

  static const text = Color(0xFFEAF6FF);
  static const textSecondary = Color(0xFFA8C7E2);
  static const textMuted = Color(0xFF6F94B8);

  static const tooltipBg = Color(0xF5040F22);
}

ThemeData reviewHudThemeData(ThemeData base) => base.copyWith(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: ReviewHudColors.bgBase,
  canvasColor: ReviewHudColors.surfaceStrong,
  cardColor: ReviewHudColors.surface,
  dividerColor: ReviewHudColors.borderSubtle,
  hoverColor: ReviewHudColors.surfaceHover,
  focusColor: ReviewHudColors.surfaceHover,
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: ReviewHudColors.surfaceSubtle,
    focusColor: ReviewHudColors.surfaceSubtle,
    hoverColor: const Color(0xFF0A1D3D),
    hintStyle: AppTextStyles.bodySmall.copyWith(
      color: ReviewHudColors.textMuted,
    ),
    labelStyle: AppTextStyles.bodyMedium.copyWith(
      color: ReviewHudColors.textSecondary,
    ),
    floatingLabelStyle: AppTextStyles.labelSmall.copyWith(
      color: ReviewHudColors.cyan,
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(6),
      borderSide: const BorderSide(color: ReviewHudColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(6),
      borderSide: const BorderSide(color: ReviewHudColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(6),
      borderSide: const BorderSide(color: ReviewHudColors.cyan, width: 1.5),
    ),
  ),
  textSelectionTheme: const TextSelectionThemeData(
    cursorColor: ReviewHudColors.cyan,
    selectionColor: Color(0x4400E5FF),
    selectionHandleColor: ReviewHudColors.cyan,
  ),
  colorScheme: ColorScheme.dark(
    primary: ReviewHudColors.cyan,
    onPrimary: const Color(0xFF03101E),
    secondary: ReviewHudColors.blue,
    surface: ReviewHudColors.surface,
    onSurface: ReviewHudColors.text,
    error: ReviewHudColors.red,
  ),
  textTheme: base.textTheme.apply(
    bodyColor: ReviewHudColors.text,
    displayColor: ReviewHudColors.text,
  ),
  iconTheme: const IconThemeData(color: ReviewHudColors.textSecondary),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(foregroundColor: ReviewHudColors.cyan),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: ReviewHudColors.text,
      side: const BorderSide(color: ReviewHudColors.border),
      backgroundColor: ReviewHudColors.surfaceStrong,
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: ReviewHudColors.cyan,
      foregroundColor: const Color(0xFF03101E),
    ),
  ),
  dialogTheme: base.dialogTheme.copyWith(
    backgroundColor: ReviewHudColors.surfaceStrong,
    titleTextStyle: AppTextStyles.headingMedium.copyWith(
      color: ReviewHudColors.text,
    ),
    contentTextStyle: AppTextStyles.bodyMedium.copyWith(
      color: ReviewHudColors.textSecondary,
    ),
  ),
  popupMenuTheme: base.popupMenuTheme.copyWith(
    color: ReviewHudColors.surfaceStrong.withValues(alpha: 1),
    surfaceTintColor: Colors.transparent,
    shape: const RoundedRectangleBorder(
      borderRadius: AppRadius.md,
      side: BorderSide(color: ReviewHudColors.border),
    ),
  ),
);

/// Nền navy đậm + hào quang cyan + lưới tọa độ tinh tế giống tab Giám sát.
class ReviewHudBackdrop extends StatelessWidget {
  const ReviewHudBackdrop({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          ReviewHudColors.bgDeep,
          ReviewHudColors.bgBase,
          Color(0xFF030917),
        ],
        stops: [0.0, 0.52, 1.0],
      ),
    ),
    child: CustomPaint(painter: const _HudGridPainter(), child: child),
  );
}

class _HudGridPainter extends CustomPainter {
  const _HudGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final radial = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.05),
        radius: 0.72,
        colors: const [ReviewHudColors.radialGlow, Colors.transparent],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, radial);

    final grid = Paint()
      ..color = ReviewHudColors.gridLine
      ..strokeWidth = 1;
    const step = 48.0;
    for (var x = step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (var y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
  }

  @override
  bool shouldRepaint(covariant _HudGridPainter oldDelegate) => false;
}

/// Khung panel kính mờ navy đậm kèm 2 góc ngoặc HUD phát sáng cyan.
class ReviewHudPanel extends StatelessWidget {
  const ReviewHudPanel({
    required this.child,
    this.padding = EdgeInsets.zero,
    this.cornerColor = ReviewHudColors.cyan,
    this.cornerSize = 10,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color cornerColor;
  final double cornerSize;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: _HudCornerPainter(
      color: cornerColor,
      cornerSize: cornerSize,
    ),
    child: Container(
      padding: padding,
      decoration: BoxDecoration(
        color: ReviewHudColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: ReviewHudColors.border),
        boxShadow: const [
          BoxShadow(color: Color(0x1400AEFF), blurRadius: 20, spreadRadius: -4),
        ],
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(5), child: child),
    ),
  );
}

class _HudCornerPainter extends CustomPainter {
  const _HudCornerPainter({required this.color, required this.cornerSize});

  final Color color;
  final double cornerSize;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final c = cornerSize;
    canvas.drawPath(
      Path()
        ..moveTo(0, c)
        ..lineTo(0, 0)
        ..lineTo(c, 0),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width - c, size.height)
        ..lineTo(size.width, size.height)
        ..lineTo(size.width, size.height - c),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _HudCornerPainter old) =>
      old.color != color || old.cornerSize != cornerSize;
}

/// Thẻ KPI HUD có số mono phát sáng, viền đáy màu ngữ nghĩa và góc HUD.
class ReviewHudKpiCard extends StatelessWidget {
  const ReviewHudKpiCard({
    required this.value,
    required this.label,
    required this.subtitle,
    required this.tone,
    this.onTap,
    this.selected = false,
    super.key,
  });

  final String value;
  final String label;
  final String subtitle;
  final Color tone;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: _HudCornerPainter(color: tone, cornerSize: 7),
    child: Material(
      color: selected ? tone.withValues(alpha: 0.14) : ReviewHudColors.surface,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: selected ? tone : ReviewHudColors.border),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        value,
                        maxLines: 1,
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 22,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                          color: tone,
                          shadows: [
                            Shadow(
                              color: tone.withValues(alpha: 0.45),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: ReviewHudColors.text,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0,
                        ),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: ReviewHudColors.textMuted,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(height: 2, color: tone),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Nút pill HUD giống `.cc-seg-btn` trên tab Giám sát.
class ReviewHudPillButton extends StatelessWidget {
  const ReviewHudPillButton({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? const Color(0x3300E5FF) : Colors.transparent,
    borderRadius: BorderRadius.circular(3),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(3),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(3),
          border: Border.all(
            color: selected ? const Color(0x7300E5FF) : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: selected
                    ? ReviewHudColors.cyan
                    : ReviewHudColors.textSecondary,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: AppTextStyles.labelSmall.copyWith(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0,
                color: selected
                    ? ReviewHudColors.cyan
                    : ReviewHudColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Màn trống bên phải trong chế độ Mô hình 3D (phong cách dark HUD).
class ReviewHudEmptyPanel extends StatelessWidget {
  const ReviewHudEmptyPanel({super.key});

  @override
  Widget build(BuildContext context) => ReviewHudPanel(
    padding: const EdgeInsets.all(20),
    child: Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: const Color(0x1F00E5FF),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: ReviewHudColors.borderStrong),
                    boxShadow: const [
                      BoxShadow(color: Color(0x3300E5FF), blurRadius: 18),
                    ],
                  ),
                  child: const Icon(
                    Icons.view_in_ar_rounded,
                    size: 28,
                    color: ReviewHudColors.cyan,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'CHỌN KHỐI HỒ SƠ ĐỂ XỬ LÝ',
                textAlign: TextAlign.center,
                style: AppTextStyles.headingSmall.copyWith(
                  color: ReviewHudColors.text,
                  letterSpacing: 0.6,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Bấm vào cột 1★ / 2★ / 3★ trên mô hình 3D để mở chi tiết theo lý do, sau đó chọn khối hồ sơ để xác minh và kết luận trực tiếp tại đây.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmall.copyWith(
                  color: ReviewHudColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: ReviewHudColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: ReviewHudColors.borderSubtle),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _HudStep(
                      step: '1',
                      tone: ReviewHudColors.red,
                      title: 'Chọn trạm tinh thể sao (1★ ưu tiên)',
                      subtitle:
                          'Vòng năng lượng quanh đế chia tỷ lệ Chưa nhận / Đang xử lý / Đã kết luận.',
                    ),
                    SizedBox(height: 12),
                    _HudStep(
                      step: '2',
                      tone: ReviewHudColors.amber,
                      title: 'Chọn viên pha lê hồ sơ trên đảo lý do',
                      subtitle:
                          'Pha lê nổi càng cao chờ càng lâu; màu tím đang có kháng cáo tài xế.',
                    ),
                    SizedBox(height: 12),
                    _HudStep(
                      step: '3',
                      tone: ReviewHudColors.emerald,
                      title: 'Đối chiếu & lưu kết luận ngay trong khung',
                      subtitle:
                          'Xem ảnh chứng từ, hành trình GPS, trao đổi 2 chiều và cập nhật điểm.',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  _HudKeyHint(keys: 'Kéo ngang', label: 'Xoay mô hình 3D'),
                  _HudKeyHint(keys: 'Cuộn', label: 'Phóng / thu'),
                  _HudKeyHint(keys: 'Esc', label: 'Đóng hồ sơ'),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _HudStep extends StatelessWidget {
  const _HudStep({
    required this.step,
    required this.tone,
    required this.title,
    required this.subtitle,
  });

  final String step;
  final Color tone;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: tone.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: tone.withValues(alpha: 0.65)),
        ),
        child: Text(
          step,
          style: AppTextStyles.mono.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: tone,
          ),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTextStyles.labelMedium.copyWith(
                color: ReviewHudColors.text,
                fontSize: 12.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: AppTextStyles.bodySmall.copyWith(
                color: ReviewHudColors.textMuted,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _HudKeyHint extends StatelessWidget {
  const _HudKeyHint({required this.keys, required this.label});

  final String keys;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: ReviewHudColors.surfaceStrong,
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: ReviewHudColors.border),
        ),
        child: Text(
          keys,
          style: AppTextStyles.mono.copyWith(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: ReviewHudColors.cyan,
          ),
        ),
      ),
      const SizedBox(width: 5),
      Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: ReviewHudColors.textMuted,
          fontSize: 11,
          letterSpacing: 0,
        ),
      ),
    ],
  );
}
