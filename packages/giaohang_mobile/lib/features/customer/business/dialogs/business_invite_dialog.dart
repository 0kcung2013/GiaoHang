import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import '../business_strings.dart';

Future<String?> showBusinessInviteDialog(BuildContext context) =>
    showDialog<String>(context: context, builder: (_) => const _InviteDialog());

class _InviteDialog extends StatefulWidget {
  const _InviteDialog();
  @override
  State<_InviteDialog> createState() => _InviteDialogState();
}

class _InviteDialogState extends State<_InviteDialog> {
  final controller = TextEditingController();
  final form = GlobalKey<FormState>();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: AppColors.bgCard,
    shape: const RoundedRectangleBorder(borderRadius: AppRadius.xl),
    title: const Text(BusinessText.invite),
    content: Form(
      key: form,
      child: TextFormField(
        controller: controller,
        autofocus: true,
        keyboardType: TextInputType.emailAddress,
        autofillHints: const [AutofillHints.email],
        decoration: const InputDecoration(labelText: BusinessText.email),
        validator: (value) =>
            RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value?.trim() ?? '')
            ? null
            : BusinessText.invalidEmail,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text(BusinessText.cancel),
      ),
      FilledButton(
        style: FilledButton.styleFrom(backgroundColor: AppColors.accent),
        onPressed: () {
          if (form.currentState!.validate()) {
            Navigator.pop(context, controller.text.trim().toLowerCase());
          }
        },
        child: const Text(BusinessText.invite),
      ),
    ],
  );
}
