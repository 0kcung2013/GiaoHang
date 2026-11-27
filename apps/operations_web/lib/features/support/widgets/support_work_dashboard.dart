import 'package:flutter/material.dart';

import '../../support_digital_twin/twin_frame_stub.dart'
    if (dart.library.js_interop) '../../support_digital_twin/twin_frame_web.dart';
import '../../support_digital_twin/twin_work_data.dart';
import '../constants/support_ticket_strings.dart';

class SupportWorkDashboard extends StatelessWidget {
  const SupportWorkDashboard({
    required this.overview,
    required this.onViewChanged,
    required this.data,
    required this.onRefresh,
    required this.onCaseSelected,
    required this.queue,
    super.key,
  });

  final bool overview;
  final ValueChanged<bool> onViewChanged;
  final TwinWorkData data;
  final VoidCallback onRefresh;
  final ValueChanged<String> onCaseSelected;
  final Widget queue;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Material(
        color: const Color(0xFF11232D),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: SegmentedButton<bool>(
              style: ButtonStyle(
                side: const WidgetStatePropertyAll(
                  BorderSide(color: Color(0xFF52707B)),
                ),
                foregroundColor: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.selected)
                      ? const Color(0xFF092920)
                      : const Color(0xFFE6F4F2),
                ),
                backgroundColor: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.selected)
                      ? const Color(0xFF72DFBF)
                      : const Color(0xFF11232D),
                ),
              ),
              showSelectedIcon: false,
              selected: {overview},
              onSelectionChanged: (value) => onViewChanged(value.single),
              segments: const [
                ButtonSegment(
                  value: true,
                  icon: Icon(Icons.space_dashboard_outlined),
                  label: Text(SupportTicketStrings.workOverview),
                ),
                ButtonSegment(
                  value: false,
                  icon: Icon(Icons.inbox_outlined),
                  label: Text(SupportTicketStrings.workProcess),
                ),
              ],
            ),
          ),
        ),
      ),
      Expanded(
        child: IndexedStack(
          index: overview ? 0 : 1,
          sizing: StackFit.expand,
          children: [
            TwinFrame(
              workData: data,
              onWorkRefresh: onRefresh,
              onCaseSelected: onCaseSelected,
            ),
            queue,
          ],
        ),
      ),
    ],
  );
}
