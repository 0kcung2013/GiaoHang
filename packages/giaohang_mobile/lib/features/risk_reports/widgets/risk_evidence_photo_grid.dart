import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../core/theme/mobile_ui_style.dart';
import '../data/risk_report_repository.dart';

Future<void> showRiskEvidencePhotoPreview(
  BuildContext context, {
  required List<RiskPhotoInput> photos,
  int initialIndex = 0,
}) {
  if (photos.isEmpty) return Future<void>.value();
  final safeIndex = initialIndex.clamp(0, photos.length - 1);
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.88),
    builder: (_) => _RiskEvidencePhotoViewerDialog(
      photos: photos,
      initialIndex: safeIndex,
    ),
  );
}

class RiskEvidencePhotoGrid extends StatelessWidget {
  const RiskEvidencePhotoGrid({
    required this.photos,
    this.onRemovePhoto,
    super.key,
  });

  final List<RiskPhotoInput> photos;
  final ValueChanged<int>? onRemovePhoto;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (var index = 0; index < photos.length; index++)
          _RiskEvidencePhotoTile(
            photo: photos[index],
            index: index,
            onPreview: () => showRiskEvidencePhotoPreview(
              context,
              photos: photos,
              initialIndex: index,
            ),
            onRemove: onRemovePhoto == null
                ? null
                : () => onRemovePhoto!(index),
          ),
      ],
    );
  }
}

class _RiskEvidencePhotoTile extends StatelessWidget {
  const _RiskEvidencePhotoTile({
    required this.photo,
    required this.index,
    required this.onPreview,
    required this.onRemove,
  });

  static const double _tileSize = 84;

  final RiskPhotoInput photo;
  final int index;
  final VoidCallback onPreview;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    final number = index + 1;
    return SizedBox.square(
      dimension: _tileSize,
      child: ClipRRect(
        borderRadius: style.radius.md,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Semantics(
              button: true,
              label: 'Xem ảnh $number',
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: style.bgLight,
                  borderRadius: style.radius.md,
                  border: Border.all(color: style.border),
                ),
                child: Image.memory(
                  photo.bytes,
                  fit: BoxFit.cover,
                  cacheWidth: 240,
                  semanticLabel: 'Ảnh $number',
                  errorBuilder: (_, _, _) => Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: style.textMuted,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  key: ValueKey('risk-evidence-photo-$index'),
                  onTap: onPreview,
                  borderRadius: style.radius.md,
                ),
              ),
            ),
            if (onRemove != null)
              Positioned(
                top: 0,
                right: 0,
                child: Tooltip(
                  message: 'Bỏ ảnh $number',
                  child: Semantics(
                    button: true,
                    label: 'Bỏ ảnh $number',
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: ValueKey('risk-evidence-remove-photo-$index'),
                        onTap: onRemove,
                        borderRadius: style.radius.full,
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: style.primary.withValues(alpha: 0.84),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.close_rounded,
                              size: 15,
                              color: style.textOnDark,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RiskEvidencePhotoViewerDialog extends StatefulWidget {
  const _RiskEvidencePhotoViewerDialog({
    required this.photos,
    required this.initialIndex,
  });

  final List<RiskPhotoInput> photos;
  final int initialIndex;

  @override
  State<_RiskEvidencePhotoViewerDialog> createState() =>
      _RiskEvidencePhotoViewerDialogState();
}

class _RiskEvidencePhotoViewerDialogState
    extends State<_RiskEvidencePhotoViewerDialog> {
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    if (index < 0 || index >= widget.photos.length) return;
    _pageController.animateToPage(
      index,
      duration: AppDuration.fast,
      curve: AppCurve.standard,
    );
  }

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    final total = widget.photos.length;
    return Dialog.fullscreen(
      backgroundColor: Colors.transparent,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Ảnh ${_currentIndex + 1}/$total',
                      style: AppTextStyles.labelLarge.copyWith(
                        color: style.textOnDark,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('risk-photo-viewer-close'),
                    tooltip: 'Đóng xem ảnh',
                    onPressed: () => Navigator.of(context).pop(),
                    style: IconButton.styleFrom(
                      backgroundColor: style.primary.withValues(alpha: 0.72),
                      foregroundColor: style.textOnDark,
                      minimumSize: const Size.square(44),
                    ),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: total,
                onPageChanged: (index) => setState(() => _currentIndex = index),
                itemBuilder: (context, index) {
                  final photo = widget.photos[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: Center(
                      child: InteractiveViewer(
                        minScale: 1,
                        maxScale: 4,
                        child: Image.memory(
                          photo.bytes,
                          fit: BoxFit.contain,
                          semanticLabel: 'Ảnh ${index + 1}',
                          errorBuilder: (_, _, _) => Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.broken_image_outlined,
                                color: style.textOnDark,
                                size: 40,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                'Không hiển thị được ảnh.',
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: style.textOnDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (total > 1)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      key: const ValueKey('risk-photo-viewer-prev'),
                      tooltip: 'Ảnh trước',
                      onPressed: _currentIndex > 0
                          ? () => _goTo(_currentIndex - 1)
                          : null,
                      style: IconButton.styleFrom(
                        backgroundColor: style.primary.withValues(alpha: 0.72),
                        disabledBackgroundColor: style.primary.withValues(
                          alpha: 0.3,
                        ),
                        foregroundColor: style.textOnDark,
                        disabledForegroundColor: style.textOnDark.withValues(
                          alpha: 0.4,
                        ),
                      ),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    for (var i = 0; i < total; i++)
                      Container(
                        width: i == _currentIndex ? 18 : 7,
                        height: 7,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: i == _currentIndex
                              ? style.textOnDark
                              : style.textOnDark.withValues(alpha: 0.35),
                          borderRadius: style.radius.full,
                        ),
                      ),
                    const SizedBox(width: AppSpacing.md),
                    IconButton(
                      key: const ValueKey('risk-photo-viewer-next'),
                      tooltip: 'Ảnh tiếp theo',
                      onPressed: _currentIndex < total - 1
                          ? () => _goTo(_currentIndex + 1)
                          : null,
                      style: IconButton.styleFrom(
                        backgroundColor: style.primary.withValues(alpha: 0.72),
                        disabledBackgroundColor: style.primary.withValues(
                          alpha: 0.3,
                        ),
                        foregroundColor: style.textOnDark,
                        disabledForegroundColor: style.textOnDark.withValues(
                          alpha: 0.4,
                        ),
                      ),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              )
            else
              const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}
