import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../../support_reviews/twin/review_hud_theme.dart';
import '../data/admin_driver_media_resolver.dart';

class AdminDriverMediaPreview extends StatefulWidget {
  const AdminDriverMediaPreview({
    super.key,
    required this.label,
    required this.storedValue,
    required this.resolver,
    this.width = 132,
    this.height = 104,
  });

  final String label;
  final String? storedValue;
  final AdminDriverMediaResolver resolver;
  final double width;
  final double height;

  @override
  State<AdminDriverMediaPreview> createState() =>
      _AdminDriverMediaPreviewState();
}

class _AdminDriverMediaPreviewState extends State<AdminDriverMediaPreview> {
  late Future<String?> _resolvedUrl;

  @override
  void initState() {
    super.initState();
    _resolvedUrl = widget.resolver.resolve(widget.storedValue);
  }

  @override
  void didUpdateWidget(covariant AdminDriverMediaPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.storedValue != widget.storedValue ||
        oldWidget.resolver != widget.resolver) {
      _resolvedUrl = widget.resolver.resolve(widget.storedValue);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: FutureBuilder<String?>(
        future: _resolvedUrl,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _MediaFrame(
              label: widget.label,
              isDark: isDark,
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: isDark ? ReviewHudColors.cyan : AppColors.accent,
                  ),
                ),
              ),
            );
          }
          if (snapshot.hasError) {
            return _MediaFrame(
              label: widget.label,
              isDark: isDark,
              child: Center(
                child: Icon(
                  Icons.broken_image_outlined,
                  color: isDark ? ReviewHudColors.red : AppColors.error,
                ),
              ),
            );
          }
          final url = snapshot.data;
          if (url == null || url.isEmpty) {
            return _MediaFrame(
              label: widget.label,
              isDark: isDark,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.image_not_supported_outlined,
                        size: 20,
                        color: isDark
                            ? ReviewHudColors.textMuted
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Chưa có ảnh',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: isDark
                              ? ReviewHudColors.textMuted
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
          return Material(
            color: isDark ? ReviewHudColors.surfaceSubtle : AppColors.bgLight,
            borderRadius: AppRadius.md,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _showFullImage(context, url, isDark),
              child: _MediaFrame(
                label: widget.label,
                isDark: isDark,
                zoomable: true,
                child: Image.network(
                  url,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: isDark ? ReviewHudColors.red : AppColors.error,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showFullImage(BuildContext context, String url, bool isDark) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: isDark
            ? ReviewHudColors.surfaceStrong
            : AppColors.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: isDark ? ReviewHudColors.border : AppColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960, maxHeight: 760),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 10, 12),
                child: Row(
                  children: [
                    Icon(
                      Icons.photo_outlined,
                      size: 18,
                      color: isDark ? ReviewHudColors.cyan : AppColors.accent,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.label,
                        style: AppTextStyles.headingSmall.copyWith(
                          color: isDark
                              ? ReviewHudColors.text
                              : AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Đóng',
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      icon: Icon(
                        Icons.close_rounded,
                        color: isDark
                            ? ReviewHudColors.textSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Divider(
                height: 1,
                color: isDark ? ReviewHudColors.borderSubtle : AppColors.border,
              ),
              Flexible(
                child: Container(
                  width: double.infinity,
                  color: isDark ? ReviewHudColors.bgDeep : AppColors.bgLight,
                  child: InteractiveViewer(
                    minScale: 0.8,
                    maxScale: 4,
                    child: Image.network(url, fit: BoxFit.contain),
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

class _MediaFrame extends StatelessWidget {
  const _MediaFrame({
    required this.label,
    required this.isDark,
    required this.child,
    this.zoomable = false,
  });

  final String label;
  final bool isDark;
  final Widget child;
  final bool zoomable;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? ReviewHudColors.surfaceSubtle : AppColors.bgLight,
        borderRadius: AppRadius.md,
        border: Border.all(
          color: isDark ? ReviewHudColors.border : AppColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          if (zoomable)
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: const Color(0xB8040C1D),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: ReviewHudColors.cyan.withValues(alpha: 0.45),
                  ),
                ),
                child: const Icon(
                  Icons.zoom_in_rounded,
                  size: 15,
                  color: ReviewHudColors.cyan,
                ),
              ),
            ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: isDark
                      ? [const Color(0xCC040C1D), const Color(0xF2040C1D)]
                      : [
                          AppColors.primary.withValues(alpha: 0.76),
                          AppColors.primary.withValues(alpha: 0.9),
                        ],
                ),
              ),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTextStyles.labelSmall.copyWith(
                  color: isDark ? ReviewHudColors.text : AppColors.textOnDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
