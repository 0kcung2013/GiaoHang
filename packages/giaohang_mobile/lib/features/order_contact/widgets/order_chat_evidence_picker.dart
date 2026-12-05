import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../core/theme/mobile_ui_style.dart';
import '../models/order_contact_message.dart';
import '../order_contact_strings.dart';
import '../utils/order_contact_time_formatter.dart';

Future<List<String>?> pickOrderChatEvidence(
  BuildContext context, {
  required List<OrderContactMessage> messages,
  required String currentUserId,
}) {
  final selected = <String>{};
  const limit = 20;
  final rows = messages.reversed.toList(growable: false);
  return showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: MobileUiStyle.of(context).bgCard,
    builder: (sheetContext) => StatefulBuilder(
      builder: (context, setState) => FractionallySizedBox(
        heightFactor: 0.82,
        child: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                title: const Text(OrderContactStrings.chooseEvidence),
                subtitle: const Text(OrderContactStrings.evidenceHint),
                trailing: CloseButton(
                  onPressed: () => Navigator.pop(sheetContext),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: rows.length,
                  itemBuilder: (context, index) {
                    final message = rows[index];
                    final checked = selected.contains(message.id);
                    return CheckboxListTile(
                      key: ValueKey('order-chat-evidence-${message.id}'),
                      title: Text(message.body),
                      subtitle: Text(
                        '${message.senderId == currentUserId ? OrderContactStrings.messageFromYou : OrderContactStrings.messageFromPeer}'
                        ' · ${formatOrderContactTime(message.sentAt)}',
                      ),
                      controlAffinity: ListTileControlAffinity.leading,
                      selected: checked,
                      value: checked,
                      onChanged: !checked && selected.length == limit
                          ? null
                          : (value) => setState(() {
                              if (value == true) {
                                selected.add(message.id);
                              } else {
                                selected.remove(message.id);
                              }
                            }),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: FilledButton(
                  onPressed: selected.isEmpty
                      ? null
                      : () => Navigator.pop(sheetContext, selected.toList()),
                  child: Text(
                    '${OrderContactStrings.nextWithEvidence} (${selected.length}/$limit)',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
