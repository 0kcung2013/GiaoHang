import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../support/widgets/support_work_theme.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../data/support_order_repository.dart';
import '../dialogs/support_order_proof_dialog.dart';
import '../models/support_order_proof.dart';
import '../utils/support_order_proof_strings.dart';
import '../utils/support_order_ui.dart';
import 'support_order_information_components.dart';
import 'support_order_proof_image.dart';

class SupportOrderProofs extends StatefulWidget {
  const SupportOrderProofs({
    required this.orderId,
    required this.repository,
    this.includeReturnEvidence = false,
    this.highlightedProofIds = const {},
    super.key,
  });

  final String orderId;
  final SupportOrderRepository repository;
  final bool includeReturnEvidence;
  final Set<String> highlightedProofIds;

  @override
  State<SupportOrderProofs> createState() => _SupportOrderProofsState();
}

class _SupportOrderProofsState extends State<SupportOrderProofs> {
  late Future<List<SupportOrderProof>?> _proofs;
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant SupportOrderProofs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.orderId != widget.orderId ||
        oldWidget.repository != widget.repository) {
      _load();
    }
  }

  void _load() {
    _revision++;
    _proofs = _fetch();
  }

  Future<List<SupportOrderProof>?> _fetch() async {
    try {
      return await widget.repository.fetchDeliveryProofs(widget.orderId);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SupportOrderInfoSection(
      title: SupportOrderProofStrings.title,
      icon: Icons.photo_library_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => setState(_load),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: isDark
                    ? ReviewHudColors.cyan
                    : SupportWorkColors.cyan,
                textStyle: isDark
                    ? AppTextStyles.labelMedium
                    : SupportWorkText.sans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text(SupportOrderProofStrings.refresh),
            ),
          ),
          FutureBuilder<List<SupportOrderProof>?>(
            future: _proofs,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl2),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: isDark
                          ? ReviewHudColors.cyan
                          : SupportWorkColors.cyan,
                      semanticsLabel: SupportOrderProofStrings.loading,
                    ),
                  ),
                );
              }
              if (snapshot.hasError || snapshot.data == null) {
                return Text(
                  SupportOrderProofStrings.loadError,
                  style: isDark
                      ? AppTextStyles.bodySmall.copyWith(
                          color: ReviewHudColors.red,
                        )
                      : SupportWorkText.sans(
                          fontSize: 12.5,
                          color: SupportWorkColors.error,
                        ),
                );
              }
              final proofs = {
                for (final proof in snapshot.data ?? <SupportOrderProof>[])
                  proof.stage: proof,
              };
              return LayoutBuilder(
                builder: (context, constraints) {
                  final wide =
                      constraints.maxWidth >= 560 &&
                      MediaQuery.textScalerOf(context).scale(1) < 1.4;
                  final width = wide
                      ? (constraints.maxWidth - AppSpacing.lg) / 2
                      : constraints.maxWidth;
                  return Wrap(
                    spacing: AppSpacing.lg,
                    runSpacing: AppSpacing.lg,
                    children: [
                      for (final stage in [
                        'pickup',
                        'delivery',
                        if (widget.includeReturnEvidence ||
                            proofs.containsKey('return'))
                          'return',
                        for (final stage in proofs.keys)
                          if ((pickupProofPhotoNumber(stage) ?? 0) > 1 ||
                              (deliveryProofPhotoNumber(stage) ?? 0) > 1 ||
                              (returnProofPhotoNumber(stage) ?? 0) > 1 ||
                              stage == returnSignatureStage)
                            stage,
                        if (widget.includeReturnEvidence &&
                            !proofs.containsKey(returnSignatureStage))
                          returnSignatureStage,
                      ])
                        SizedBox(
                          width: width,
                          child: _ProofCard(
                            key: ValueKey('$stage:$_revision'),
                            stage: stage,
                            proof: proofs[stage],
                            highlighted: widget.highlightedProofIds.contains(
                              proofs[stage]?.id,
                            ),
                            repository: widget.repository,
                          ),
                        ),
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ProofCard extends StatelessWidget {
  const _ProofCard({
    required this.stage,
    required this.proof,
    required this.repository,
    required this.highlighted,
    super.key,
  });

  final String stage;
  final SupportOrderProof? proof;
  final SupportOrderRepository repository;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final photo = proof;
    final label = SupportOrderProofStrings.stageLabel(stage);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark
            ? ReviewHudColors.surfaceSubtle
            : SupportWorkColors.panel,
        borderRadius: isDark ? AppRadius.md : SupportWorkRadius.controlBorder,
        border: Border.all(
          color: isDark ? ReviewHudColors.border : SupportWorkColors.border,
        ),
        boxShadow: isDark ? null : SupportWorkColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                pickupProofPhotoNumber(stage) != null
                    ? Icons.inventory_2_outlined
                    : deliveryProofPhotoNumber(stage) != null
                    ? Icons.local_shipping_outlined
                    : Icons.assignment_return_outlined,
                size: 19,
                color: isDark ? ReviewHudColors.cyan : SupportWorkColors.cyan,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  style: isDark
                      ? AppTextStyles.labelMedium.copyWith(
                          color: ReviewHudColors.text,
                        )
                      : SupportWorkText.sans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: SupportWorkColors.text,
                        ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (highlighted)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Text(
                'Tài xế đính kèm khi kháng cáo',
                style: isDark
                    ? null
                    : SupportWorkText.sans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: SupportWorkColors.warning,
                      ),
              ),
            ),
          if (photo == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl2),
              child: Text(
                SupportOrderProofStrings.notVisible,
                style: isDark
                    ? AppTextStyles.bodySmall.copyWith(
                        color: ReviewHudColors.textMuted,
                      )
                    : SupportWorkText.sans(
                        fontSize: 12.5,
                        color: SupportWorkColors.textMuted,
                      ),
              ),
            )
          else ...[
            ClipRRect(
              borderRadius: AppRadius.sm,
              child: SizedBox(
                height: 192,
                child: SupportOrderProofImage(
                  loadUrl: () =>
                      repository.resolveDeliveryProofUrl(photo.storagePath),
                  semanticLabel: label,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              SupportOrderUi.formatDateTime(photo.capturedAt),
              style: isDark
                  ? AppTextStyles.bodySmall.copyWith(
                      color: ReviewHudColors.textSecondary,
                    )
                  : SupportWorkText.mono(
                      fontSize: 11.5,
                      color: SupportWorkColors.textSecondary,
                    ),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: () => showSupportOrderProofDialog(
                context,
                proof: photo,
                repository: repository,
              ),
              style: OutlinedButton.styleFrom(
                backgroundColor: isDark
                    ? ReviewHudColors.surface
                    : SupportWorkColors.panel,
                foregroundColor: isDark
                    ? ReviewHudColors.cyan
                    : SupportWorkColors.cyan,
                textStyle: isDark
                    ? AppTextStyles.labelMedium
                    : SupportWorkText.sans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                minimumSize: const Size(48, 48),
                side: BorderSide(
                  color: isDark
                      ? ReviewHudColors.borderStrong
                      : SupportWorkColors.borderStrong,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: isDark
                      ? AppRadius.sm
                      : SupportWorkRadius.controlBorder,
                ),
              ),
              icon: const Icon(Icons.zoom_in_rounded, size: 20),
              label: const Text(SupportOrderProofStrings.view),
            ),
          ],
        ],
      ),
    );
  }
}
