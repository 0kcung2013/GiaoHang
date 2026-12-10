import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

/// Hệ design tokens giao diện sáng sạch (Light Operations Workspace) cho CSKH Công việc & Sự cố.
abstract final class SupportWorkColors {
  // === Nền & Panel (Canvas xám mát + Thẻ trắng sắc nét) ===
  static const bgPage = Color(0xFFF6F8FB);
  static const gridLine = Color(0x00000000);
  static const panel = Color(0xFFFFFFFF);
  static const panelElevated = Color(0xFFF1F5F9);
  static const selectedRow = Color(0xFFF0F9FF);
  static const modalOverlay = Color(0x730F172A);

  // === Đổ bóng siêu nhẹ tạo phân tầng thẻ trên nền sáng ===
  static const cardShadow = <BoxShadow>[
    BoxShadow(
      color: Color(0x0A0F172A),
      blurRadius: 8,
      offset: Offset(0, 2),
    ),
  ];

  // === Viền mảnh sạch ===
  static const border = Color(0xFFE2E8F0);
  static const borderStrong = Color(0xFFCBD5E1);

  // === Chữ độ tương phản cao trên nền sáng ===
  static const text = Color(0xFF0F172A);
  static const textSecondary = Color(0xFF475569);
  static const textMuted = Color(0xFF64748B);
  static const textOnCyan = Color(0xFFFFFFFF);

  // === Màu nhấn chính (Ocean Blue chuyên nghiệp, dễ đọc trên nền trắng) ===
  static const cyan = Color(0xFF0284C7);
  static const cyanSoft = Color(0xFFE0F2FE);
  static const cyanBorder = Color(0xFF7DD3FC);
  static const cyanGlow = Color(0x1A0284C7);

  // === Bong bóng chat của CSKH (xanh chủ đạo chữ trắng sắc nét) ===
  static const ownBubble = Color(0xFF0284C7);
  static const ownBubbleBorder = Color(0xFF0284C7);

  // === Ngữ nghĩa (Thành công / Đang chờ / Lỗi — tối ưu nền sáng) ===
  static const success = Color(0xFF059669);
  static const successSoft = Color(0xFFDCFCE7);
  static const successBorder = Color(0xFF86EFAC);

  static const warning = Color(0xFFB45309);
  static const warningSoft = Color(0xFFFEF3C7);
  static const warningBorder = Color(0xFFFCD34D);

  static const error = Color(0xFFDC2626);
  static const errorSoft = Color(0xFFFEE2E2);
  static const errorBorder = Color(0xFFFCA5A5);

  static const neutralSoft = Color(0xFFF1F5F9);
  static const neutralBorder = Color(0xFFCBD5E1);
}

/// Kiểu chữ chuẩn hóa cho tab Công việc: Be Vietnam Pro + JetBrains Mono.
abstract final class SupportWorkText {
  static const fontSans = 'Be Vietnam Pro';
  static const fontMono = 'JetBrains Mono';
  static final _sansFallback = [
    ?AppTextStyles.bodyMedium.fontFamily,
    'Plus Jakarta Sans',
    'sans-serif',
  ];
  static const _monoFallback = ['JetBrains Mono', 'monospace'];
  static const tabular = [FontFeature.tabularFigures()];

  static TextStyle sans({
    double fontSize = 13.5,
    FontWeight fontWeight = FontWeight.w400,
    Color color = SupportWorkColors.text,
    double? height,
    double? letterSpacing,
    TextDecoration? decoration,
  }) => TextStyle(
    fontFamily: fontSans,
    fontFamilyFallback: _sansFallback,
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
    decoration: decoration,
    decorationColor: color,
  );

  static TextStyle mono({
    double fontSize = 12,
    FontWeight fontWeight = FontWeight.w500,
    Color color = SupportWorkColors.textSecondary,
    double? height,
    bool tabularNums = true,
  }) => TextStyle(
    fontFamily: fontMono,
    fontFamilyFallback: _monoFallback,
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
    height: height,
    fontFeatures: tabularNums ? tabular : null,
  );
}

/// Bo góc thống nhất hiện đại, dịu mắt.
abstract final class SupportWorkRadius {
  static const control = 8.0;
  static const modal = 12.0;
  static const bubble = 14.0;
  static const pill = 999.0;

  static const controlBorder = BorderRadius.all(Radius.circular(control));
  static const modalBorder = BorderRadius.all(Radius.circular(modal));
  static const pillBorder = BorderRadius.all(Radius.circular(pill));
}

/// Focus ring 2px cyan rõ ràng cho điều hướng bằng bàn phím.
WidgetStateProperty<BorderSide?> supportWorkFocusSide(
  Color defaultColor, {
  Color? hoverColor,
  double width = 1,
}) => WidgetStateProperty.resolveWith((states) {
  if (states.contains(WidgetState.focused)) {
    return const BorderSide(color: SupportWorkColors.cyan, width: 2);
  }
  if (hoverColor != null && states.contains(WidgetState.hovered)) {
    return BorderSide(color: hoverColor, width: width);
  }
  return BorderSide(color: defaultColor, width: width);
});

/// Kiểm tra widget có đang nằm trong workspace CSKH dùng bảng màu SupportWorkColors không.
bool isSupportWorkSurface(BuildContext context) =>
    Theme.of(context).colorScheme.primary == SupportWorkColors.cyan ||
    Theme.of(context).brightness == Brightness.dark;

/// Thời lượng chuyển động tôn trọng `prefers-reduced-motion`.
Duration supportWorkMotion(BuildContext context, [int ms = 150]) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: ms);

/// Theme sáng đồng nhất cho CSKH Công việc, Sự cố và các popup mở từ đó.
ThemeData supportWorkThemeData(ThemeData base) {
  final scheme = ColorScheme.light(
    primary: SupportWorkColors.cyan,
    onPrimary: SupportWorkColors.textOnCyan,
    secondary: SupportWorkColors.cyan,
    onSecondary: SupportWorkColors.textOnCyan,
    surface: SupportWorkColors.panel,
    onSurface: SupportWorkColors.text,
    onSurfaceVariant: SupportWorkColors.textSecondary,
    surfaceContainerLowest: SupportWorkColors.panel,
    surfaceContainer: SupportWorkColors.bgPage,
    surfaceContainerHigh: SupportWorkColors.panelElevated,
    outline: SupportWorkColors.border,
    outlineVariant: SupportWorkColors.borderStrong,
    error: SupportWorkColors.error,
    onError: SupportWorkColors.textOnCyan,
  );
  return base.copyWith(
    brightness: Brightness.light,
    colorScheme: scheme,
    scaffoldBackgroundColor: SupportWorkColors.bgPage,
    canvasColor: SupportWorkColors.panel,
    cardColor: SupportWorkColors.panel,
    dividerColor: SupportWorkColors.border,
    hoverColor: SupportWorkColors.panelElevated,
    focusColor: SupportWorkColors.cyanSoft,
    splashColor: SupportWorkColors.cyanSoft,
    textTheme: base.textTheme.apply(
      fontFamily: SupportWorkText.fontSans,
      bodyColor: SupportWorkColors.text,
      displayColor: SupportWorkColors.text,
    ),
    iconTheme: const IconThemeData(
      color: SupportWorkColors.textSecondary,
      size: 18,
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: SupportWorkColors.cyan,
      selectionColor: Color(0x330284C7),
      selectionHandleColor: SupportWorkColors.cyan,
    ),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: SupportWorkColors.bgPage,
      hoverColor: SupportWorkColors.bgPage,
      hintStyle: SupportWorkText.sans(
        fontSize: 13,
        color: SupportWorkColors.textMuted,
      ),
      labelStyle: SupportWorkText.sans(
        fontSize: 13,
        color: SupportWorkColors.textSecondary,
      ),
      floatingLabelStyle: SupportWorkText.sans(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: SupportWorkColors.cyan,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: const OutlineInputBorder(
        borderRadius: SupportWorkRadius.controlBorder,
        borderSide: BorderSide(color: SupportWorkColors.borderStrong),
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: SupportWorkRadius.controlBorder,
        borderSide: BorderSide(color: SupportWorkColors.borderStrong),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: SupportWorkRadius.controlBorder,
        borderSide: BorderSide(color: SupportWorkColors.cyan, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return SupportWorkColors.cyan.withValues(alpha: 0.4);
          }
          if (states.contains(WidgetState.hovered)) {
            return const Color(0xFF0369A1);
          }
          return SupportWorkColors.cyan;
        }),
        foregroundColor: WidgetStateProperty.all(SupportWorkColors.textOnCyan),
        elevation: WidgetStateProperty.all(0),
        minimumSize: WidgetStateProperty.all(const Size(40, 36)),
        padding: WidgetStateProperty.all(
          const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
        shape: WidgetStateProperty.all(
          const RoundedRectangleBorder(
            borderRadius: SupportWorkRadius.controlBorder,
          ),
        ),
        side: supportWorkFocusSide(Colors.transparent),
        textStyle: WidgetStateProperty.all(
          SupportWorkText.sans(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: SupportWorkColors.textOnCyan,
          ),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.all(SupportWorkColors.text),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.hovered)
              ? SupportWorkColors.panelElevated
              : Colors.transparent,
        ),
        elevation: WidgetStateProperty.all(0),
        minimumSize: WidgetStateProperty.all(const Size(40, 36)),
        padding: WidgetStateProperty.all(
          const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
        side: supportWorkFocusSide(
          SupportWorkColors.borderStrong,
          hoverColor: SupportWorkColors.cyanBorder,
        ),
        shape: WidgetStateProperty.all(
          const RoundedRectangleBorder(
            borderRadius: SupportWorkRadius.controlBorder,
          ),
        ),
        textStyle: WidgetStateProperty.all(
          SupportWorkText.sans(fontSize: 12.5, fontWeight: FontWeight.w600),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.all(SupportWorkColors.cyan),
        overlayColor: WidgetStateProperty.all(SupportWorkColors.cyanSoft),
        minimumSize: WidgetStateProperty.all(const Size(36, 34)),
        padding: WidgetStateProperty.all(
          const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        ),
        shape: WidgetStateProperty.all(
          const RoundedRectangleBorder(
            borderRadius: SupportWorkRadius.controlBorder,
          ),
        ),
        side: supportWorkFocusSide(Colors.transparent),
        textStyle: WidgetStateProperty.all(
          SupportWorkText.sans(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: SupportWorkColors.cyan,
          ),
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: SupportWorkColors.panel,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: SupportWorkRadius.modalBorder,
        side: BorderSide(color: SupportWorkColors.borderStrong),
      ),
      titleTextStyle: SupportWorkText.sans(
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
      contentTextStyle: SupportWorkText.sans(
        fontSize: 13.5,
        color: SupportWorkColors.textSecondary,
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: SupportWorkColors.panel,
      surfaceTintColor: Colors.transparent,
      elevation: 4,
      shadowColor: const Color(0x1F0F172A),
      shape: const RoundedRectangleBorder(
        borderRadius: SupportWorkRadius.controlBorder,
        side: BorderSide(color: SupportWorkColors.borderStrong),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? SupportWorkColors.cyan
            : Colors.transparent,
      ),
      checkColor: WidgetStateProperty.all(SupportWorkColors.textOnCyan),
      side: const BorderSide(color: SupportWorkColors.cyanBorder, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
  );
}

/// Nền trang tối phẳng sạch, không lưới gây nhiễu thị giác.
class SupportWorkBackdrop extends StatelessWidget {
  const SupportWorkBackdrop({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      ColoredBox(color: SupportWorkColors.bgPage, child: child);
}

/// Panel tối phẳng, viền mảnh; mặc định tắt góc khung HUD để giảm nhiễu.
class SupportWorkPanel extends StatelessWidget {
  const SupportWorkPanel({
    required this.child,
    this.padding = EdgeInsets.zero,
    this.borderColor = SupportWorkColors.border,
    this.radius = SupportWorkRadius.control,
    this.showCorners = false,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color borderColor;
  final double radius;
  final bool showCorners;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: SupportWorkColors.panel,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular((radius - 1).clamp(0, radius)),
        child: child,
      ),
    );
    if (!showCorners) return box;
    return CustomPaint(
      foregroundPainter: const _HudCornerBracketsPainter(),
      child: box,
    );
  }
}

class _HudCornerBracketsPainter extends CustomPainter {
  const _HudCornerBracketsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = SupportWorkColors.cyan
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;
    const len = 12.0;
    // Góc trên-trái
    canvas.drawPath(
      Path()
        ..moveTo(0, len)
        ..lineTo(0, 0)
        ..lineTo(len, 0),
      paint,
    );
    // Góc dưới-phải
    canvas.drawPath(
      Path()
        ..moveTo(size.width - len, size.height)
        ..lineTo(size.width, size.height)
        ..lineTo(size.width, size.height - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _HudCornerBracketsPainter oldDelegate) => false;
}

/// Chip / badge bo tròn 999px theo quy tắc màu ngữ nghĩa.
class SupportWorkTag extends StatelessWidget {
  const SupportWorkTag({
    required this.label,
    required this.foreground,
    required this.background,
    this.border,
    this.dot = false,
    this.icon,
    this.mono = false,
    super.key,
  });

  final String label;
  final Color foreground;
  final Color background;
  final Color? border;
  final bool dot;
  final IconData? icon;
  final bool mono;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: background,
      borderRadius: SupportWorkRadius.pillBorder,
      border: border == null ? null : Border.all(color: border!),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (dot) ...[
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              color: foreground,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
        ] else if (icon != null) ...[
          Icon(icon, size: 12.5, color: foreground),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: mono
                ? SupportWorkText.mono(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: foreground,
                    height: 1.2,
                  )
                : SupportWorkText.sans(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: foreground,
                    height: 1.2,
                  ),
          ),
        ),
      ],
    ),
  );
}

/// Ô icon gọn trung tính, không lạm dụng khung cyan chói.
class SupportWorkIconBadge extends StatelessWidget {
  const SupportWorkIconBadge({
    required this.icon,
    this.size = 32,
    this.iconSize = 16,
    this.radius = SupportWorkRadius.control,
    super.key,
  });

  final IconData icon;
  final double size;
  final double iconSize;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: SupportWorkColors.panelElevated,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: SupportWorkColors.border),
    ),
    child: Icon(icon, size: iconSize, color: SupportWorkColors.textSecondary),
  );
}

/// Trạng thái trống khi chưa chọn hồ sơ Công việc.
class SupportWorkEmptyDetail extends StatelessWidget {
  const SupportWorkEmptyDetail({
    required this.title,
    this.subtitle =
        'Chọn một hồ sơ ở danh sách bên trái để trao đổi và đối soát thông tin đơn.',
    super.key,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SupportWorkIconBadge(
              icon: CupertinoIcons.tray,
              size: 48,
              iconSize: 22,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: SupportWorkText.sans(
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: SupportWorkText.sans(
                fontSize: 13,
                color: SupportWorkColors.textSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
