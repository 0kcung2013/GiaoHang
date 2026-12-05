import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../support_digital_twin/twin_frame_stub.dart'
    if (dart.library.js_interop) '../../support_digital_twin/twin_frame_web.dart';
import '../../support_digital_twin/twin_work_data.dart';
import '../constants/support_ticket_strings.dart';
import 'support_work_theme.dart';

class SupportWorkDashboard extends StatelessWidget {
  const SupportWorkDashboard({
    required this.overview,
    required this.onBackToQueue,
    required this.data,
    required this.onRefresh,
    required this.onCaseSelected,
    required this.queue,
    super.key,
  });

  final bool overview;
  final VoidCallback onBackToQueue;
  final TwinWorkData data;
  final VoidCallback onRefresh;
  final ValueChanged<String> onCaseSelected;
  final Widget queue;

  @override
  Widget build(BuildContext context) => IndexedStack(
    index: overview ? 1 : 0,
    sizing: StackFit.expand,
    children: [
      queue,
      Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: onBackToQueue,
                style: OutlinedButton.styleFrom(
                  foregroundColor: SupportWorkColors.cyan,
                  backgroundColor: SupportWorkColors.panel,
                  side: const BorderSide(color: SupportWorkColors.borderStrong),
                  shape: const RoundedRectangleBorder(
                    borderRadius: SupportWorkRadius.controlBorder,
                  ),
                ),
                icon: const Icon(
                  CupertinoIcons.chevron_left,
                  size: 14,
                  color: SupportWorkColors.cyan,
                ),
                label: const Text(SupportTicketStrings.workProcess),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: SupportWorkPanel(
                child: TwinFrame(
                  workData: data,
                  onWorkRefresh: onRefresh,
                  onCaseSelected: onCaseSelected,
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
