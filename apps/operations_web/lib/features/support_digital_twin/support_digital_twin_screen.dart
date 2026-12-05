import 'package:flutter/widgets.dart';
import '../support/widgets/support_workspace_scaffold.dart';
import 'twin_frame_stub.dart'
    if (dart.library.js_interop) 'twin_frame_web.dart';

class SupportDigitalTwinScreen extends StatelessWidget {
  const SupportDigitalTwinScreen({super.key});

  @override
  Widget build(BuildContext context) => const SupportWorkspaceScaffold(
    activeSection: SupportWorkspaceSection.overview,
    body: TwinFrame(commandCenter: true),
  );
}
