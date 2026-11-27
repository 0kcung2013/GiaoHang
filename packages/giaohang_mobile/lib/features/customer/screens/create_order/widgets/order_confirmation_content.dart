import 'package:flutter/material.dart';

import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart' show formatCargoWeightKg;
import '../../../../../core/widgets/cargo_pricing_summary.dart';
import '../../../../../core/utils/order_cargo_utils.dart';
import '../../../../../core/utils/cargo_weight_strings.dart';
import '../utils/order_form_data.dart';
import 'confirmation_components.dart';
import 'delivery_quote_card.dart';
import 'order_finance_summary.dart';

class OrderConfirmationContent extends StatelessWidget {
  const OrderConfirmationContent({
    super.key,
    required this.data,
    this.paymentDetails,
  });

  final OrderFormData data;
  final Widget? paymentDetails;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenH,
        AppSpacing.sm,
        AppSpacing.screenH,
        AppSpacing.xl3,
      ),
      children: [
        _RouteCard(data: data),
        const SizedBox(height: AppSpacing.md),
        DeliveryQuoteCard(data: data),
        const SizedBox(height: AppSpacing.xl3),
        _ContactsCard(data: data),
        const SizedBox(height: AppSpacing.xl3),
        _CargoCard(data: data),
        const SizedBox(height: AppSpacing.xl3),
        OrderFinanceSummary(data: data),
        if (paymentDetails != null) ...[
          const SizedBox(height: AppSpacing.md),
          paymentDetails!,
        ],
      ],
    );
  }
}

class _RouteCard extends StatelessWidget {
  const _RouteCard({required this.data});

  final OrderFormData data;

  @override
  Widget build(BuildContext context) {
    return ConfirmationCard(
      children: [
        const ConfirmationCardTitle(
          icon: Icons.alt_route_rounded,
          title: 'Lộ trình giao hàng',
          accentColor: AppColors.info,
        ),
        const SizedBox(height: AppSpacing.lg),
        ConfirmationRouteStep(
          icon: Icons.radio_button_checked_rounded,
          iconColor: AppColors.markerPickup,
          label: 'Lấy hàng',
          address: data.pickupAddress.isEmpty
              ? 'Chưa nhập'
              : data.pickupAddress,
          isEmpty: data.pickupAddress.isEmpty,
        ),
        Padding(
          padding: const EdgeInsets.only(left: 17),
          child: Container(
            width: 2,
            height: 24,
            color: AppColors.info.withValues(alpha: 0.25),
          ),
        ),
        ConfirmationRouteStep(
          icon: Icons.location_on_rounded,
          iconColor: AppColors.markerDrop,
          label: 'Giao đến',
          address: data.deliveryAddress.isEmpty
              ? 'Chưa nhập'
              : data.deliveryAddress,
          isEmpty: data.deliveryAddress.isEmpty,
        ),
      ],
    );
  }
}

class _ContactsCard extends StatelessWidget {
  const _ContactsCard({required this.data});

  final OrderFormData data;

  @override
  Widget build(BuildContext context) {
    return ConfirmationCard(
      children: [
        const ConfirmationCardTitle(
          icon: Icons.people_outline_rounded,
          title: 'Liên hệ giao hàng',
          accentColor: SoftMinimalismColors.ink,
        ),
        const SizedBox(height: AppSpacing.lg),
        _ContactSummary(
          label: 'Người nhận',
          icon: Icons.person_outline_rounded,
          name: data.recipientName,
          phone: data.recipientPhone,
          note: data.combinedDriverNote,
          accentColor: SoftMinimalismColors.ink,
          backgroundColor: SoftMinimalismColors.background,
          primaryTextColor: SoftMinimalismColors.ink,
          secondaryTextColor: SoftMinimalismColors.muted,
          labelBackgroundColor: SoftMinimalismColors.tint,
        ),
        const SizedBox(height: AppSpacing.md),
        _ContactSummary(
          label: 'Người gửi',
          icon: Icons.account_circle_outlined,
          name: data.senderName,
          phone: data.senderPhone,
          accentColor: AppColors.info,
          backgroundColor: AppColors.info.withValues(alpha: 0.08),
          primaryTextColor: SoftMinimalismColors.ink,
          secondaryTextColor: SoftMinimalismColors.muted,
          labelBackgroundColor: AppColors.info.withValues(alpha: 0.15),
        ),
      ],
    );
  }
}

class _ContactSummary extends StatelessWidget {
  const _ContactSummary({
    required this.label,
    required this.icon,
    required this.name,
    required this.phone,
    required this.accentColor,
    required this.backgroundColor,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.labelBackgroundColor,
    this.note = '',
  });

  final String label;
  final IconData icon;
  final String name;
  final String phone;
  final Color accentColor;
  final Color backgroundColor;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color labelBackgroundColor;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: AppRadius.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: labelBackgroundColor,
                  borderRadius: AppRadius.md,
                ),
                child: Icon(icon, size: 19, color: accentColor),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.labelLarge.copyWith(
                    color: primaryTextColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            name.isEmpty ? 'Chưa nhập' : name,
            style: AppTextStyles.headingSmall.copyWith(
              color: primaryTextColor,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            phone.isEmpty ? 'Chưa nhập số điện thoại' : phone,
            style: AppTextStyles.bodyMedium.copyWith(color: secondaryTextColor),
          ),
          if (note.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: const BoxDecoration(
                color: SoftMinimalismColors.tint,
                borderRadius: AppRadius.md,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.notes_rounded,
                    size: 17,
                    color: SoftMinimalismColors.accentInk,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      note,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: SoftMinimalismColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CargoCard extends StatelessWidget {
  const _CargoCard({required this.data});

  final OrderFormData data;

  @override
  Widget build(BuildContext context) {
    return ConfirmationCard(
      children: [
        const ConfirmationCardTitle(
          icon: Icons.inventory_2_outlined,
          title: 'Kiện hàng',
          accentColor: SoftMinimalismColors.accent,
        ),
        const SizedBox(height: AppSpacing.lg),
        ConfirmationInfoRow(
          icon: Icons.inventory_2_outlined,
          label: 'Tên hàng',
          value: data.itemName.isEmpty ? 'Chưa nhập' : data.itemName,
        ),
        const SizedBox(height: AppSpacing.md),
        ConfirmationInfoRow(
          icon: Icons.category_outlined,
          label: 'Danh mục',
          value: cargoCategoryLabel(data.itemCategory),
        ),
        if (data.itemDescription.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          ConfirmationInfoRow(
            icon: Icons.subject_rounded,
            label: 'Mô tả',
            value: data.itemDescription,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        ConfirmationInfoRow(
          icon: Icons.scale_rounded,
          label: CargoWeightStrings.weight,
          value: formatCargoWeightKg(data.itemWeightKg),
        ),
        if (data.cargoDetails != null) ...[
          const SizedBox(height: AppSpacing.md),
          CargoPricingSummary(details: data.cargoDetails!),
        ],
        if (data.cargoImage != null) ...[
          const SizedBox(height: AppSpacing.md),
          ConfirmationInfoRow(
            icon: Icons.image_outlined,
            label: 'Ảnh đính kèm',
            value: data.cargoImage!.name,
          ),
        ],
      ],
    );
  }
}
