import 'package:flutter/material.dart';
import '../../../core/theme/mobile_ui_style.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../data/risk_report_repository.dart';
import '../utils/risk_report_options.dart';
import '../utils/risk_report_strings.dart';
import 'risk_evidence_photo_grid.dart';

class RiskReviewStep extends StatelessWidget {
  const RiskReviewStep({
    required this.trackingCode,
    required this.option,
    required this.description,
    required this.photoCount,
    this.photos = const [],
    required this.hasLocation,
    required this.locationAddress,
    this.requestsRecipientReturn = false,
    super.key,
  });

  final String trackingCode;
  final RiskReportOption? option;
  final String description;
  final int photoCount;
  final List<RiskPhotoInput> photos;
  final bool hasLocation;
  final String? locationAddress;
  final bool requestsRecipientReturn;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          requestsRecipientReturn
              ? RiskReportStrings.recipientReturnReview
              : 'Xác nhận báo cáo',
          style: AppTextStyles.headingMedium,
        ),
        const SizedBox(height: AppSpacing.lg),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: MobileUiStyle.of(context).bgLight,
            borderRadius: MobileUiStyle.of(context).radius.lg,
            border: Border.all(color: MobileUiStyle.of(context).border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SummaryRow(label: 'Mã đơn', value: trackingCode),
              Divider(
                height: AppSpacing.xl2,
                color: MobileUiStyle.of(context).border,
              ),
              _SummaryRow(label: 'Vấn đề', value: option?.label ?? ''),
              const SizedBox(height: AppSpacing.md),
              Text('Mô tả', style: AppTextStyles.labelMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(description, style: AppTextStyles.bodyMedium),
              if (hasLocation) ...[
                Divider(
                  height: AppSpacing.xl2,
                  color: MobileUiStyle.of(context).border,
                ),
                _SummaryRow(
                  label: RiskReportStrings.locationSummaryLabel,
                  value: locationAddress ?? RiskReportStrings.locationResolving,
                ),
              ],
              Divider(
                height: AppSpacing.xl2,
                color: MobileUiStyle.of(context).border,
              ),
              Text(
                '$photoCount ảnh${hasLocation ? '' : ' · Không có vị trí'}',
                style: AppTextStyles.bodySmall.copyWith(
                  color: MobileUiStyle.of(context).textSecondary,
                ),
              ),
              if (photos.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                RiskEvidencePhotoGrid(photos: photos),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          requestsRecipientReturn
              ? RiskReportStrings.recipientReturnHint
              : RiskReportStrings.reviewHint,
          style: AppTextStyles.bodySmall.copyWith(
            color: MobileUiStyle.of(context).textSecondary,
          ),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 72,
          child: Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: MobileUiStyle.of(context).textSecondary,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(value, style: AppTextStyles.labelMedium)),
      ],
    );
  }
}
