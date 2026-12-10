import 'package:flutter/material.dart';

import '../../admin/widgets/admin_isometric_selector.dart';
import '../../admin/widgets/lookup_charts/admin_lookup_viz_kit.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/platform_fee_strings.dart';
import '../models/platform_fee_report.dart';
import '../utils/transaction_ui.dart';
import 'admin_transaction_overview.dart';

class AdminPlatformFeeOverview extends StatelessWidget {
  const AdminPlatformFeeOverview({
    required this.report,
    required this.filter,
    required this.onSelect,
    super.key,
  });

  final PlatformFeeReport report;
  final PlatformFeeFilter filter;
  final ValueChanged<PlatformFeeFilter> onSelect;

  @override
  Widget build(BuildContext context) {
    final gross = report.customerFee + report.driverFee;
    final dueRatio = gross > 0 ? report.outstanding / gross : 0.0;

    AdminIsometricOption option(
      PlatformFeeFilter kind,
      String label,
      int value,
      String asset,
      IconData icon,
      Color color, {
      String? folder,
      String? hint,
    }) => AdminIsometricOption(
      label: label,
      asset: asset,
      assetFolder: folder,
      icon: icon,
      accent: color,
      badge: TransactionUi.money(value),
      badgeLabel: hint == null ? null : '${TransactionUi.money(value)}. $hint',
      selected: filter == kind,
      onTap: () => onSelect(filter == kind ? PlatformFeeFilter.all : kind),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminIsometricSelector(
          assetFolder: 'transactions',
          options: [
            option(
              PlatformFeeFilter.all,
              PlatformFeeStrings.net,
              report.netFee,
              'all',
              Icons.account_balance_wallet_outlined,
              AdminIsometricColors.emerald,
              hint: PlatformFeeStrings.netHint,
            ),
            option(
              PlatformFeeFilter.customer,
              PlatformFeeStrings.customer,
              report.customerFee,
              'customer',
              Icons.person_outline_rounded,
              AdminIsometricColors.cyan,
              folder: 'users',
            ),
            option(
              PlatformFeeFilter.driver,
              PlatformFeeStrings.driver,
              report.driverFee,
              'driver',
              Icons.local_shipping_outlined,
              AdminIsometricColors.amber,
              folder: 'users',
            ),
            option(
              PlatformFeeFilter.refund,
              PlatformFeeStrings.refunds,
              report.refunds,
              'restore',
              Icons.replay_rounded,
              AdminIsometricColors.violet,
              folder: 'backups',
            ),
          ],
        ),
        const SizedBox(height: 12),
        AdminTransactionCharts(
          flow: LookupChartCard(
            title: PlatformFeeStrings.feeFlow,
            child: LookupGroupedBarChart(
              height: 132,
              groups: [
                (
                  label: PlatformFeeStrings.customer,
                  values: [report.customerFee, 0, 0],
                ),
                (
                  label: PlatformFeeStrings.driver,
                  values: [0, report.driverFee, 0],
                ),
                (
                  label: PlatformFeeStrings.refunds,
                  values: [0, 0, report.refunds],
                ),
              ],
              colors: const [
                ReviewHudColors.cyan,
                ReviewHudColors.amber,
                ReviewHudColors.violet,
              ],
            ),
          ),
          sources: LookupChartCard(
            title: PlatformFeeStrings.feeSources,
            child: LookupDonutChart(
              size: 112,
              centerValue: TransactionUi.money(gross),
              centerLabel: PlatformFeeStrings.gross,
              valueFormatter: TransactionUi.money,
              segments: [
                LookupDonutSegment(
                  label: PlatformFeeStrings.customer,
                  count: report.customerFee,
                  color: ReviewHudColors.cyan,
                  onTap: () => onSelect(PlatformFeeFilter.customer),
                ),
                LookupDonutSegment(
                  label: PlatformFeeStrings.driver,
                  count: report.driverFee,
                  color: ReviewHudColors.amber,
                  onTap: () => onSelect(PlatformFeeFilter.driver),
                ),
              ],
            ),
          ),
          ratio: LookupChartCard(
            title: PlatformFeeStrings.outstanding,
            child: Tooltip(
              message: PlatformFeeStrings.outstandingHint,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: LookupRadialGauge(
                    ratio: dueRatio,
                    centerText: gross > 0
                        ? '${(dueRatio * 100).round()}%'
                        : '—',
                    caption: PlatformFeeStrings.outstandingRatio,
                    subText: TransactionUi.money(report.outstanding),
                    color: ReviewHudColors.amber,
                    size: 98,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
