import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../constants/journey_palette.dart';
import '../constants/journey_strings.dart';

class JourneyArchiveHeader extends StatelessWidget {
  const JourneyArchiveHeader({
    required this.onCases,
    required this.onRefresh,
    super.key,
  });
  final VoidCallback onCases;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.lg,
      AppSpacing.md,
      AppSpacing.lg,
      AppSpacing.sm,
    ),
    child: Row(
      children: [
        Flexible(
          child: Text(
            JourneyStrings.catalogTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.headingSmall.copyWith(
              color: JourneyPalette.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 4),
        IconButton(
          tooltip: JourneyStrings.refresh,
          onPressed: onRefresh,
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          color: JourneyPalette.inkSecondary,
        ),
        const Spacer(),
        Material(
          color: JourneyPalette.subtleBg,
          borderRadius: AppRadius.sm,
          child: InkWell(
            borderRadius: AppRadius.sm,
            onTap: onCases,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Text(
                'Hồ sơ',
                style: AppTextStyles.labelSmall.copyWith(
                  color: JourneyPalette.inkSecondary,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
