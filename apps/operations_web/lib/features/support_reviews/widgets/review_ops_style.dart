import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_ops_style.dart';
import '../twin/review_hud_theme.dart';

/// Bảng màu động cho các màn hình Đánh giá xấu: sáng (Danh sách) hoặc
/// dark/neon HUD (Mô hình 3D đồng bộ tab Giám sát).
class ReviewOpsPalette {
  const ReviewOpsPalette({
    required this.isDarkHud,
    required this.accent,
    required this.accentDark,
    required this.accentSoft,
    required this.accentBorder,
    required this.onAccent,
    required this.workspaceBg,
    required this.cardBg,
    required this.cardBorder,
    required this.subtleBg,
    required this.ink,
    required this.inkSecondary,
    required this.inkMuted,
    required this.criticalBg,
    required this.criticalText,
    required this.criticalBorder,
    required this.warningBg,
    required this.warningText,
    required this.warningBorder,
    required this.successBg,
    required this.successText,
    required this.successBorder,
    required this.infoBg,
    required this.infoText,
    required this.infoBorder,
  });

  final bool isDarkHud;
  final Color accent;
  final Color accentDark;
  final Color accentSoft;
  final Color accentBorder;
  final Color onAccent;
  final Color workspaceBg;
  final Color cardBg;
  final Color cardBorder;
  final Color subtleBg;
  final Color ink;
  final Color inkSecondary;
  final Color inkMuted;
  final Color criticalBg;
  final Color criticalText;
  final Color criticalBorder;
  final Color warningBg;
  final Color warningText;
  final Color warningBorder;
  final Color successBg;
  final Color successText;
  final Color successBorder;
  final Color infoBg;
  final Color infoText;
  final Color infoBorder;

  static const light = ReviewOpsPalette(
    isDarkHud: false,
    accent: ReviewOpsColors.accent,
    accentDark: ReviewOpsColors.accentDark,
    accentSoft: ReviewOpsColors.accentSoft,
    accentBorder: ReviewOpsColors.accentBorder,
    onAccent: Colors.white,
    workspaceBg: ReviewOpsColors.workspaceBg,
    cardBg: ReviewOpsColors.cardBg,
    cardBorder: ReviewOpsColors.cardBorder,
    subtleBg: ReviewOpsColors.subtleBg,
    ink: ReviewOpsColors.ink,
    inkSecondary: ReviewOpsColors.inkSecondary,
    inkMuted: ReviewOpsColors.inkMuted,
    criticalBg: ReviewOpsColors.criticalBg,
    criticalText: ReviewOpsColors.criticalText,
    criticalBorder: ReviewOpsColors.criticalBorder,
    warningBg: ReviewOpsColors.warningBg,
    warningText: ReviewOpsColors.warningText,
    warningBorder: ReviewOpsColors.warningBorder,
    successBg: ReviewOpsColors.successBg,
    successText: ReviewOpsColors.successText,
    successBorder: ReviewOpsColors.successBorder,
    infoBg: ReviewOpsColors.infoBg,
    infoText: ReviewOpsColors.infoText,
    infoBorder: ReviewOpsColors.infoBorder,
  );

  static const commandHud = ReviewOpsPalette(
    isDarkHud: true,
    accent: ReviewHudColors.cyan,
    accentDark: ReviewHudColors.cyan,
    accentSoft: Color(0x2600E5FF),
    accentBorder: ReviewHudColors.borderStrong,
    onAccent: Color(0xFF03101E),
    workspaceBg: Colors.transparent,
    cardBg: ReviewHudColors.surface,
    cardBorder: ReviewHudColors.border,
    subtleBg: ReviewHudColors.surfaceSubtle,
    ink: ReviewHudColors.text,
    inkSecondary: ReviewHudColors.textSecondary,
    inkMuted: ReviewHudColors.textMuted,
    criticalBg: Color(0x29FF4D6A),
    criticalText: ReviewHudColors.red,
    criticalBorder: Color(0x73FF4D6A),
    warningBg: Color(0x29F59E0B),
    warningText: ReviewHudColors.amber,
    warningBorder: Color(0x73F59E0B),
    successBg: Color(0x2410E89B),
    successText: ReviewHudColors.emerald,
    successBorder: Color(0x6610E89B),
    infoBg: Color(0x2638BDF8),
    infoText: ReviewHudColors.blue,
    infoBorder: Color(0x6638BDF8),
  );

  static ReviewOpsPalette of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ReviewOpsTheme>()?.palette ??
      light;

  ({Color bg, Color fg, Color border}) starStyle(int rating) {
    if (rating <= 1) {
      return (bg: criticalBg, fg: criticalText, border: criticalBorder);
    }
    if (rating == 2) {
      return (bg: warningBg, fg: warningText, border: warningBorder);
    }
    return (bg: infoBg, fg: infoText, border: infoBorder);
  }

  ({Color bg, Color fg, Color border}) stateStyle(
    String? state,
    String? appealState,
  ) {
    if (appealState == 'pending') {
      return (bg: criticalBg, fg: criticalText, border: criticalBorder);
    }
    switch (state) {
      case 'new':
        return (bg: criticalBg, fg: criticalText, border: criticalBorder);
      case 'investigating':
        return (bg: warningBg, fg: warningText, border: warningBorder);
      case 'waiting_customer':
      case 'waiting_driver':
        return (bg: infoBg, fg: infoText, border: infoBorder);
      case 'closed':
        return (bg: successBg, fg: successText, border: successBorder);
      default:
        return (bg: subtleBg, fg: inkSecondary, border: cardBorder);
    }
  }
}

class ReviewOpsTheme extends InheritedWidget {
  const ReviewOpsTheme({
    required this.palette,
    required super.child,
    super.key,
  });

  final ReviewOpsPalette palette;

  @override
  bool updateShouldNotify(covariant ReviewOpsTheme oldWidget) =>
      oldWidget.palette != palette;
}

/// Aliases shared CSKH Operations UI palette for Bad Reviews widgets.
abstract final class ReviewOpsColors {
  static const accent = SupportOpsColors.accent;
  static const accentDark = SupportOpsColors.accentDark;
  static const accentSoft = SupportOpsColors.accentSoft;
  static const accentBorder = SupportOpsColors.accentBorder;

  static const workspaceBg = SupportOpsColors.workspaceBg;
  static const cardBg = SupportOpsColors.cardBg;
  static const cardBorder = SupportOpsColors.cardBorder;
  static const cardHover = SupportOpsColors.cardHover;
  static const selectedBg = SupportOpsColors.selectedBg;

  static const ink = SupportOpsColors.ink;
  static const inkSecondary = SupportOpsColors.inkSecondary;
  static const inkMuted = SupportOpsColors.inkMuted;
  static const subtleBg = SupportOpsColors.subtleBg;

  static const criticalBg = SupportOpsColors.criticalBg;
  static const criticalText = SupportOpsColors.criticalText;
  static const criticalBorder = SupportOpsColors.criticalBorder;

  static const warningBg = SupportOpsColors.warningBg;
  static const warningText = SupportOpsColors.warningText;
  static const warningBorder = SupportOpsColors.warningBorder;

  static const successBg = SupportOpsColors.successBg;
  static const successText = SupportOpsColors.successText;
  static const successBorder = SupportOpsColors.successBorder;

  static const infoBg = SupportOpsColors.infoBg;
  static const infoText = SupportOpsColors.infoText;
  static const infoBorder = SupportOpsColors.infoBorder;
}

({Color bg, Color fg, Color border}) reviewStarStyle(int rating) {
  if (rating <= 1) {
    return (
      bg: ReviewOpsColors.criticalBg,
      fg: ReviewOpsColors.criticalText,
      border: ReviewOpsColors.criticalBorder,
    );
  }
  if (rating == 2) {
    return (
      bg: ReviewOpsColors.accentSoft,
      fg: ReviewOpsColors.accentDark,
      border: ReviewOpsColors.accentBorder,
    );
  }
  return (
    bg: ReviewOpsColors.warningBg,
    fg: ReviewOpsColors.warningText,
    border: ReviewOpsColors.warningBorder,
  );
}

({Color bg, Color fg, Color border}) reviewStateStyle(
  String? state,
  String? appealState,
) {
  if (appealState == 'pending') {
    return (
      bg: ReviewOpsColors.criticalBg,
      fg: ReviewOpsColors.criticalText,
      border: ReviewOpsColors.criticalBorder,
    );
  }
  return switch (state) {
    'new' => (
      bg: ReviewOpsColors.accentSoft,
      fg: ReviewOpsColors.accentDark,
      border: ReviewOpsColors.accentBorder,
    ),
    'investigating' => (
      bg: ReviewOpsColors.infoBg,
      fg: ReviewOpsColors.infoText,
      border: ReviewOpsColors.infoBorder,
    ),
    'waiting_customer' || 'waiting_driver' => (
      bg: ReviewOpsColors.warningBg,
      fg: ReviewOpsColors.warningText,
      border: ReviewOpsColors.warningBorder,
    ),
    'closed' => (
      bg: ReviewOpsColors.successBg,
      fg: ReviewOpsColors.successText,
      border: ReviewOpsColors.successBorder,
    ),
    _ => (
      bg: ReviewOpsColors.subtleBg,
      fg: ReviewOpsColors.inkSecondary,
      border: ReviewOpsColors.cardBorder,
    ),
  };
}

/// Formats relative elapsed time for SLA scanning (e.g. "15 phút trước").
({String label, bool urgent, bool warning}) reviewSlaElapsed(
  Object? rawCreatedAt, {
  required bool isClosed,
  DateTime? now,
}) {
  final parsed = DateTime.tryParse(rawCreatedAt?.toString() ?? '');
  if (parsed == null) {
    return (label: '—', urgent: false, warning: false);
  }
  final current = (now ?? DateTime.now()).toUtc();
  final diff = current.difference(parsed.toUtc());
  if (diff.isNegative || diff.inMinutes < 1) {
    return (label: 'Mới', urgent: false, warning: false);
  }
  final String label;
  if (diff.inMinutes < 60) {
    label = '${diff.inMinutes}p';
  } else if (diff.inHours < 24) {
    label = '${diff.inHours}h';
  } else {
    label = '${diff.inDays}d';
  }
  if (isClosed) {
    return (label: label, urgent: false, warning: false);
  }
  return (
    label: label,
    urgent: diff.inMinutes >= 60,
    warning: diff.inMinutes >= 20 && diff.inMinutes < 60,
  );
}

TextStyle reviewMonoStyle({double fontSize = 12, Color? color}) =>
    AppTextStyles.mono.copyWith(
      fontSize: fontSize,
      fontWeight: FontWeight.w600,
      color: color ?? ReviewOpsColors.ink,
    );
