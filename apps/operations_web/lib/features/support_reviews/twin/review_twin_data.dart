import 'dart:math' as math;

import '../support_review_repository.dart';

/// Các mức sao được xem là "đánh giá xấu" (khớp bộ lọc 1–3 sao hiện có).
const reviewTwinRatings = [1, 2, 3];

/// Số hồ sơ theo từng mức sao, lấy từ `scopes` do RPC `list_support_review_cases`
/// trả về khi lọc theo `p_rating`. Không cần RPC hay bảng mới.
class ReviewStarStats {
  const ReviewStarStats({
    required this.rating,
    required this.fresh,
    required this.active,
    required this.closed,
    required this.appeals,
  });

  final int rating;

  /// Hồ sơ chưa có người nhận (`state = new`).
  final int fresh;

  /// Hồ sơ cần xử lý (`state <> closed`, bao gồm cả hồ sơ chưa nhận).
  final int active;

  /// Hồ sơ đã kết luận.
  final int closed;

  /// Hồ sơ có kháng cáo đang chờ xem xét.
  final int appeals;

  /// Hồ sơ đã nhận nhưng chưa kết luận.
  int get inProgress => math.max(0, active - fresh);

  int get total => active + closed;
}

ReviewRow reviewTwinFilters({required String scope, required int rating}) => {
  'p_scope': scope,
  'p_query': '',
  'p_direction': null,
  'p_state': null,
  'p_category': null,
  'p_outcome': null,
  'p_rating': rating,
  'p_offset': 0,
  'p_newest': true,
};

Future<List<ReviewStarStats>> loadReviewStarStats(
  SupportReviewRepository repository,
) async {
  final pages = await Future.wait([
    for (final rating in reviewTwinRatings)
      repository.list(reviewTwinFilters(scope: 'active', rating: rating)),
  ]);
  return [
    for (var i = 0; i < pages.length; i++)
      ReviewStarStats(
        rating: reviewTwinRatings[i],
        fresh: pages[i].scopes['new'] ?? 0,
        active: pages[i].scopes['active'] ?? 0,
        closed: pages[i].scopes['closed'] ?? 0,
        appeals: pages[i].scopes['appeals'] ?? 0,
      ),
  ];
}

/// Cột trên mô hình tổng quan → phạm vi danh sách tương ứng khi bấm vào.
String reviewTwinScopeForSegment(String segment) => switch (segment) {
  'new' => 'new',
  'closed' => 'closed',
  _ => 'active',
};
