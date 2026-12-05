import 'dart:ui';

import '../support_review_repository.dart';
import 'review_hud_theme.dart';

const twinNewColor = ReviewHudColors.red;
const twinProgressColor = ReviewHudColors.amber;
const twinWaitingColor = ReviewHudColors.blue;
const twinClosedColor = ReviewHudColors.emerald;
const twinAppealColor = ReviewHudColors.violet;
const twinEmptyColor = Color(0xFF1F3858);
const twinPlateColor = Color(0xFF0C2242);

Color twinStateColor(ReviewRow row) {
  if (row['appeal_state'] == 'pending') return twinAppealColor;
  return switch (row['state']) {
    'new' => twinNewColor,
    'investigating' => twinProgressColor,
    'waiting_customer' || 'waiting_driver' => twinWaitingColor,
    'closed' => twinClosedColor,
    _ => twinEmptyColor,
  };
}

Color twinSegmentColor(String segment) => switch (segment) {
  'new' => twinNewColor,
  'closed' => twinClosedColor,
  _ => twinProgressColor,
};

String twinSegmentLabel(String segment) => switch (segment) {
  'new' => 'Chưa nhận',
  'closed' => 'Đã kết luận',
  _ => 'Đang xử lý',
};
