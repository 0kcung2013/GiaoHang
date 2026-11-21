import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../dispatch_preferences_providers.dart';
import '../dispatch_preferences_strings.dart';

class DestinationUsageNotice extends ConsumerStatefulWidget {
  const DestinationUsageNotice({super.key, required this.userId});

  final String userId;

  @override
  ConsumerState<DestinationUsageNotice> createState() =>
      _DestinationUsageNoticeState();
}

class _DestinationUsageNoticeState extends ConsumerState<DestinationUsageNotice>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _refresh() => ref.invalidate(destinationUsageProvider(widget.userId));

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final usage = ref.watch(destinationUsageProvider(widget.userId));
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.bgLight,
          borderRadius: AppRadius.md,
          border: Border.all(color: AppColors.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: usage.when(
            loading: () => Text(
              DispatchPreferencesStrings.usageLoading,
              style: AppTextStyles.bodySmall,
            ),
            error: (_, _) => Row(
              children: [
                Expanded(
                  child: Text(
                    DispatchPreferencesStrings.usageError,
                    style: AppTextStyles.bodySmall,
                  ),
                ),
                IconButton(
                  tooltip: DispatchPreferencesStrings.retry,
                  onPressed: _refresh,
                  icon: const Icon(Icons.refresh_rounded),
                  color: AppColors.accent,
                ),
              ],
            ),
            data: (value) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DispatchPreferencesStrings.usageRemaining(
                    value.remaining,
                    value.dailyLimit,
                  ),
                  style: AppTextStyles.labelMedium.copyWith(
                    color: value.remaining == 0
                        ? AppColors.warning
                        : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  DispatchPreferencesStrings.usageReset,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
