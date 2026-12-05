import 'package:flutter/material.dart';

import '../../admin/widgets/admin_isometric_selector.dart';

class AdminReviewsSelector extends StatelessWidget {
  const AdminReviewsSelector({
    super.key,
    required this.scope,
    required this.rating,
    required this.showCounts,
    required this.activeCount,
    required this.appealCount,
    required this.oneStarCount,
    required this.closedCount,
    required this.onSelectScope,
    required this.onSelectRating,
  });

  final String scope;
  final int? rating;
  final bool showCounts;
  final int activeCount;
  final int appealCount;
  final int oneStarCount;
  final int closedCount;
  final ValueChanged<String> onSelectScope;
  final ValueChanged<int?> onSelectRating;

  @override
  Widget build(BuildContext context) => AdminIsometricSelector(
    assetFolder: 'reviews',
    options: [
      AdminIsometricOption(
        key: const Key('admin-reviews-kpi-active'),
        label: 'Cần xử lý',
        asset: 'active',
        icon: Icons.pending_actions_rounded,
        accent: AdminIsometricColors.cyan,
        selected: scope == 'active',
        badge: showCounts ? '$activeCount' : null,
        badgeLabel: showCounts ? '$activeCount hồ sơ cần xử lý' : null,
        onTap: () => onSelectScope('active'),
      ),
      AdminIsometricOption(
        key: const Key('admin-reviews-kpi-appeals'),
        label: 'Kháng cáo',
        asset: 'appeals',
        icon: Icons.gavel_rounded,
        accent: AdminIsometricColors.violet,
        selected: scope == 'appeals',
        badge: showCounts ? '$appealCount' : null,
        badgeLabel: showCounts ? '$appealCount hồ sơ kháng cáo' : null,
        onTap: () => onSelectScope('appeals'),
      ),
      AdminIsometricOption(
        key: const Key('admin-reviews-kpi-1star'),
        label: 'Đánh giá 1★',
        asset: 'one-star',
        icon: Icons.star_border_rounded,
        accent: AdminIsometricColors.coral,
        selected: rating == 1,
        badge: showCounts ? '$oneStarCount' : null,
        badgeLabel: showCounts
            ? '$oneStarCount đánh giá 1 sao trên trang hiện tại'
            : null,
        onTap: () => onSelectRating(rating == 1 ? null : 1),
      ),
      AdminIsometricOption(
        key: const Key('admin-reviews-kpi-closed'),
        label: 'Đã kết luận',
        asset: 'closed',
        icon: Icons.verified_outlined,
        accent: AdminIsometricColors.emerald,
        selected: scope == 'closed',
        badge: showCounts ? '$closedCount' : null,
        badgeLabel: showCounts ? '$closedCount hồ sơ đã kết luận' : null,
        onTap: () => onSelectScope('closed'),
      ),
    ],
  );
}
