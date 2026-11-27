import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_ops_style.dart';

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
