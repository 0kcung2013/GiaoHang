import 'dart:typed_data';
import '../../widgets/driver_ui_tokens.dart';

import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../../core/services/delivery_proof_service.dart';

class DriverProofPhotoGallery extends StatelessWidget {
  const DriverProofPhotoGallery({
    super.key,
    required this.title,
    required this.guidance,
    required this.accent,
    required this.photos,
    required this.isCapturing,
    required this.onAdd,
    required this.onRemove,
    this.error,
  });

  static const _capture = 'Chụp ảnh';
  static const _add = 'Thêm ảnh';
  static const _busy = 'Đang lấy ảnh…';

  final String title;
  final String guidance;
  final Color accent;
  final List<Uint8List> photos;
  final bool isCapturing;
  final VoidCallback? onAdd;
  final ValueChanged<int>? onRemove;
  final String? error;

  @override
  Widget build(BuildContext context) {
    const limit = DeliveryProofService.maxProofPhotos;
    final count = photos.length;
    final captureButton = OutlinedButton.icon(
      onPressed: onAdd,
      icon: isCapturing
          ? const SizedBox.square(
              dimension: AppSpacing.lg,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.add_a_photo_outlined, size: 20),
      label: Text(
        isCapturing
            ? _busy
            : count == 0
            ? _capture
            : _add,
      ),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: DriverColors.primary,
        backgroundColor: accent.withValues(alpha: 0.08),
        disabledBackgroundColor: DriverColors.bgLight,
        side: BorderSide(color: accent.withValues(alpha: 0.5)),
        shape: const RoundedRectangleBorder(borderRadius: DriverRadius.full),
        textStyle: AppTextStyles.labelMedium,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: AppTextStyles.headingSmall)),
            const SizedBox(width: AppSpacing.sm),
            Semantics(
              liveRegion: true,
              label: '$count trên $limit ảnh',
              excludeSemantics: true,
              child: Text(
                '$count/$limit',
                style: AppTextStyles.mono.copyWith(
                  color: DriverColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        if (count == 0)
          Text(
            guidance,
            style: AppTextStyles.bodySmall.copyWith(
              color: DriverColors.textSecondary,
            ),
          ),
        if (count > 0)
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (var index = 0; index < count; index++)
                _ProofThumbnail(
                  bytes: photos[index],
                  title: title,
                  index: index,
                  onRemove: onRemove == null ? null : () => onRemove!(index),
                ),
            ],
          ),
        if (count < limit) ...[
          const SizedBox(height: AppSpacing.sm),
          if (count == 0)
            SizedBox(width: double.infinity, child: captureButton)
          else
            captureButton,
        ],
        if (error != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Semantics(
            liveRegion: true,
            child: Text(
              error!,
              style: AppTextStyles.bodySmall.copyWith(
                color: DriverColors.error,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ProofThumbnail extends StatelessWidget {
  const _ProofThumbnail({
    required this.bytes,
    required this.title,
    required this.index,
    required this.onRemove,
  });

  final Uint8List bytes;
  final String title;
  final int index;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: AppSpacing.xl4 * 2,
      child: ClipRRect(
        borderRadius: DriverRadius.md,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              color: DriverColors.bgLight,
              foregroundDecoration: BoxDecoration(
                border: Border.all(color: DriverColors.border),
                borderRadius: DriverRadius.md,
              ),
              child: Image.memory(
                bytes,
                fit: BoxFit.cover,
                cacheWidth: 240,
                semanticLabel: '$title ${index + 1}',
              ),
            ),
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                onPressed: onRemove,
                tooltip: 'Xóa ảnh ${index + 1}',
                color: DriverColors.textOnDark,
                disabledColor: DriverColors.textMuted,
                style: IconButton.styleFrom(
                  backgroundColor: DriverColors.primary.withValues(alpha: 0.86),
                  minimumSize: const Size.square(AppSpacing.xl5),
                ),
                icon: const Icon(Icons.close_rounded, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
