import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../core/models/customer_wallet.dart';
import '../../../../core/utils/money_formatter.dart';
import '../business_strings.dart';
import '../models/business_overview.dart';

class BusinessOverviewHero extends StatelessWidget {
  const BusinessOverviewHero({
    super.key,
    required this.todayCount,
    required this.overview,
    required this.wallet,
    required this.onOpenToday,
    required this.onRefresh,
    required this.onOpenWallet,
  });

  final AsyncValue<int> todayCount;
  final AsyncValue<BusinessOverview> overview;
  final AsyncValue<CustomerWalletSummary> wallet;
  final VoidCallback onOpenToday, onRefresh, onOpenWallet;

  @override
  Widget build(BuildContext context) => Material(
    color: SoftMinimalismColors.tint,
    shape: const RoundedRectangleBorder(
      borderRadius: AppRadius.xl2,
      side: BorderSide(color: SoftMinimalismColors.outline),
    ),
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: InkWell(
                  onTap: onOpenToday,
                  borderRadius: AppRadius.md,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Row(
                      children: [
                        const BusinessRoomIllustration(
                          room: BusinessRoomArt.orders,
                          size: 42,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                BusinessText.todayOrders,
                                style: AppTextStyles.labelMedium,
                              ),
                              todayCount.when(
                                loading: () => const SizedBox(
                                  width: 64,
                                  child: LinearProgressIndicator(minHeight: 3),
                                ),
                                error: (_, _) => Text(
                                  BusinessText.loadError,
                                  style: AppTextStyles.bodySmall,
                                ),
                                data: (count) => Text(
                                  '$count',
                                  key: const ValueKey(
                                    'business-today-order-count',
                                  ),
                                  style: AppTextStyles.displayLarge.copyWith(
                                    color: SoftMinimalismColors.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: SoftMinimalismColors.muted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: BusinessText.refreshTodayOrders,
                onPressed: todayCount.isLoading || overview.isLoading
                    ? null
                    : onRefresh,
                icon: const Icon(Icons.refresh_rounded),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _Metrics(
            month: overview.valueOrNull?.month.toString(),
            active: overview.valueOrNull?.active.toString(),
            balance: wallet.valueOrNull == null
                ? null
                : formatVnd(wallet.valueOrNull!.availableBalance),
            openWallet: onOpenWallet,
          ),
        ],
      ),
    ),
  );
}

class _Metrics extends StatelessWidget {
  const _Metrics({
    required this.month,
    required this.active,
    required this.balance,
    required this.openWallet,
  });
  final String? month, active, balance;
  final VoidCallback openWallet;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const gap = AppSpacing.sm;
      final scaled = MediaQuery.textScalerOf(context).scale(14);
      final columns = box.maxWidth < 225 || scaled > 24
          ? 1
          : box.maxWidth >= 350 && scaled <= 18
          ? 3
          : 2;
      final width = (box.maxWidth - (columns - 1) * gap) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          SizedBox(
            width: width,
            child: _HeroMetric(label: BusinessText.monthOrders, value: month),
          ),
          SizedBox(
            width: width,
            child: _HeroMetric(label: BusinessText.inProgress, value: active),
          ),
          SizedBox(
            width: columns == 2 ? box.maxWidth : width,
            child: _HeroMetric(
              label: BusinessText.walletShort,
              value: balance,
              onTap: openWallet,
            ),
          ),
        ],
      );
    },
  );
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({required this.label, required this.value, this.onTap});
  final String label;
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.bgCard,
    borderRadius: AppRadius.md,
    child: InkWell(
      onTap: onTap,
      borderRadius: AppRadius.md,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: SoftMinimalismColors.muted,
                      ),
                    ),
                    Text(
                      value ?? BusinessText.unavailable,
                      style: AppTextStyles.headingSmall.copyWith(
                        color: SoftMinimalismColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: AppSpacing.xs),
                const BusinessRoomIllustration(
                  room: BusinessRoomArt.finance,
                  size: 30,
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
