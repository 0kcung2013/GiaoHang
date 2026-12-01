import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../screens/widgets/driver_ui_tokens.dart';
import '../dispatch_preferences.dart';
import '../dispatch_preferences_strings.dart';

class DestinationHistorySheet extends StatefulWidget {
  const DestinationHistorySheet({super.key, required this.load});

  final Future<List<DispatchDestination>> Function() load;

  @override
  State<DestinationHistorySheet> createState() =>
      _DestinationHistorySheetState();
}

class _DestinationHistorySheetState extends State<DestinationHistorySheet> {
  late final _history = widget.load();

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: FutureBuilder<List<DispatchDestination>>(
      future: _history,
      builder: (context, snapshot) {
        final history = snapshot.data ?? const [];
        return ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.lg,
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm,
                0,
                AppSpacing.sm,
                AppSpacing.md,
              ),
              child: Text(
                DispatchPreferencesStrings.recentDestinations,
                style: AppTextStyles.headingMedium,
              ),
            ),
            if (snapshot.connectionState == ConnectionState.waiting)
              const LinearProgressIndicator()
            else if (history.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Text(
                  snapshot.hasError
                      ? DispatchPreferencesStrings.recentDestinationsError
                      : DispatchPreferencesStrings.recentDestinationsEmpty,
                  style: AppTextStyles.bodyMedium,
                ),
              )
            else
              for (final destination in history)
                ListTile(
                  leading: const Icon(
                    Icons.location_on_outlined,
                    color: DriverColors.accentInk,
                  ),
                  title: Text(
                    destination.label,
                    style: AppTextStyles.bodyMedium,
                  ),
                  onTap: () => Navigator.pop(context, destination),
                ),
          ],
        );
      },
    ),
  );
}
