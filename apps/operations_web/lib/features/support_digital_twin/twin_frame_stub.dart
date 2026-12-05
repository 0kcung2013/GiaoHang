import 'package:flutter/widgets.dart';

import '../support/constants/support_ticket_strings.dart';
import 'twin_work_data.dart';

class TwinFrame extends StatelessWidget {
  const TwinFrame({
    this.workData,
    this.commandCenter = false,
    ValueChanged<String>? onCaseSelected,
    VoidCallback? onWorkRefresh,
    super.key,
  });

  final TwinWorkData? workData;
  final bool commandCenter;

  @override
  Widget build(BuildContext context) => Center(
    child: Text(
      commandCenter
          ? 'Trung tâm điều hành CSKH dùng trên Operations Web.'
          : workData == null
          ? 'Digital Twin dùng trên Operations Web.'
          : SupportTicketStrings.workTwinTitle,
    ),
  );
}
