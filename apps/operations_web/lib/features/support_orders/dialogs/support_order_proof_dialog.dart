import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_work_theme.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../data/support_order_repository.dart';
import '../models/support_order_proof.dart';
import '../utils/support_order_proof_strings.dart';
import '../utils/support_order_ui.dart';
import '../widgets/support_order_proof_image.dart';

Future<void> showSupportOrderProofDialog(
  BuildContext context, {
  required SupportOrderProof proof,
  required SupportOrderRepository repository,
}) => showDialog<void>(
  context: context,
  builder: (context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Dialog(
      insetPadding: const EdgeInsets.all(AppSpacing.lg),
      backgroundColor: isDark
          ? ReviewHudColors.bgBase
          : SupportWorkColors.panel,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: isDark ? AppRadius.xl : SupportWorkRadius.modalBorder,
        side: BorderSide(
          color: isDark
              ? ReviewHudColors.borderStrong
              : SupportWorkColors.border,
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1040, maxHeight: 800),
        child: Column(
          children: [
            Container(
              color: isDark
                  ? ReviewHudColors.surfaceStrong
                  : SupportWorkColors.panel,
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          SupportOrderProofStrings.stageLabel(proof.stage),
                          style: isDark
                              ? AppTextStyles.headingSmall.copyWith(
                                  color: ReviewHudColors.text,
                                )
                              : SupportWorkText.sans(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: SupportWorkColors.text,
                                ),
                        ),
                        Text(
                          SupportOrderUi.formatDateTime(proof.capturedAt),
                          style: isDark
                              ? AppTextStyles.bodySmall.copyWith(
                                  color: ReviewHudColors.textSecondary,
                                )
                              : SupportWorkText.mono(
                                  fontSize: 12,
                                  color: SupportWorkColors.textSecondary,
                                ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: SupportOrderProofStrings.close,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    color: isDark
                        ? ReviewHudColors.textSecondary
                        : SupportWorkColors.textSecondary,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Divider(
              height: 1,
              color: isDark ? ReviewHudColors.border : SupportWorkColors.border,
            ),
            Expanded(
              child: ColoredBox(
                color: isDark
                    ? ReviewHudColors.bgBase
                    : SupportWorkColors.bgPage,
                child: ClipRect(
                  child: InteractiveViewer(
                    minScale: 1,
                    maxScale: 5,
                    child: SizedBox.expand(
                      child: SupportOrderProofImage(
                        loadUrl: () => repository.resolveDeliveryProofUrl(
                          proof.storagePath,
                        ),
                        semanticLabel: SupportOrderProofStrings.stageLabel(
                          proof.stage,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Container(
              width: double.infinity,
              color: isDark ? null : SupportWorkColors.panel,
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text(
                SupportOrderProofStrings.zoom,
                textAlign: TextAlign.center,
                style: isDark
                    ? AppTextStyles.bodySmall.copyWith(
                        color: ReviewHudColors.textSecondary,
                      )
                    : SupportWorkText.sans(
                        fontSize: 12,
                        color: SupportWorkColors.textSecondary,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  },
);
