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
            const AdminSurface(
              padding: EdgeInsets.zero,
              child: Material(
                type: MaterialType.transparency,
                child: TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  labelColor: ReviewHudColors.cyan,
                  unselectedLabelColor: ReviewHudColors.textSecondary,
                  indicatorColor: ReviewHudColors.cyan,
                  dividerColor: Colors.transparent,
                  tabs: [
                    Tab(text: GoodsRecoveryStrings.approvalsTab),
                    Tab(text: GoodsRecoveryStrings.appealsTab),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Material(
                color: ReviewHudColors.surfaceStrong,
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadius.md,
                  side: const BorderSide(color: ReviewHudColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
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
            ),
          ],
        ),
      ),
    ),
  );
}
