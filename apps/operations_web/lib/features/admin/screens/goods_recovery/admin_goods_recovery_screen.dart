import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../goods_recovery/goods_recovery_queue.dart';
import '../../../goods_recovery/goods_recovery_repository.dart';
import '../../../goods_recovery/goods_recovery_strings.dart';
import '../../../support_reviews/twin/review_hud_theme.dart';
import '../../widgets/admin_surface.dart';

class AdminGoodsRecoveryScreen extends StatefulWidget {
  const AdminGoodsRecoveryScreen({super.key, this.repository});

  final GoodsRecoveryRepository? repository;

  @override
  State<AdminGoodsRecoveryScreen> createState() =>
      _AdminGoodsRecoveryScreenState();
}

class _AdminGoodsRecoveryScreenState extends State<AdminGoodsRecoveryScreen> {
  late final _repository =
      widget.repository ?? GoodsRecoveryRepository(Supabase.instance.client);

  @override
  Widget build(BuildContext context) => AdminHudPage(
    child: DefaultTabController(
      length: 2,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.md,
          children: [
            AdminSurface(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide =
                      constraints.maxWidth >= 720 &&
                      MediaQuery.textScalerOf(context).scale(1) < 1.3;
                  final heading = Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 4,
                        height: 36,
                        margin: const EdgeInsets.only(right: 12),
                        decoration: BoxDecoration(
                          color: ReviewHudColors.cyan,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              GoodsRecoveryStrings.title,
                              style: AppTextStyles.headingMedium.copyWith(
                                color: ReviewHudColors.text,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Đối chiếu bằng chứng, duyệt truy thu và xử lý kháng cáo tài xế.',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: ReviewHudColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                  final tabs = Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: ReviewHudColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: ReviewHudColors.border),
                    ),
                    child: Material(
                      type: MaterialType.transparency,
                      child: TabBar(
                        isScrollable: true,
                        tabAlignment: TabAlignment.start,
                        labelColor: ReviewHudColors.cyan,
                        unselectedLabelColor: ReviewHudColors.textSecondary,
                        labelStyle: AppTextStyles.labelMedium.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        unselectedLabelStyle: AppTextStyles.labelMedium,
                        indicatorSize: TabBarIndicatorSize.tab,
                        indicator: BoxDecoration(
                          color: ReviewHudColors.cyan.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(
                            color: ReviewHudColors.cyan.withValues(alpha: 0.55),
                          ),
                        ),
                        dividerColor: Colors.transparent,
                        splashBorderRadius: BorderRadius.circular(7),
                        tabs: const [
                          Tab(
                            height: 38,
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 6),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.fact_check_outlined, size: 16),
                                  SizedBox(width: 8),
                                  Text(GoodsRecoveryStrings.approvalsTab),
                                ],
                              ),
                            ),
                          ),
                          Tab(
                            height: 38,
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 6),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.gavel_rounded, size: 16),
                                  SizedBox(width: 8),
                                  Text(GoodsRecoveryStrings.appealsTab),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                  if (!wide) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.md,
                      children: [
                        heading,
                        Align(alignment: Alignment.centerLeft, child: tabs),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: heading),
                      const SizedBox(width: AppSpacing.lg),
                      tabs,
                    ],
                  );
                },
              ),
            ),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xEB071428),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: ReviewHudColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: 2,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            ReviewHudColors.cyan.withValues(alpha: 0.72),
                            ReviewHudColors.cyan.withValues(alpha: 0.12),
                            Colors.transparent,
                          ],
                          stops: const [0.0, 0.35, 1.0],
                        ),
                      ),
                    ),
                    Expanded(
                      child: Material(
                        type: MaterialType.transparency,
                        child: TabBarView(
                          children: [
                            GoodsRecoveryQueue(
                              repository: _repository,
                              filters: const [
                                GoodsRecoveryQueueFilter.pendingApproval,
                                GoodsRecoveryQueueFilter.approved,
                              ],
                            ),
                            GoodsRecoveryQueue(
                              repository: _repository,
                              filters: const [
                                GoodsRecoveryQueueFilter.pendingAppeals,
                                GoodsRecoveryQueueFilter.appealsForAdmin,
                                GoodsRecoveryQueueFilter.appealsForSupport,
                                GoodsRecoveryQueueFilter.resolvedAppeals,
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
