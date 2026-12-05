import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../../core/widgets/stored_media_image.dart';
import '../../support/widgets/support_work_theme.dart';
import '../utils/support_order_information_strings.dart';
import '../utils/support_order_ui.dart';
import 'support_order_information_components.dart';

class SupportOrderCargoCard extends StatelessWidget {
  const SupportOrderCargoCard({
    required this.order,
    this.collapsible = false,
    super.key,
  });
  final RiskOrderSummary order;
  final bool collapsible;

  Widget _photo() => StoredMediaImage(
    storedValue: order.itemImageUrl,
    fit: BoxFit.contain,
    semanticLabel: SupportOrderInformationStrings.cargoPhoto,
    fallback: const Center(
      child: Icon(
        CupertinoIcons.archivebox,
        color: SupportWorkColors.cyan,
        size: 28,
      ),
    ),
  );

  void _openPhoto(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog<void>(
      context: context,
      barrierColor: isDark ? SupportWorkColors.modalOverlay : null,
      builder: (context) => Dialog(
        backgroundColor: isDark ? SupportWorkColors.panel : AppColors.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: isDark ? SupportWorkRadius.modalBorder : AppRadius.xl,
          side: isDark
              ? const BorderSide(color: SupportWorkColors.borderStrong)
              : BorderSide.none,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760, maxHeight: 640),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: SupportOrderInformationStrings.close,
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(
                    isDark ? CupertinoIcons.xmark : Icons.close_rounded,
                    color: isDark ? SupportWorkColors.cyan : null,
                  ),
                ),
              ),
              Expanded(
                child: InteractiveViewer(child: Center(child: _photo())),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SupportOrderInfoSection(
      title: SupportOrderInformationStrings.cargo,
      icon: isDark ? CupertinoIcons.archivebox : Icons.inventory_2_rounded,
      collapsible: collapsible,
      initiallyExpanded: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SelectableText(
            order.itemName?.trim().isNotEmpty == true
                ? order.itemName!
                : SupportOrderInformationStrings.noCargoName,
            style: isDark
                ? SupportWorkText.sans(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: SupportWorkColors.text,
                  )
                : AppTextStyles.headingMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          SupportOrderInfoFacts(
            children: [
              SupportOrderInfoFact(
                label: SupportOrderInformationStrings.weight,
                value: formatCargoWeightKg(order.itemWeightKg),
                mono: true,
              ),
              SupportOrderInfoFact(
                label: SupportOrderInformationStrings.category,
                value: SupportOrderUi.cargoCategoryLabel(order.itemCategory),
              ),
            ],
          ),
          if (order.cargoDetails != null) ...[
            const SizedBox(height: AppSpacing.lg),
            SupportOrderInfoFacts(
              children: [
                SupportOrderInfoFact(
                  label: 'Số kiện',
                  value: '${order.cargoDetails!.packageCount}',
                  mono: true,
                ),
                SupportOrderInfoFact(
                  label: 'Kích thước khi xếp chung',
                  value: order.cargoDetails!.sizeGroup.label,
                ),
                SupportOrderInfoFact(
                  label:
                      'Phụ phí hàng · ${order.cargoDetails!.tier?.label ?? ''}',
                  value: formatVnd(order.cargoDetails!.surcharge),
                  mono: true,
                ),
                if (order.businessPolicy != null &&
                    CargoPricingPolicy.supported(order.businessPolicy!))
                  SupportOrderInfoFact(
                    label: 'Giới hạn kích thước đã chốt',
                    value: CargoPricingPolicy.dimensions(
                      order.businessPolicy!,
                      order.cargoDetails!.sizeGroup,
                    ),
                  ),
              ],
            ),
          ],
          if (order.itemDescription?.trim().isNotEmpty == true) ...[
            const SizedBox(height: AppSpacing.lg),
            SupportOrderInfoFact(
              label: SupportOrderInformationStrings.description,
              value: order.itemDescription,
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          if (order.itemImageUrl?.trim().isNotEmpty == true)
            Align(
              alignment: Alignment.centerLeft,
              child: Semantics(
                button: true,
                label: SupportOrderInformationStrings.viewPhoto,
                child: Material(
                  color: isDark ? SupportWorkColors.bgPage : AppColors.bgCard,
                  borderRadius: isDark
                      ? SupportWorkRadius.controlBorder
                      : AppRadius.md,
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _openPhoto(context),
                    child: Container(
                      width: 160,
                      height: 120,
                      decoration: isDark
                          ? BoxDecoration(
                              borderRadius: SupportWorkRadius.controlBorder,
                              border: Border.all(
                                color: SupportWorkColors.border,
                              ),
                            )
                          : null,
                      child: _photo(),
                    ),
                  ),
                ),
              ),
            )
          else
            Text(
              SupportOrderInformationStrings.noCargoPhoto,
              style: isDark
                  ? SupportWorkText.sans(
                      fontSize: 12.5,
                      color: SupportWorkColors.textSecondary,
                    )
                  : AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
            ),
          if (order.note?.trim().isNotEmpty == true) ...[
            const SizedBox(height: AppSpacing.lg),
            SupportOrderInfoFact(
              label: SupportOrderInformationStrings.notes,
              value: order.note,
            ),
          ],
        ],
      ),
    );
  }
}
