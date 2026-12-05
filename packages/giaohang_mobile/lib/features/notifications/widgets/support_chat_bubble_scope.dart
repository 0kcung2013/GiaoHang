import 'package:flutter/widgets.dart';

import '../controllers/support_chat_bubble_controller.dart';

class SupportChatBubbleScope extends InheritedWidget {
  const SupportChatBubbleScope({
    required this.controller,
    required super.child,
    super.key,
  });

  final SupportChatBubbleController controller;

  @override
  bool updateShouldNotify(SupportChatBubbleScope oldWidget) =>
      controller != oldWidget.controller;
}

/// Keep the floating shortcut hidden until the conversation is closed.
mixin HideSupportChatBubble<T extends StatefulWidget> on State<T> {
  SupportChatBubbleController? _bubbleController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = context
        .dependOnInheritedWidgetOfExactType<SupportChatBubbleScope>()
        ?.controller;
    if (identical(controller, _bubbleController)) return;
    _bubbleController?.setConversationOpen(this, false);
    _bubbleController = controller;
    controller?.setConversationOpen(this, true);
  }

  @override
  void dispose() {
    _bubbleController?.setConversationOpen(this, false);
    super.dispose();
  }
}
