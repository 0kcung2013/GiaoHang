import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_design/giaohang_design.dart';
import '../../account/constants/customer_account_strings.dart';
import '../../account/providers/customer_account_providers.dart';
import '../../account/utils/customer_profile_validation.dart';

abstract final class SenderContactEditorText {
  static const edit = 'Cập nhật thông tin';
  static const title = 'Thông tin người gửi';
  static const name = 'Họ và tên';
  static const phone = 'Số điện thoại';
  static const note = 'Lưu vào tài khoản để dùng cho các đơn tiếp theo.';
  static const save = 'Lưu thông tin';
  static const saving = 'Đang lưu…';
  static const cancel = 'Hủy';
  static const incomplete = 'Bổ sung họ tên và số điện thoại ngay tại đây.';
}

Future<void> showSenderContactEditor(
  BuildContext context, {
  required String userId,
  required String name,
  required String phone,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  isDismissible: false,
  enableDrag: false,
  backgroundColor: AppColors.bgCard,
  shape: const RoundedRectangleBorder(borderRadius: SoftMinimalismRadius.sheet),
  builder: (_) =>
      _SenderContactEditor(userId: userId, name: name, phone: phone),
);

class _SenderContactEditor extends ConsumerStatefulWidget {
  const _SenderContactEditor({
    required this.userId,
    required this.name,
    required this.phone,
  });
  final String userId, name, phone;
  @override
  ConsumerState<_SenderContactEditor> createState() =>
      _SenderContactEditorState();
}

class _SenderContactEditorState extends ConsumerState<_SenderContactEditor> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.name);
  late final phone = TextEditingController(text: widget.phone);
  bool busy = false;
  String? error;
  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ref
          .read(customerAccountRepositoryProvider)
          .save(userId: widget.userId, fullName: name.text, phone: phone.text);
      if (!mounted) return;
      refreshCustomerAccount(ref, widget.userId);
      setState(() => busy = false);
      await WidgetsBinding.instance.endOfFrame;
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          error = CustomerAccountStrings.saveError;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl2),
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  SenderContactEditorText.title,
                  style: AppTextStyles.headingMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                TextFormField(
                  controller: name,
                  enabled: !busy,
                  maxLength: 100,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  decoration: fieldDecoration(
                    SenderContactEditorText.name,
                    Icons.person_outline_rounded,
                  ),
                  validator: (value) =>
                      (value?.trim().length ?? 0) < 2 ||
                          (value?.trim().length ?? 0) > 100
                      ? CustomerAccountStrings.nameRequired
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: phone,
                  enabled: !busy,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.telephoneNumber],
                  decoration: fieldDecoration(
                    SenderContactEditorText.phone,
                    Icons.phone_outlined,
                  ),
                  validator: (value) =>
                      normalizeCustomerContactPhone(value ?? '').isEmpty
                      ? CustomerAccountStrings.phoneInvalid
                      : null,
                  onFieldSubmitted: (_) => save(),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  SenderContactEditorText.note,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: SoftMinimalismColors.muted,
                  ),
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.md),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        error!,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpacing.xl),
                FilledButton(
                  onPressed: busy ? null : save,
                  style: FilledButton.styleFrom(
                    backgroundColor: SoftMinimalismColors.accent,
                    foregroundColor: SoftMinimalismColors.ink,
                    minimumSize: const Size.fromHeight(52),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.md,
                    ),
                  ),
                  child: Text(
                    busy
                        ? SenderContactEditorText.saving
                        : SenderContactEditorText.save,
                  ),
                ),
                TextButton(
                  onPressed: busy ? null : () => Navigator.pop(context),
                  child: const Text(SenderContactEditorText.cancel),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  InputDecoration fieldDecoration(String label, IconData icon) =>
      InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: SoftMinimalismColors.muted),
        filled: true,
        fillColor: SoftMinimalismColors.background,
        border: const OutlineInputBorder(borderRadius: AppRadius.md),
        enabledBorder: const OutlineInputBorder(
          borderRadius: AppRadius.md,
          borderSide: BorderSide(color: SoftMinimalismColors.outline),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: AppRadius.md,
          borderSide: BorderSide(color: SoftMinimalismColors.accent),
        ),
      );
}
