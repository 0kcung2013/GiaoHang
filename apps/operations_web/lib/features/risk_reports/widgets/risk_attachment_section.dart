import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/risk_report_strings.dart';
import '../dialogs/risk_photo_viewer.dart';
import '../data/risk_report_repository.dart';
import '../services/risk_location_address_service.dart';

typedef RiskLocationAddressResolver =
    Future<String> Function(double latitude, double longitude);

class RiskAttachmentSection extends StatelessWidget {
  const RiskAttachmentSection({
    required this.items,
    this.addressResolver,
    super.key,
  });

  final List<RiskReportAttachmentView>? items;
  final RiskLocationAddressResolver? addressResolver;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final all = items;
    final photos =
        all
            ?.where(
              (entry) =>
                  entry.attachment.evidenceType == RiskEvidenceType.photo,
            )
            .toList() ??
        const <RiskReportAttachmentView>[];
    final locations =
        all
            ?.where(
              (entry) =>
                  entry.attachment.evidenceType == RiskEvidenceType.location,
            )
            .toList() ??
        const <RiskReportAttachmentView>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.collections_outlined,
                  size: 16,
                  color: isDark
                      ? ReviewHudColors.cyan
                      : AppColors.textSecondary,
                ),
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Text(
                    RiskReportStrings.evidenceTitle,
                    style: AppTextStyles.labelMedium.copyWith(
                      color: isDark
                          ? ReviewHudColors.text
                          : AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (photos.isNotEmpty)
              _CountPill(
                label: '${photos.length} ảnh',
                color: isDark ? ReviewHudColors.cyan : AppColors.info,
              ),
            if (locations.isNotEmpty)
              _CountPill(
                label: '${locations.length} vị trí',
                color: isDark ? ReviewHudColors.emerald : AppColors.success,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (all == null)
          const _AttachmentLoading()
        else if (all.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: isDark ? ReviewHudColors.surfaceSubtle : AppColors.bgLight,
              borderRadius: AppRadius.md,
              border: Border.all(
                color: isDark ? ReviewHudColors.borderSubtle : AppColors.border,
              ),
            ),
            child: Text(
              RiskReportStrings.noAttachments,
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark ? ReviewHudColors.textMuted : AppColors.textMuted,
              ),
            ),
          )
        else ...[
          if (photos.isNotEmpty)
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: photos
                  .map(
                    (item) => _PhotoCard(
                      item: item,
                      onOpen: item.signedUrl == null
                          ? null
                          : () {
                              final viewable = photos
                                  .where((entry) => entry.signedUrl != null)
                                  .toList();
                              final index = viewable.indexOf(item);
                              if (index < 0) return;
                              showDialog<void>(
                                context: context,
                                builder: (_) => RiskPhotoViewer(
                                  urls: viewable
                                      .map((entry) => entry.signedUrl!)
                                      .toList(),
                                  initialIndex: index,
                                ),
                              );
                            },
                    ),
                  )
                  .toList(),
            ),
          if (photos.isNotEmpty && locations.isNotEmpty)
            const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < locations.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            _LocationEvidence(
              attachment: locations[i].attachment,
              addressResolver: addressResolver,
            ),
          ],
        ],
      ],
    );
  }
}

class _CountPill extends StatelessWidget {
  const _CountPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.14),
      borderRadius: AppRadius.full,
      border: Border.all(color: color.withValues(alpha: 0.35)),
    ),
    child: Text(
      label,
      style: AppTextStyles.labelSmall.copyWith(
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        color: color,
      ),
    ),
  );
}

class _PhotoCard extends StatelessWidget {
  const _PhotoCard({required this.item, required this.onOpen});

  final RiskReportAttachmentView item;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: 172,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: isDark ? ReviewHudColors.bgDeep : AppColors.bgLight,
        borderRadius: AppRadius.md,
        border: Border.all(
          color: isDark ? ReviewHudColors.border : AppColors.border,
        ),
      ),
      child: InkWell(
        onTap: onOpen,
        child: AspectRatio(
          aspectRatio: 4 / 3,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (item.signedUrl == null)
                Center(
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: isDark
                        ? ReviewHudColors.textMuted
                        : AppColors.textMuted,
                  ),
                )
              else
                Image.network(
                  item.signedUrl!,
                  fit: BoxFit.cover,
                  semanticLabel: 'Ảnh bằng chứng báo cáo sự cố',
                  errorBuilder: (_, _, _) => Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: isDark
                          ? ReviewHudColors.textMuted
                          : AppColors.textMuted,
                    ),
                  ),
                ),
              if (onOpen != null)
                Positioned(
                  right: 6,
                  bottom: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xBF030816),
                      borderRadius: AppRadius.sm,
                      border: Border.all(
                        color: ReviewHudColors.cyan.withValues(alpha: 0.45),
                      ),
                    ),
                    child: const Icon(
                      Icons.zoom_in_rounded,
                      size: 14,
                      color: ReviewHudColors.cyan,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocationEvidence extends StatefulWidget {
  const _LocationEvidence({required this.attachment, this.addressResolver});

  final RiskReportAttachment attachment;
  final RiskLocationAddressResolver? addressResolver;

  @override
  State<_LocationEvidence> createState() => _LocationEvidenceState();
}

class _LocationEvidenceState extends State<_LocationEvidence> {
  late final Future<String> _address;

  @override
  void initState() {
    super.initState();
    final latitude = widget.attachment.latitude!;
    final longitude = widget.attachment.longitude!;
    _address =
        (widget.addressResolver ?? const RiskLocationAddressService().resolve)(
          latitude,
          longitude,
        );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final latitude = widget.attachment.latitude!;
    final longitude = widget.attachment.longitude!;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: isDark ? ReviewHudColors.surfaceSubtle : AppColors.bgLight,
        borderRadius: AppRadius.md,
        border: Border.all(
          color: isDark ? ReviewHudColors.border : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: (isDark ? ReviewHudColors.cyan : AppColors.info)
                  .withValues(alpha: 0.14),
              borderRadius: AppRadius.sm,
            ),
            child: Icon(
              Icons.location_on_outlined,
              size: 18,
              color: isDark ? ReviewHudColors.cyan : AppColors.info,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: FutureBuilder<String>(
              future: _address,
              builder: (context, snapshot) => Text(
                snapshot.hasData
                    ? snapshot.data!
                    : snapshot.hasError
                    ? RiskReportStrings.addressUnavailable
                    : RiskReportStrings.resolvingAddress,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(
                  color: snapshot.hasError
                      ? (isDark ? ReviewHudColors.red : AppColors.error)
                      : (isDark ? ReviewHudColors.text : AppColors.textPrimary),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          TextButton.icon(
            onPressed: () => _openMap(latitude, longitude),
            icon: const Icon(Icons.open_in_new_rounded, size: 15),
            label: const Text(RiskReportStrings.openMap),
            style: TextButton.styleFrom(
              foregroundColor: isDark ? ReviewHudColors.cyan : AppColors.info,
              minimumSize: const Size(48, 40),
              textStyle: AppTextStyles.labelSmall.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openMap(double latitude, double longitude) {
    return launchUrl(
      Uri.parse(
        'https://www.openstreetmap.org/?mlat=$latitude&mlon=$longitude'
        '#map=17/$latitude/$longitude',
      ),
      mode: LaunchMode.externalApplication,
    );
  }
}

class _AttachmentLoading extends StatelessWidget {
  const _AttachmentLoading();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: 172,
      height: 120,
      decoration: BoxDecoration(
        color: isDark ? ReviewHudColors.surfaceSubtle : AppColors.border,
        borderRadius: AppRadius.md,
      ),
    );
  }
}
